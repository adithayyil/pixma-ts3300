# Firmware

Not obtained.

- In AP mode the firmware endpoints refuse with `err_lan_setting`.
- `gdlp01.c-wss.com/rmds/ij/ijd/ijdupdate/18A2.xml` returns 404.

Next:

1. Join the printer to an infrastructure network.
2. Log DNS and HTTP from the printer, then trigger only `firm_verify.cgi`.
3. Fetch the image URL and analyze it offline.
