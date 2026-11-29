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
WORK="$(mktemp -d /tmp/opencode-click.XXXXXX)"
STAGE="$WORK/data"
CONTROL="$WORK/control"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$STAGE" "$CONTROL"

cp -a "$BIN_DIR/." "$STAGE/"
cp -f "$META_DIR/psychengine.desktop" "$STAGE/psychengine.desktop"
cp -f "$META_DIR/psychengine.apparmor" "$STAGE/psychengine.apparmor"

python3 - "$META_DIR/manifest" "$STAGE" "$CONTROL" "$PKG_NAME" <<'PY'
import hashlib, json, os, subprocess, sys

src, stage, control_dir, package_name = sys.argv[1:]
with open(src, encoding="utf-8") as f:
    manifest = json.load(f)

size = subprocess.check_output(
    ["du", "-k", "-s", "--apparent-size", stage], text=True
).split()[0]
manifest["installed-size"] = size
manifest["name"] = package_name
manifest["version"] = manifest["version"]

with open(os.path.join(control_dir, "manifest"), "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=4, ensure_ascii=False)
    f.write("\n")

with open(os.path.join(control_dir, "control"), "w", encoding="utf-8") as f:
    f.write(f"Package: {package_name}\n")
    f.write(f"Version: {manifest['version']}\n")
    f.write("Click-Version: 0.4\n")
    f.write(f"Architecture: {manifest['architecture']}\n")
    f.write(f"Maintainer: {manifest['maintainer']}\n")
    f.write(f"Installed-Size: {size}\n")
    f.write(f"Description: {manifest['title']}\n")

with open(os.path.join(control_dir, "preinst"), "w", encoding="utf-8") as f:
    f.write('#! /bin/sh\n')
    f.write('echo "Click packages may not be installed directly using dpkg."\n')
    f.write('echo "Use \'click install\' instead."\n')
    f.write('exit 1\n')

with open(os.path.join(control_dir, "md5sums"), "w", encoding="utf-8") as f:
    for dirpath, dirnames, filenames in os.walk(stage):
        dirnames.sort()
        for name in sorted(filenames):
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, stage)
            digest = hashlib.md5()
            with open(path, "rb") as data:
                for chunk in iter(lambda: data.read(1024 * 1024), b""):
                    digest.update(chunk)
            f.write(f"{digest.hexdigest()}  {rel}\n")
PY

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
