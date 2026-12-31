# Remote UI

Login (HTTPS only):

```
POST /rui/sendpw.cgi?page=PAGE_AAP
NAMAE=<sha256(password) hex>&IDTYPE=2
```

The response sets an `SCID` cookie (path `/rui`) and contains an `SBID` token.

API calls are `POST /rui/<name>.cgi` with the cookie and a body of `GETINFO=0&SBID=<sbid>` for
reads or `SETINFO=0&...` for writes. A reply with `RW_SES_NG` means the session was rejected.

In AP mode, `firm_version`, `lan_ipv4_data` and `lan_ipv6_data` return
`err_lan_setting` and also end the session.

Reads that work in AP mode: `sysinfo_data`, `machininfo_data`, `prninfo_data`,
`app_data`, `ut_data`, `get_lan_setting_info`, `get_lan_if_info`, `lan_get_ap_info`,
`lan_ap_mode_data` ([data/rui](../../data/rui)).

Firmware endpoints: `firm_version`, `firm_verify` (update check), `firm_update`,
`get_firmup_status`.
