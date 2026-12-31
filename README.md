# pixma-ts3300

Security analysis of a Canon PIXMA TS3329 (TS3300 series, firmware 1.000) over Wi-Fi.

- [Findings](docs/findings.md)
- [CHMP](docs/protocols/chmp.md)
- [Remote UI](docs/protocols/remote-ui.md)
- [Firmware](docs/firmware.md)

```sh
nix develop
tools/chmp-emu/run.sh
tools/chmp.py PRINTER_IP out tools/ivec/*.xml
```
