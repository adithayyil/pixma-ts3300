# Sourced by ap-session.sh. One login, GETINFO=0 reads only.
# AP-mode-refused getters kill the session, so they are skipped.
mkdir -p "$OUT/rui"
PASS=$(cat "${RUI_PASSFILE:-$KEYFILE}")
HASH=$(printf %s "$PASS" | sha256sum | cut -d' ' -f1); unset PASS
H -c "$OUT/cookies.txt" -o /dev/null "https://$P/rui/logon_manager.html?page=PAGE_AAP"
H -o "$OUT/rui/login.html" -b "$OUT/cookies.txt" -c "$OUT/cookies.txt" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  --data-binary @<(printf 'NAMAE=%s&IDTYPE=2' "$HASH") "https://$P/rui/sendpw.cgi?page=PAGE_AAP"
unset HASH
SB=$(grep -oE 'name="SBID" value="[0-9a-f]+"' "$OUT/rui/login.html" | grep -oE '[0-9a-f]{64}')
[ -n "$SB" ] || { echo "login failed"; return; }
echo "logged in"
AP_MODE_BLOCKED=" firm_version lan_ipv4_data lan_ipv6_data "
for e in ${RUI_GETTERS:-sysinfo_data machininfo_data prninfo_data app_data ut_data get_lan_setting_info \
    get_lan_if_info lan_get_ap_info lan_ap_mode_data}; do
  case "$AP_MODE_BLOCKED" in *" $e "*) [ -z "${RUI_INFRA:-}" ] && { echo "skip $e (AP mode)"; continue; } ;; esac
  H -b "$OUT/cookies.txt" -c "$OUT/cookies.txt" -e "https://$P/rui/index.html?page=PAGE_AAP" \
    -H "Content-Type: application/x-www-form-urlencoded" --data-binary "GETINFO=0&SBID=$SB" \
    -o "$OUT/rui/$e.xml" -w "$e %{http_code} " "https://$P/rui/$e.cgi"
  grep -oE '<RESULT>[^<]*' "$OUT/rui/$e.xml" | sed 's/<RESULT>//'
done
