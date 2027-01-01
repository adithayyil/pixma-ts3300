# Findings

Canon PIXMA TS3329 (TS3300 series), firmware 1.000, USB PID 0x18A2, setup AP mode.
Open ports: TCP 80, 443, 515, 631, 9100; UDP 161 (SNMPv1), 5353.

| # | Severity | Finding |
|---|---|---|
| 1 | High | Default admin password = serial = AP WPA2 key, and the serial leaks without auth |
| 2 | Medium | CHMP accepts commands without auth |
| 3 | Medium | IPP/LPD/9100 need no auth; job history leaks names |
| 4 | Medium | Login hash is replayable |
| 5 | Medium | Previous owner's Wi-Fi profile survives reset |
| 6 | Low | TLS 1.0/1.1 and 3DES enabled |
| 7 | Low | SNMPv1 `public` reads the full MIB; no 802.11w PMF |
| 8 | High | Pre-auth heap overflow via IPP `Host` crashes the printer |
| 9 | High | HTTP client `Date:` stack overflow, PC control (emulated) |
| 10 | Medium | Pre-auth overflow of HTTP header nodes |
| 11 | Low | Pre-auth overflow of HTTP request-line buffers |

## 1. Serial is the admin password and the AP key

The serial leaks without authentication via:

- IPP `printer-device-id` `PSE:` field
- eSCL `ScannerCapabilities`
- SNMP `1.3.6.1.4.1.1602.1.2.1.8.1.3.1.1`
- CHMP `DeviceID(Print)` and `GetCapability device`

A login with the serial succeeds. `lan_get_ap_info.cgi` then returns the AP password in
plain text.

## 2. CHMP without auth

Read-only IVEC queries return status, configuration and capabilities
([data/chmp](../data/chmp)). The same channel carries `Cleaning`, `TestPrint`,
`PowerOff` and `SetConfiguration`. Those were not sent. See [protocols/chmp.md](protocols/chmp.md).

## 3. Printing without auth

IPP, IPPS, LPD and 9100 accept jobs from anyone. IPP `Get-Jobs` with
`which-jobs=completed` returns `job-name` and `job-originating-user-name`
([data/ipp/get-jobs.txt](../data/ipp/get-jobs.txt)).

## 4. Replayable login

`sendpw.cgi` takes `NAMAE=SHA256(password)` with no salt or challenge, so the hash works
as the password. Login is HTTPS-only.

## 5. Wi-Fi profile survives reset

A saved infrastructure SSID from a previous owner is still stored
([data/rui/get_lan_setting_info.xml](../data/rui/get_lan_setting_info.xml)). This is
Canon advisory CP2023-003. To clear it: reset all settings, enable wireless LAN, then reset again.

## 6. TLS

The printer offers TLS 1.0 to 1.2 with `TLS_RSA_WITH_3DES_EDE_CBC_SHA` and uses client cipher
preference. It is not vulnerable to Heartbleed, CCS injection, POODLE or ticketbleed. The
key is not Fermat-factorable.

## 8. IPP `Host` heap overflow (remote crash)

The IPP server copies the whole `Host` value into a 64-byte heap buffer
(TS3100 `0x307c78`) before it checks the host. Each request with a long `Host` resets the
connection. After two overflows, the next normal IPP request kills the printer: no ping, then
it powers off. Reproduced three times on the TS3300 with
[tools/ipp/host-overflow.py](../tools/ipp/host-overflow.py). The allocator behind the buffer
is not identified, so exploitability is open.

## 9. `Date:` stack overflow

The HTTP-date parser (TS3100 main `0xb1f34`, updater `0x4eee0`) copies tokens into a
0x40-byte frame with an unbounded copy and no stack cookie. A `Date:` header such as
`'A'*0x1c + <writable ptr>*2 + 'AAAA' + 'B'*0x10 + <pc> + ", 15 Jan 2007 07:45:41 GMT"`
sets r4-r7 and PC in emulation. Bytes NUL, `,`, CR and LF are excluded. It is reached from
HTTP client responses (update check, cloud print), so the attacker must answer the
printer's request (DNS or on-path). The TS300 firmware 1.152 still has it. Not tested live.

## 10. Header node overflow

The web server stores each header in a fixed 0x208-byte node (540 nodes) and copies the
name and value without a bound. A 508-byte value writes 28 bytes into the next node
(`next`/`prev` pointers and name); the 540th header writes past the table into
connection-slot flags. Frees are bounds-checked and list removal does not write through
node pointers, so no write primitive was found.

## 11. Request-line overflow

`http_parse_request_line` copies the method and version into 0x100-byte pool blocks with no
bound, about 230 bytes past the end. The neighbouring blocks hold only strings. No crash
live.

## Fixes

Set an admin password, change the AP password, and do the double reset from item 5.
