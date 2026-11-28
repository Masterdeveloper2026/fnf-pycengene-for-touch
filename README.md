# FNF Psych Engine — Ubuntu Touch Edition

`fnf-pycengene-for-touch` is an ARM64 build of Friday Night Funkin' Psych Engine for Ubuntu Touch tablets, with full-height four-zone touch controls and a seven-tap editor/debug gesture.

## Features

- ARM64 `.click` package for Ubuntu Touch (`amar_row_wifi`, Halium 11).
- Full assets: 27 songs, all weeks, characters, stages, art, fonts, and music.
- Four full-height vertical touch zones:
  - 0–25% = **Left**
  - 25–50% = **Down**
  - 50–75% = **Up**
  - 75–100% = **Right**
- Multi-touch tracked by `touchPointID`; several lanes can be held at once.
- Sliding a finger into another column releases the old lane and presses the new one.
- Seven rapid screen taps open the built-in editor/debug menu.
- Swipe/tap navigation for menus and editors.
- Focal (`ubuntu-sdk-20.04`) package first, Noble (`ubuntu-touch-24.04-1.x`) fallback.

## Repository contents

This repository contains the **source code and packaging files**, not the large game assets. The original asset archive is several hundred MB, so it is fetched separately.

## Getting the assets

Download the original `fnf-arm64-build-main.zip` asset archive, then run:

```bash
./scripts/fetch-assets.sh /path/to/fnf-arm64-build-main.zip
```

This extracts only `assets/`, `art/`, `mods/`, and `plugins/` into the project root.

## Building

Native x86_64 test build:

```bash
haxelib run lime build Project.xml linux -D officialBuild -D ubuntuTouch -release
```

ARM64 build (inside an `aarch64` chroot or on an ARM64 machine):

```bash
haxelib run lime build Project.xml linux \
  -D officialBuild -D ubuntuTouch -D HXCPP_ARM64 -release
```

Package a `.click`:

```bash
./fnf-click/build-click.sh focal <binary-dir> \
  com.shadowmario.psychengine_0.2.8_arm64.click
```

## Publishing to OpenStore

```bash
export OPENSTORE_API_KEY="your-key"
clickable publish --config fnf-click/clickable.yaml --arch arm64 \
  "Initial Ubuntu Touch ARM64 release"
```

Create the app first at:

https://open-store.io/submit?appId=com.shadowmario.psychengine&name=FNF%20Psych%20Engine

## Controls

Gameplay uses the full screen as four touch lanes. Menus accept taps and swipes. Seven taps within 1.5 seconds open the editor menu.

## License

See `LICENSE` for the original Psych Engine license terms.
