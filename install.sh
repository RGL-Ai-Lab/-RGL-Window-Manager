#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $# -eq 0 || ( $# -eq 1 && "$1" == --login ) ]] || exit 1
SRC="$PWD/build/RGL Window Manager.app"
APP="$HOME/Applications/RGL Window Manager.app"
ID=lab.rgl.opensource.window-manager
PLIST="$HOME/Library/LaunchAgents/$ID.plist"
[[ -d "$SRC" ]] || { echo "Run ./build.sh first"; exit 1; }
[[ ! -e "$APP" && ! -L "$APP" ]] || { echo "App already exists; refusing overwrite"; exit 1; }
if [[ $# -eq 1 && ( -e "$PLIST" || -L "$PLIST" ) ]]; then echo "Login item already exists"; exit 1; fi
mkdir -p "$HOME/Applications"
/usr/bin/ditto "$SRC" "$APP"
if [[ $# -eq 1 ]]; then
  mkdir -p "$HOME/Library/LaunchAgents"
  TMP="$(mktemp "$HOME/Library/LaunchAgents/.rgl.XXXXXX")"
  rm -f "$TMP"
  /usr/libexec/PlistBuddy -c "Add :Label string $ID" -c "Add :ProgramArguments array" -c "Add :ProgramArguments:0 string $APP/Contents/MacOS/RGLWindowManager" -c "Add :RunAtLoad bool true" "$TMP"
  chmod 600 "$TMP"
  /usr/bin/plutil -lint "$TMP"
  mv "$TMP" "$PLIST"
  /bin/launchctl bootstrap "gui/$(id -u)" "$PLIST"
fi
echo "Installed: $APP"
