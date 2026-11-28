#!/usr/bin/env bash
set -euo pipefail

usage() {
	echo "Usage: $0 <focal|noble> <binary-dir> <output.click>" >&2
	exit 2
}

[ $# -eq 3 ] || usage
TARGET="$1"
BIN_DIR="$2"
OUTPUT="$3"

case "$TARGET" in
	focal|noble) ;;
	*) usage ;;
esac

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
META_DIR="$SCRIPT_DIR/$TARGET"
PKG_NAME="com.shadowmario.psychengine"
PKG_VERSION="0.2.8"
WORK="$(mktemp -d /tmp/opencode-click.XXXXXX)"
STAGE="$WORK/data"
CONTROL="$WORK/control"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$STAGE" "$CONTROL"

cp -a "$BIN_DIR/." "$STAGE/"
cp -f "$META_DIR/psychengine.desktop" "$STAGE/psychengine.desktop"
cp -f "$META_DIR/psychengine.apparmor" "$STAGE/psychengine.apparmor"

python3 - "$META_DIR/manifest" "$STAGE" "$CONTROL/manifest" <<'PY'
import json, os, subprocess, sys
src, stage, dst = sys.argv[1:]
with open(src, encoding="utf-8") as f:
    manifest = json.load(f)
size = subprocess.check_output(["du", "-k", "-s", "--apparent-size", stage], text=True).split()[0]
manifest["installed-size"] = int(size)
with open(dst, "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=4, ensure_ascii=False)
    f.write("\n")
PY

cat > "$CONTROL/control" <<EOF
Package: $PKG_NAME
Version: $PKG_VERSION
Architecture: arm64
Click-Version: 0.4
EOF

printf '2.0\n' > "$WORK/debian-binary"
printf '0.4\n' > "$WORK/_click-binary"

tar -czf "$WORK/control.tar.gz" -C "$CONTROL" .
tar -czf "$WORK/data.tar.gz" -C "$STAGE" .

rm -f "$OUTPUT"
ar rc "$OUTPUT" \
	"$WORK/debian-binary" \
	"$WORK/_click-binary" \
	"$WORK/control.tar.gz" \
	"$WORK/data.tar.gz"

echo "Created $OUTPUT"
