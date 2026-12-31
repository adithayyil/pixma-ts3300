# CHMP

HTTP transport for IVEC XML commands. The wire format was captured from Canon's
`libcnbpnet30` (cnijfilter2) with [tools/chmp-emu](../../tools/chmp-emu).

```
POST /canon/ij/command2/port1 HTTP/1.1
Content-Length: <n>
X-CHMP-Timeout: 20
Connection: Keep-Alive
Content-Type: application/octet-stream
Host: <printer>
X-CHMP-Version: 1.0.0

<IVEC command>
```

The printer answers `200` with an empty body. Then, on the same connection:

```
GET /canon/ij/command2/port1 HTTP/1.1
Connection: Keep-Alive
Content-Type: application/octet-stream
Host: <printer>
X-CHMP-Version: 1.0.0
```

This returns the IVEC response. Without `X-CHMP-Timeout`, the GET returns `409`.

To get the device ID: `GET /canon/ij/command1/port1` with
`X-CHMP-Property: DeviceID(Print)` or `DeviceID(Scan)`.

Operations:

- Read: `GetStatus`, `GetCapability`, `GetConfiguration` (for `device`, `print` and
  `maintenance`), and `GetJobIDList`.
- Write: `StartJob`, `SendData`, `CancelJob`, `SetConfiguration`, `Cleaning`,
  `TestPrint`, `PowerOff`.
