#!/bin/bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
BUILD=1
for ARG in "$@"; do
  case "$ARG" in
    --no-build) BUILD=0 ;;
    *) echo 'Usage: install.sh [--no-build]' >&2; exit 2 ;;
  esac
done
NAME=Sevra
BUNDLE_ID=com.sevra.workbooks
PRODUCT="$ROOT/output/native"
[ "$(uname -m)" = arm64 ] || { echo 'Sevra requires Apple Silicon.' >&2; exit 1; }
APP_TARGET=${SEVRA_APP_INSTALL_DIR:-"$HOME/Applications"}
# A running Sevra would go on reading files the install replaces under it, such as a prompt
# header that no longer matches it. Checked before the build, which takes a while.
if pgrep -f "$APP_TARGET/$NAME.app/Contents/MacOS/" >/dev/null 2>&1; then
  echo 'Sevra is open. Quit it, then run this again.' >&2
  exit 1
fi
if [ "$BUILD" = 1 ]; then
  "$ROOT/scripts/build_native.sh"
else
  echo 'Installing the build already in output/native, which may be older than the source.'
fi
[ -d "$PRODUCT/$NAME.app" ] && [ -x "$PRODUCT/bin/sevra" ] || {
  echo 'Build the app before using --no-build.' >&2; exit 1;
}
CLI_TARGET=${SEVRA_CLI_INSTALL_DIR:-"$HOME/.local/bin"}
APP="$APP_TARGET/$NAME.app"
LINK="$CLI_TARGET/sevra"
# Until November 19, 2026 the app was installed as Sevra Native Preview. Replace it.
OLD_APP="$APP_TARGET/Sevra Native Preview.app"
OLD_ID=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$OLD_APP/Contents/Info.plist" 2>/dev/null || true)
[ ! -L "$OLD_APP" ] && [ "$OLD_ID" = com.sevra.workbooks.native-preview ] || OLD_APP=
mkdir -p "$APP_TARGET" "$CLI_TARGET"
# An install that was killed between its two moves left the app in its staging folder. Put it
# back, and clear staging folders no install is using any more.
for LEFT in "$APP_TARGET"/.sevra-install.*; do
  [ -d "$LEFT" ] || continue
  [ -n "$(find "$LEFT" -maxdepth 0 -mmin +30)" ] || continue
  if [ ! -e "$APP" ] && [ -d "$LEFT/previous.app" ]; then mv "$LEFT/previous.app" "$APP"; fi
  rm -rf "$LEFT"
done
if [ -e "$APP" ] || [ -L "$APP" ]; then
  [ ! -L "$APP" ] || { echo 'Refusing to replace a symlinked app.' >&2; exit 1; }
  ID=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$APP/Contents/Info.plist" 2>/dev/null || true)
  [ "$ID" = "$BUNDLE_ID" ] || { echo 'Refusing to replace an unrelated application.' >&2; exit 1; }
fi
if [ -e "$LINK" ] || [ -L "$LINK" ]; then
  TARGET=$(readlink "$LINK" || true)
  [ "$TARGET" = "$APP/Contents/CLI/sevra" ] || { [ -n "$OLD_APP" ] && [ "$TARGET" = "$OLD_APP/Contents/CLI/sevra" ]; } || {
    echo "Refusing to replace an unrelated CLI at $LINK." >&2; exit 1;
  }
fi
STAGE=$(mktemp -d "$APP_TARGET/.sevra-install.XXXXXX")
OLD="$STAGE/previous.app"
PUBLISHED=0
APP_MOVED=0
cleanup() {
  if [ "$PUBLISHED" = 0 ]; then
    if [ "$APP_MOVED" = 1 ] && [ -d "$APP" ]; then mv "$APP" "$STAGE/failed.app"; fi
    if [ -d "$OLD" ] && [ ! -e "$APP" ]; then mv "$OLD" "$APP"; fi
  fi
  rm -rf "$STAGE"
}
trap cleanup EXIT
ditto "$PRODUCT/$NAME.app" "$STAGE/Sevra.app"
ditto "$PRODUCT/bin" "$STAGE/Sevra.app/Contents/CLI"
# Upstream helpers are already signed. --deep would change pinned engine bytes.
codesign --force --sign - "$STAGE/Sevra.app"
codesign --verify --deep --strict "$STAGE/Sevra.app"
"$STAGE/Sevra.app/Contents/CLI/sevra" version
"$STAGE/Sevra.app/Contents/CLI/sevra" check-resources --paths-only
if [ -d "$APP" ]; then mv "$APP" "$OLD"; fi
mv "$STAGE/Sevra.app" "$APP"
APP_MOVED=1
ln -sfn "$APP/Contents/CLI/sevra" "$LINK"
PUBLISHED=1
if [ -n "$OLD_APP" ]; then
  TRASH=${SEVRA_UNINSTALL_TRASH_DIR:-"$HOME/.Trash"}
  mkdir -p "$TRASH"
  mv "$OLD_APP" "$TRASH/Sevra Native Preview-$(date +%Y%m%d-%H%M%S)-$$.app"
  echo "Moved the old Sevra Native Preview app to the Trash."
fi
echo "Installed $APP"
echo "CLI: $LINK"
echo "Workbooks and model files were not changed."
FIRST=$(command -v sevra 2>/dev/null || true)
if [ -n "$FIRST" ] && [ "$FIRST" != "$LINK" ]; then
  echo "Another program named sevra comes first on your PATH: $FIRST"
  echo "Call this one as $LINK, or put $CLI_TARGET earlier in your PATH."
  echo "Agents: run $LINK agent for the guide, or $LINK mcp to serve the workbook tools over MCP."
elif [ -z "$FIRST" ]; then
  echo "$CLI_TARGET is not on your PATH. Call the CLI as $LINK, or add that folder to your PATH."
  echo "Agents: run $LINK agent for the guide, or $LINK mcp to serve the workbook tools over MCP."
else
  echo "Agents: run sevra agent for the guide, or sevra mcp to serve the workbook tools over MCP."
fi
if pgrep -f "Contents/CLI/sevra mcp" >/dev/null 2>&1; then
  echo "A sevra mcp server started before this install is still running the earlier build. Restart it."
fi
HEADER=$("$APP/Contents/CLI/sevra" header status | python3 -c 'import json, sys; print(json.load(sys.stdin)["result"]["state"])')
if [ "$HEADER" != present ]; then
  echo "This build has no prepared prompt header, so chat is unavailable."
  echo "Download the model in Sevra's Model Settings or with sevra model-setup, then quit Sevra and run bash scripts/install.sh again."
  echo "The header is made with the model in the folder Settings names. To use another folder, set SEVRA_MODEL_DIRECTORY."
fi
