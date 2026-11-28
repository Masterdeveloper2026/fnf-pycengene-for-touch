#!/usr/bin/env bash
set -euo pipefail

usage() {
	echo "Usage: $0 <chroot-root> <output-dir>" >&2
	exit 2
}

[ $# -eq 2 ] || usage
ROOT="$1"
OUT="$2"
SRC="$ROOT/opt/fnf-src/export/release/linux/bin"

[ -d "$SRC" ] || { echo "Missing build output: $SRC" >&2; exit 1; }

mkdir -p "$OUT"
rsync -a --delete "$SRC/" "$OUT/"

if [ ! -f "$OUT/lime.ndll" ]; then
	for candidate in \
		"$ROOT/opt/lime-src/ndll/LinuxArm64/lime.ndll" \
		"$ROOT/opt/haxelib/lime/8,2,2/ndll/LinuxArm64/lime.ndll"
	do
		if [ -f "$candidate" ]; then
			cp -f "$candidate" "$OUT/lime.ndll"
			break
		fi
	done
fi

[ -f "$OUT/lime.ndll" ] || { echo "Missing ARM64 lime.ndll" >&2; exit 1; }

file "$OUT/PsychEngine" "$OUT/lime.ndll"
file "$OUT/PsychEngine" | grep -q 'ARM aarch64' || {
	echo "PsychEngine is not ARM64" >&2
	exit 1
}
file "$OUT/lime.ndll" | grep -q 'ARM aarch64' || {
	echo "lime.ndll is not ARM64" >&2
	exit 1
}

echo "Staged ARM64 export in $OUT"
