#!/bin/bash
set -euo pipefail

app="${1:?Macinity.app path required}"
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Contents/Info.plist")" = "com.thang.toolbox"
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")" = "3.5.0"
test "$(readlink "$app/Contents/MacOS/Toolbox")" = "Macinity"
architectures="$(lipo -archs "$app/Contents/MacOS/Macinity")"
grep -qw arm64 <<<"$architectures"
grep -qw x86_64 <<<"$architectures"
# An SDK older than 26 makes macOS draw the old look instead of Liquid Glass.
for architecture in arm64 x86_64; do
  build="$(xcrun vtool -arch "$architecture" -show-build "$app/Contents/MacOS/Macinity")"
  test "$(awk '$1 == "minos" {print $2}' <<<"$build")" = "13.0"
  test "$(awk '$1 == "sdk" {print int($2)}' <<<"$build")" -ge 26
done
test -f "$app/Contents/Resources/en.lproj/Localizable.strings"
test -f "$app/Contents/Resources/vi.lproj/Localizable.strings"
for language in ja zh-Hans; do
  test -f "$app/Contents/Resources/$language.lproj/Localizable.strings"
done
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$app/Contents/Info.plist")" = "Macinity"
test -f "$app/Contents/Resources/MacinityLogo.png"
test -f "$app/Contents/Resources/MacinityMenuTemplate.png"
test -f "$app/Contents/Resources/MacinityMenuTemplate@2x.png"
codesign --verify --deep --strict "$app"

echo "PASS: Macinity release contract ($architectures)"
