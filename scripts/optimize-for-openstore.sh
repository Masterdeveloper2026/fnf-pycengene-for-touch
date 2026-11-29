#!/usr/bin/env bash
set -euo pipefail

BIN_DIR="${1:?Usage: $0 <binary-dir> [audio-bitrate]}"
AUDIO_BITRATE="${2:-96k}"
VIDEO_CRF="${VIDEO_CRF:-28}"

if [ ! -d "$BIN_DIR" ]; then
	echo "Not a directory: $BIN_DIR" >&2
	exit 2
fi

STRIP=strip
if command -v aarch64-linux-gnu-strip >/dev/null 2>&1; then
	STRIP=aarch64-linux-gnu-strip
fi

echo "== Strip ARM64 binaries =="
for f in "$BIN_DIR/PsychEngine" "$BIN_DIR/lime.ndll"; do
	if [ -f "$f" ]; then
		"$STRIP" --strip-unneeded "$f"
	fi
done

echo "== Re-encode OGG audio to ${AUDIO_BITRATE} =="
find "$BIN_DIR" -type f -iname '*.ogg' -print0 | xargs -0 -r -P 4 -I{} sh -c '
	f="$1"
	tmp="$f.tmp.$$.ogg"
	bitrate="$(ffprobe -v error -show_entries format=bit_rate -of default=noprint_wrappers=1:nokey=1 "$f" 2>/dev/null || true)"
	case "$bitrate" in ""|N/A) bitrate=0 ;; esac
	if [ "$bitrate" -le 120000 ]; then
		exit 0
	fi
	if ffmpeg -hide_banner -loglevel error -y -i "$f" -vn -c:a libvorbis -b:a "$2" "$tmp" 2>/dev/null \
		&& [ -s "$tmp" ] && [ "$(stat -c %s "$tmp")" -lt "$(stat -c %s "$f")" ]; then
		mv -f "$tmp" "$f"
	else
		rm -f "$tmp"
	fi
' _ {} "$AUDIO_BITRATE"

echo "== Optimize PNG images =="
if python3 -c 'import PIL' >/dev/null 2>&1; then
	python3 - "$BIN_DIR" <<'PY'
import os
import sys
from PIL import Image

root = sys.argv[1]
changed = kept = failed = 0
for dirpath, _, filenames in os.walk(root):
    for name in filenames:
        if not name.lower().endswith(".png"):
            continue
        path = os.path.join(dirpath, name)
        tmp = path + ".tmp.png"
        try:
            with Image.open(path) as image:
                image.save(tmp, format="PNG", optimize=True, compress_level=9)
            if os.path.getsize(tmp) < os.path.getsize(path):
                os.replace(tmp, path)
                changed += 1
            else:
                os.remove(tmp)
                kept += 1
        except Exception:
            if os.path.exists(tmp):
                os.remove(tmp)
            failed += 1
print(f"png optimized={changed} kept={kept} failed={failed}")
PY
else
	echo "Pillow is unavailable; keeping PNG files unchanged" >&2
fi

echo "== Re-encode MP4 cutscenes =="
find "$BIN_DIR" -type f -iname '*.mp4' -print0 | xargs -0 -r -P 2 -I{} sh -c '
	f="$1"
	tmp="$f.tmp.$$.mp4"
	if ffmpeg -hide_banner -loglevel error -y -i "$f" \
		-c:v libx264 -crf "$2" -preset veryfast \
		-c:a aac -b:a 96k -movflags +faststart "$tmp" 2>/dev/null \
		&& [ -s "$tmp" ] && [ "$(stat -c %s "$tmp")" -lt "$(stat -c %s "$f")" ]; then
		mv -f "$tmp" "$f"
	else
		rm -f "$tmp"
	fi
' _ {} "$VIDEO_CRF"

echo "== Result =="
du -sh "$BIN_DIR"
find "$BIN_DIR" -type f -printf '%s\n' | awk '{s += $1} END {printf "apparent bytes=%d (%.1f MiB)\n", s, s / 1048576}'
