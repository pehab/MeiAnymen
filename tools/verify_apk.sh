#!/usr/bin/env bash
set -euo pipefail

apk="$1"
sdk="${ANDROID_HOME:?ANDROID_HOME is required}"
build_tools="${MEIANYMEN_BUILD_TOOLS:-35.0.0}"
info="$("$sdk/build-tools/$build_tools/apksigner" verify --print-certs "$apk")"
signer="$(awk '/Signer #1 certificate SHA-256 digest:/ {print $NF}' <<< "$info")"
certificate="$(cat android_plugin/certificate.sha256)"
[[ -n "$signer" && "$signer" == "$certificate" ]]
version="$(sed -n 's/^config\/version="\([^"]*\)"/\1/p' project.godot)"
code="$(sed -n 's/^version\/code=\([0-9]*\)$/\1/p' export_presets.cfg)"
manifest="$("$sdk/build-tools/$build_tools/aapt" dump badging "$apk")"
grep -Fq "name='de.pehab.meianymen' versionCode='$code' versionName='$version'" <<< "$manifest"
grep -Fq "uses-permission: name='android.permission.REQUEST_INSTALL_PACKAGES'" <<< "$manifest"
grep -Fq "uses-permission: name='android.permission.INTERNET'" <<< "$manifest"
echo "Verified signed MeiAnymen $version ($code)"
