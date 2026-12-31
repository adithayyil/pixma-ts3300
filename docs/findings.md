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

## Fixes

Set an admin password, change the AP password, and do the double reset from item 5.
