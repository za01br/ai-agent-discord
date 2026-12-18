#!/usr/bin/env bash
# claude-profile.sh — run several Claude desktop apps on one Mac, each signed in
# to a different Anthropic account, each with its own Remote Control.
#
#   ./claude-profile.sh create work      -> makes ~/Applications/Claude (work).app
#   ./claude-profile.sh remove work      -> deletes that app (add --purge to delete its data)
#   ./claude-profile.sh create main      -> makes ~/Applications/Claude (main).app: your normal
#                                           account, but able to open while another profile runs
#   ./claude-profile.sh list             -> shows the profiles you have
#
# How it works: the new app is a tiny wrapper that starts the real
# /Applications/Claude.app with
#   --user-data-dir   -> its own login/session/settings (and its own single-instance lock,
#                        so it can run next to your normal Claude)
#   CLAUDE_CONFIG_DIR -> its own Claude Code config + keychain entry, so Remote Control and
#                        Claude Code are registered under that profile's account
# Your normal Claude.app is not touched; it stays your first account.
set -euo pipefail

CLAUDE_APP="${CLAUDE_APP:-/Applications/Claude.app}"
APPS_DIR="$HOME/Applications"
DATA_ROOT="$HOME/Library/Application Support/Claude-Profiles"

die() { echo "error: $*" >&2; exit 1; }

app_path() { echo "$APPS_DIR/Claude ($1).app"; }

check_name() {
  [[ -n "${1:-}" ]] || die "give a profile name, e.g. ./claude-profile.sh create work"
  [[ "$1" =~ ^[A-Za-z0-9_-]+$ ]] || die "profile name may only use letters, digits, - and _"
}

create() {
  local name="$1"; check_name "$name"
  [[ "$(uname)" == "Darwin" ]] || die "this script is for macOS"
  [[ -x "$CLAUDE_APP/Contents/MacOS/Claude" ]] || die "Claude desktop not found at $CLAUDE_APP (set CLAUDE_APP=/path/to/Claude.app)"

  local app; app="$(app_path "$name")"
  local data="$DATA_ROOT/$name"
  mkdir -p "$APPS_DIR"
  [[ "$name" == "main" ]] || mkdir -p "$data/app-data" "$data/claude-config"
  rm -rf "$app"
  mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"

  # Reuse Claude's icon so the wrapper looks like Claude in Finder/Launchpad.
  local icon
  icon="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIconFile' "$CLAUDE_APP/Contents/Info.plist" 2>/dev/null || echo electron)"
  icon="${icon%.icns}"
  cp "$CLAUDE_APP/Contents/Resources/$icon.icns" "$app/Contents/Resources/AppIcon.icns" 2>/dev/null || true

  cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Claude ($name)</string>
  <key>CFBundleDisplayName</key><string>Claude ($name)</string>
  <key>CFBundleIdentifier</key><string>local.claude-profile.$name</string>
  <key>CFBundleExecutable</key><string>launcher</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
</dict>
</plist>
PLIST

  if [[ "$name" == "main" ]]; then
    # Normal account and data. Clicking the regular Claude icon while a profile runs only
    # focuses the already-running "Claude"; starting the binary directly opens a new copy.
    cat > "$app/Contents/MacOS/launcher" <<LAUNCHER
#!/bin/bash
# Starts Claude desktop with your normal account, even while another profile is open.
# Drop any profile setting inherited from where it was started (e.g. a profile's terminal).
unset CLAUDE_CONFIG_DIR
exec "$CLAUDE_APP/Contents/MacOS/Claude" "\$@"
LAUNCHER
  else
    cat > "$app/Contents/MacOS/launcher" <<LAUNCHER
#!/bin/bash
# Starts Claude desktop as profile "$name" (separate account, data and Remote Control).
export CLAUDE_CONFIG_DIR="$data/claude-config"
exec "$CLAUDE_APP/Contents/MacOS/Claude" --user-data-dir="$data/app-data" "\$@"
LAUNCHER
  fi
  chmod +x "$app/Contents/MacOS/launcher"

  codesign --force --sign - "$app" >/dev/null 2>&1 || true   # ad-hoc sign so macOS runs it quietly
  touch "$app"

  echo "Created: $app"
  if [[ "$name" == "main" ]]; then
    echo "Use this instead of the regular Claude icon to open your first account."
    return
  fi
  echo "Data:    $data"
  echo
  echo "Next: open it (Spotlight: \"Claude ($name)\"), sign in with your other account,"
  echo "then turn on Remote Control in its settings. See README.md for the sign-in tip."
}

remove() {
  local name="$1"; check_name "$name"
  rm -rf "$(app_path "$name")"
  echo "Removed app $(app_path "$name")"
  if [[ "${2:-}" == "--purge" && "$name" != "main" ]]; then
    rm -rf "${DATA_ROOT:?}/$name"
    echo "Deleted data $DATA_ROOT/$name"
  else
    echo "Kept data in $DATA_ROOT/$name (use --purge to delete it)"
  fi
}

list() {
  ls -1 "$DATA_ROOT" 2>/dev/null || echo "(no profiles yet)"
}

case "${1:-}" in
  create) create "${2:-}" ;;
  remove) remove "${2:-}" "${3:-}" ;;
  list)   list ;;
  *) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
