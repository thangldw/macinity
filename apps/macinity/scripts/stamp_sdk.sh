#!/bin/zsh
# SwiftPM records the deployment target as the SDK version. macOS then treats the app as built
# for that old system and keeps the pre-Liquid Glass look, so record the SDK actually used.
set -euo pipefail
BINARY="${1:?binary path required}"
SDK_VERSION="$(xcrun --sdk macosx --show-sdk-version)"
MINIMUM="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "${0:A:h:h}/Resources/Info.plist")"
STAMPED="$(mktemp -t macinity-stamped)"
trap 'rm -f "$STAMPED"' EXIT
# vtool warns that the signature is now invalid; the callers sign the bundle afterwards.
xcrun vtool -set-build-version macos "$MINIMUM" "$SDK_VERSION" -replace -output "$STAMPED" "$BINARY" 2>/dev/null
cat "$STAMPED" > "$BINARY"
