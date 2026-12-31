# Sourced by ap-session.sh.
mkdir -p "$OUT/chmp"
python3 -I "$TOOLS/chmp.py" "$P" "$OUT/chmp" "$TOOLS"/ivec/*.xml
