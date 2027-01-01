# Firmware

The TS3300 image is not public. Analysis uses the TS3100 1.000/1.140 and TS300 1.152 images.

## Update chain

- Descriptor: `http://gdlp01.c-wss.com/rmds/ij/ijd/ijdupdate/<pid>.bin`, AES-128-CBC.
- Image: S-records XORed with a 16-byte per-file key, solvable from the S-record alphabet.
  Regions hold 1 MiB zlib chunks with a 4-byte length prefix. Images load at address 0.
- Descriptor and image keys are per model. The updater builds them in obfuscated code that runs
  under Unicorn. Keys for 1827 (TS3100) and c1829 (TS300) were recovered. No known key opens
  `18a2.bin` (TS3300).

## Layout (TS3100 1.000)

- `img_f8040000`: updater with its own HTTP client.
- `img_f8298000`: main app with all network services, ARM Thumb.
- memcpy, memset and divide helpers sit outside the images at `0x94b000`.
- No stack cookies. Fixed pool allocator (`0x239678`) with 0x80/0x100/0x200/0x400/0xa00 classes.

## Setup protocol

The router SSID/key cannot be set from the Remote UI or IVEC. The Canon app uses cableless setup:
POST to `setup/NCC/StationMode.cgi` / `setup/NCC/WLANSettingMode.cgi` / `setup/CLSC.cgi` with a
big-endian u16 command (`0x1FFE` claim ownership, `0x1B10` settings). The settings payload is
encrypted.
