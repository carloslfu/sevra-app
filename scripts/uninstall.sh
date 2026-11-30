#!/bin/bash
set -euo pipefail
NAME=Sevra
BUNDLE_ID=com.sevra.workbooks
[ "$#" -eq 0 ] || { echo 'Usage: uninstall.sh' >&2; exit 2; }
APP_TARGET=${SEVRA_APP_INSTALL_DIR:-"$HOME/Applications"}
CLI_TARGET=${SEVRA_CLI_INSTALL_DIR:-"$HOME/.local/bin"}
TRASH=${SEVRA_UNINSTALL_TRASH_DIR:-"$HOME/.Trash"}
APP="$APP_TARGET/$NAME.app"
LINK="$CLI_TARGET/sevra"
if [ -e "$APP" ]; then
  [ ! -L "$APP" ] || { echo 'Refusing a symlinked application.' >&2; exit 1; }
  ID=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$APP/Contents/Info.plist" 2>/dev/null || true)
  [ "$ID" = "$BUNDLE_ID" ] || { echo 'This is not the Sevra workbook app.' >&2; exit 1; }
  mkdir -p "$TRASH"
  DEST="$TRASH/$NAME-$(date +%Y%m%d-%H%M%S)-$$.app"
  mv "$APP" "$DEST"
  echo "Moved app to $DEST"
fi
if [ -L "$LINK" ] && [ "$(readlink "$LINK")" = "$APP/Contents/CLI/sevra" ]; then rm "$LINK"; fi
# Until November 19, 2026 the app was installed as Sevra Native Preview.
OLD_APP="$APP_TARGET/Sevra Native Preview.app"
OLD_ID=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$OLD_APP/Contents/Info.plist" 2>/dev/null || true)
if [ ! -L "$OLD_APP" ] && [ "$OLD_ID" = com.sevra.workbooks.native-preview ]; then
  mkdir -p "$TRASH"
  mv "$OLD_APP" "$TRASH/Sevra Native Preview-$(date +%Y%m%d-%H%M%S)-$$.app"
  echo 'Moved the old Sevra Native Preview app to the Trash.'
fi
echo 'Your workbooks, preferences and downloaded model remain.'
echo 'Also left in place, for you to remove if you want them gone:'
echo '  ~/Library/Application Support/Sevra  (model files, tool permissions, schedules)'
for SKILL in "$HOME/.claude/skills/sevra" "$HOME/.codex/skills/sevra" "$HOME/.agents/skills/sevra"; do
  if [ -e "$SKILL" ]; then echo "  $SKILL  (the agent skill)"; fi
done
echo '  any MCP server entry in an agent that runs "sevra mcp", which no longer starts'
