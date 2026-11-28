#!/usr/bin/env bash
set -euo pipefail

usage() {
	echo "Usage: $0 <path-to-fnf-arm64-build-main.zip>" >&2
	exit 2
}

[ $# -eq 1 ] || usage
ZIP="$1"
[ -f "$ZIP" ] || { echo "Not a file: $ZIP" >&2; exit 1; }

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

echo "Extracting assets from $ZIP ..."
unzip -q -o "$ZIP" '*/assets/*' '*/art/*' '*/mods/*' '*/plugins/*' -d "$ROOT/.asset-extract"

SRC="$(find "$ROOT/.asset-extract" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
if [ -z "$SRC" ]; then
	echo "No source directory found in archive" >&2
	exit 1
fi

for item in assets art mods plugins; do
	if [ -e "$SRC/$item" ]; then
		rm -rf "$ROOT/$item"
		cp -a "$SRC/$item" "$ROOT/$item"
		echo "Installed $item"
	fi
done

rm -rf "$ROOT/.asset-extract"
echo "Assets ready. Run the build command from README.md."
