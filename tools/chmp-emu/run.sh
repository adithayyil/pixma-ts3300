#!/usr/bin/env bash
# Run Canon's libcnbpnet30 against a fake printer in a fresh netns; writes wire.log.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
: "${CNIJ_SRC:?run inside nix develop}"
libs=$CNIJ_SRC/com/libs_bin_x86_64
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
cc -O0 -I"$CNIJ_SRC/lgmon3/src/common" "$here/client.c" -o "$build/client" -L"$libs" -lcnbpnet30 -ldl
rm -f "$here/wire.log"
unshare -rn bash -c "
  ip link set lo up
  python3 -I '$here/fake_printer.py' '$here/wire.log' & sleep 1
  LD_LIBRARY_PATH='$libs':\${LD_LIBRARY_PATH:-} timeout 40 '$build/client' ${1:-CNCL_MakeCommand_GetStatusPrint}
  sleep 1; kill %1"
echo "--- wire.log"
cat "$here/wire.log"
