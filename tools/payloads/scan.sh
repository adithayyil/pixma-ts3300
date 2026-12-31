# Sourced by ap-session.sh. Never sends data to 515/9100.
say "tcp all ports"
nmap -n -Pn -sS -p- --min-rate 800 --max-retries 2 -oN "$OUT/nmap-tcp.txt" "$P" | tail -15
say "udp top 200 + canon/discovery ports"
nmap -n -Pn -sU --top-ports 200 -p U:1900,3702,5353,5355,8610-8614 --max-retries 1 -oN "$OUT/nmap-udp.txt" "$P" | tail -20
say "service versions + os"
nmap -n -Pn -sV --version-intensity 7 -p 80,443,631 -oN "$OUT/nmap-sv.txt" "$P" | tail -10
nmap -n -Pn -O --osscan-guess -p 80,443,631 -oN "$OUT/nmap-os.txt" "$P" | grep -E 'Running|OS details'
say "tls"
nmap -n -Pn -p 443,631 --script ssl-enum-ciphers,ssl-cert,ssl-heartbleed,ssl-ccs-injection,ssl-poodle,tls-ticketbleed,sslv2 \
  -oN "$OUT/nmap-tls.txt" "$P" | sed -n '/PORT/,$p'
say "snmp v1 public walk"
snmpwalk -v1 -c public -t 3 -r 1 -On "$P" 1.3.6.1 >"$OUT/snmpwalk.txt" 2>&1; wc -l <"$OUT/snmpwalk.txt"
say "ipp attributes + job history"
ipptool -tv "ipp://$P:631/ipp/print" get-printer-attributes.test >"$OUT/ipp-attrs.txt" 2>&1; echo "ipp exit $?"
ipptool -t "ipp://$P:631/ipp/print" "$TOOLS/ipp/get-jobs.test" 2>&1 | tail -8
say "http endpoints"
for path in / /privet/info /eSCL/ScannerCapabilities /Canon_basic.xml /DPSConnectionManagerSCPD.xml; do
  H -H "X-Privet-Token;" -o "$OUT/http$(echo "$path" | tr '/' '_')" -w "GET $path -> %{http_code} %{size_download}\n" "http://$P$path"
done
