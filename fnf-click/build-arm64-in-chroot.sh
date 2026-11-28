#!/usr/bin/env bash
set -euo pipefail
export PATH=/usr/local/bin:/usr/bin:/bin
export HOME=/root
export HAXE_STD_PATH=/opt/haxe-4.3.7/std
export HAXELIB_PATH=/opt/haxelib

haxelib setup /opt/haxelib
haxelib dev lime /opt/lime-src

cd /opt/lime-src
haxelib run lime rebuild lime linux -D HXCPP_ARM64

cd /opt/fnf-src
haxelib run lime build Project.xml linux \
	-D officialBuild \
	-D ubuntuTouch \
	-D HXCPP_ARM64 \
	-release
