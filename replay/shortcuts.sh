#!/usr/bin/env bash
# Desktop icons and keyboard keys for the instant replay (KDE Plasma, Desktop mode).
#   bash shortcuts.sh --icons          icons on the desktop and in the app menu: save the last 30 sec / 1 min / 5 min / 10 min
#   bash shortcuts.sh --keys [PREFIX]  KDE keys:  F5 = 1 min   F6 = 10 min   F7 = 30 sec   F8 = 5 min
#                                      (a plain F5 is taken from every program, e.g. browser reload; PREFIX such as Ctrl+Alt+ avoids that)
#   bash shortcuts.sh --remove         remove the icons and the keys
# Steam Gaming Mode: controller buttons did not reach this in our tests, so use the phone, an icon or the terminal there.
set -euo pipefail
BIN="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
case "$BIN" in *[[:space:]]*) echo "This folder path has a space in it; move the scripts to a path without spaces." >&2; exit 1 ;; esac
APPS="${APPS_DIR:-$HOME/.local/share/applications}"
DESK="${DESKTOP_DIR:-$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")}"
ITEMS=("30|F7|30 seconds" "60|F5|1 minute" "300|F8|5 minutes" "600|F6|10 minutes")
KW="$(command -v kwriteconfig6 || command -v kwriteconfig5 || true)"

launcher() { # seconds label -> desktop file text
  printf '[Desktop Entry]\nType=Application\nName=Replay: save last %s\nComment=Save the instant replay as one .mp4\nExec=bash %s/save.sh %s\nIcon=media-record\nTerminal=false\nCategories=AudioVideo;\n' "$2" "$BIN" "$1"
}
make_launchers() { # $1 = also on the desktop (1/0)
  mkdir -p "$APPS"
  [ "$1" = 1 ] && mkdir -p "$DESK"
  for it in "${ITEMS[@]}"; do
    IFS='|' read -r secs key label <<<"$it"
    f="instant-replay-save-$secs.desktop"
    launcher "$secs" "$label" > "$APPS/$f"; chmod +x "$APPS/$f"
    if [ "$1" = 1 ]; then
      cp "$APPS/$f" "$DESK/$f"; chmod +x "$DESK/$f"
      command -v gio >/dev/null 2>&1 && gio set "$DESK/$f" metadata::trusted true 2>/dev/null || true
    fi
  done
  command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS" 2>/dev/null || true
}
table() {
  echo "The same keys by hand: System Settings > Keyboard > Shortcuts > Add New > Command, and type:"
  for it in "${ITEMS[@]}"; do
    IFS='|' read -r secs key label <<<"$it"
    printf '  %-3s  bash %s/save.sh %s     (last %s)\n' "${PREFIX:-}$key" "$BIN" "$secs" "$label"
  done
}

case "${1:-}" in
  --icons)
    make_launchers 1
    echo "Done. Four icons ('Replay: save last ...') are on your desktop and in the app menu."
    ;;
  --keys)
    PREFIX=""
    if [ -n "${2:-}" ] && [ "${2#--}" = "$2" ]; then PREFIX="$2"; fi
    make_launchers 0
    if [ -z "$KW" ]; then
      echo "kwriteconfig was not found (this is not KDE Plasma?), so the keys were not set."; table; exit 0
    fi
    for it in "${ITEMS[@]}"; do
      IFS='|' read -r secs key label <<<"$it"
      "$KW" --file kglobalshortcutsrc --group services --group "instant-replay-save-$secs.desktop" --key _launch "${PREFIX}${key},none,Replay: save last $label"
    done
    echo "Keys written (untested on your system). Log out and back in so KDE loads them."
    echo "If a key does nothing afterwards, add it by hand:"; table
    ;;
  --remove)
    for it in "${ITEMS[@]}"; do
      IFS='|' read -r secs key label <<<"$it"
      f="instant-replay-save-$secs.desktop"
      rm -f "$APPS/$f" "$DESK/$f"
      [ -n "$KW" ] && "$KW" --file kglobalshortcutsrc --group services --group "$f" --key _launch --delete 2>/dev/null || true
    done
    echo "Icons and keys removed."
    ;;
  *) echo "Use --icons, --keys [PREFIX] or --remove." >&2; exit 2 ;;
esac
