#!/usr/bin/env bash
set -euo pipefail
app="$1"
out="$2"
test -d "$app"
test -f "$app/Info.plist"
exe=$(/usr/libexec/PlistBuddy -c 'Print CFBundleExecutable' "$app/Info.plist")
bundle=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")
test "$bundle" = "ru.h1r0.ani.personal"
test -f "$app/$exe"
lipo "$app/$exe" -verify_arch arm64
mkdir -p "$out"
out="$(cd "$out" && pwd)"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/Payload"
ditto "$app" "$stage/Payload/$(basename "$app")"
(cd "$stage" && /usr/bin/zip -qry "$out/Ani-h1r0-iOS.ipa" Payload)
unzip -tq "$out/Ani-h1r0-iOS.ipa"
(cd "$out" && shasum -a 256 Ani-h1r0-iOS.ipa > SHA256SUMS.txt)
