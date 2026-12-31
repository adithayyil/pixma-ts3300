#!/usr/bin/env bash
# usage: sudo systemd-run --collect --setenv=AP_SSID=.. --setenv=HOME_CONN=.. --setenv=PATH="$PATH" \
#          ap-session.sh run payloads/X.sh
# env: AP_SSID HOME_CONN [KEYFILE IFACE WORK DEADMAN OWNER]
set -u
: "${AP_SSID:?}" "${HOME_CONN:?}"
IFACE=${IFACE:-wlp2s0}
WORK=${WORK:-/var/tmp/pixma}
KEYFILE=${KEYFILE:-$WORK/key}
DEADMAN=${DEADMAN:-900}
OUT=$WORK/out
LOG=$OUT/session.log
PROFILE=pixma-ap-tmp
SELF=$(readlink -f "$0")
export TOOLS; TOOLS=$(dirname "$SELF")
export PATH=$PATH:/run/current-system/sw/bin

restore() {
  echo "[$(date +%T)] restore"
  [ -n "${TCPDUMP_PID:-}" ] && kill "$TCPDUMP_PID" 2>/dev/null
  nmcli connection delete "$PROFILE" >/dev/null 2>&1
  for _ in 1 2 3; do
    nmcli -t -f NAME connection show --active | grep -qx "$HOME_CONN" && break
    nmcli -w 40 connection up "$HOME_CONN" ifname "$IFACE" && break
    sleep 5
  done
  systemctl start wifi-recovery.timer 2>/dev/null
  systemctl stop pixma-deadman.timer >/dev/null 2>&1
  rm -f "$KEYFILE" "$OUT/cookies.txt"
  [ -n "${OWNER:-}" ] && chown -R "$OWNER" "$OUT"
  ip -br addr show "$IFACE"
  echo "[$(date +%T)] restore finished"
}

case "${1:-}" in
  restore) mkdir -p "$OUT"; restore >>"$LOG" 2>&1; exit 0 ;;
  run) PAYLOAD=$(readlink -f "${2:?payload script}") ;;
  *) echo "usage: $0 run PAYLOAD | restore" >&2; exit 2 ;;
esac

mkdir -p "$OUT"
exec >>"$LOG" 2>&1
say() { echo; echo "=== $(date +%T) $* ==="; }
trap restore EXIT

say start
systemctl stop wifi-recovery.timer 2>/dev/null
systemd-run --quiet --collect --unit=pixma-deadman --on-active="${DEADMAN}s" \
  --setenv=AP_SSID="$AP_SSID" --setenv=HOME_CONN="$HOME_CONN" --setenv=IFACE="$IFACE" \
  --setenv=WORK="$WORK" --setenv=KEYFILE="$KEYFILE" ${OWNER:+--setenv=OWNER="$OWNER"} \
  /run/current-system/sw/bin/bash "$SELF" restore && echo "dead-man ${DEADMAN}s"

say join
nmcli connection add type wifi ifname "$IFACE" con-name "$PROFILE" ssid "$AP_SSID" \
  connection.autoconnect no ipv4.method auto ipv4.never-default yes ipv6.method link-local \
  ipv4.dhcp-send-hostname no wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$(cat "$KEYFILE")" >/dev/null
if command -v tcpdump >/dev/null; then
  tcpdump -i "$IFACE" -s 0 -w "$OUT/capture.pcap" >/dev/null 2>&1 &
  TCPDUMP_PID=$!
  sleep 1
fi
nmcli -w 40 connection up "$PROFILE" ifname "$IFACE" || exit 1
for _ in $(seq 1 30); do ip -4 -o addr show "$IFACE" | grep -q inet && break; sleep 1; done
ADDR=$(ip -4 -o addr show "$IFACE" | awk '{print $4}' | cut -d/ -f1)
[ -n "$ADDR" ] || { echo "no address from printer DHCP"; exit 1; }
P=$(nmcli -g IP4.GATEWAY device show "$IFACE")
P=${P:-${ADDR%.*}.1}
echo "me $ADDR printer $P"
H() { timeout 20 curl -sk -m 15 "$@"; }

say "payload $(basename "$PAYLOAD")"
# shellcheck source=/dev/null
. "$PAYLOAD"
say "done"
