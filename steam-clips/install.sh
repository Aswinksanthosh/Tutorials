#!/usr/bin/env bash
# Makes the Steam-clips-to-one-folder job run by itself (1 minute after login, then every 2 minutes). No root needed.
#   bash install.sh                     install (asks whether to delete Steam's originals; the default is NO)
#   bash install.sh --delete-originals  install, and delete each Steam clip folder after its .mp4 is complete (and old background recordings)
#   bash install.sh --now               run the job once right now (also shows errors)
#   bash install.sh --status | --doctor | --remove
# It touches only: ~/.config/systemd/user/steam-clips-export.service and .timer, and ~/.local/share/steam-clips/.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="${INSTALL_DIR:-$HOME/.local/share/steam-clips}"
UD="$HOME/.config/systemd/user"
OUT="${OUT_DIR:-$HOME/Videos/Clips}"
DELETE=0
ACTION=install
for a in "$@"; do
  case "$a" in
    --delete-originals) DELETE=1 ;;
    --now) ACTION=now ;;
    --status) ACTION=status ;;
    --doctor) ACTION=doctor ;;
    --remove) ACTION=remove ;;
    *) echo "Unknown option: $a" >&2; exit 2 ;;
  esac
done
case "$ACTION" in
  now) exec bash "$HERE/export-clips.sh" ;;
  status)
    systemctl --user is-enabled steam-clips-export.timer 2>&1 || true
    journalctl --user -u steam-clips-export.service --no-pager -n 8 2>/dev/null | cut -c1-170 || true
    ls -1 "$OUT" 2>/dev/null | tail -5
    exit 0 ;;
  doctor)
    echo "== timer"; systemctl --user is-enabled steam-clips-export.timer 2>&1 || true; systemctl --user is-active steam-clips-export.timer 2>&1 || true
    echo "== ffmpeg"; command -v ffmpeg || echo "ffmpeg NOT FOUND"
    for c in "$HOME"/.local/share/Steam/userdata/*/gamerecordings/clips; do
      echo "== Steam clips waiting: $c"; ls -lt --time-style=+%F_%T "$c" 2>/dev/null | head -6 | cut -c1-110
    done
    echo "== failed (skipped for 20 minutes)"; ls -lt --time-style=+%F_%T "$OUT/.failed" 2>/dev/null | head -5 | cut -c1-110
    echo "== newest mp4"; ls -lt --time-style=+%F_%T "$OUT" 2>/dev/null | head -5 | cut -c1-110
    echo "== run once now"; bash "$HERE/export-clips.sh" 2>&1 | tail -5
    exit 0 ;;
  remove)
    systemctl --user disable --now steam-clips-export.timer 2>/dev/null || true
    rm -f "$UD/steam-clips-export.service" "$UD/steam-clips-export.timer"
    systemctl --user daemon-reload 2>/dev/null || true
    echo "Turned off. The .mp4 files in $OUT stay."
    exit 0 ;;
esac

command -v ffmpeg >/dev/null 2>&1 || echo "Warning: ffmpeg was not found. Install it first (Bazzite has it); clips cannot be converted without it." >&2
case "$OUT$BIN" in *[[:space:]]*) echo "A folder path has a space in it; use paths without spaces." >&2; exit 1 ;; esac
if [ "$DELETE" = 0 ] && [ -t 0 ]; then
  read -r -p "Delete Steam's original clip folders after the .mp4 is made? Your .mp4 stays. [y/N] " a || a=n
  case "${a:-n}" in [Yy]*) DELETE=1 ;; esac
fi
mkdir -p "$UD" "$BIN" "$OUT"
install -m 755 "$HERE/export-clips.sh" "$BIN/export-clips.sh"
ENVLINES="Environment=OUT_DIR=$OUT"
[ "$DELETE" = 1 ] && ENVLINES="$ENVLINES
Environment=DELETE_ORIGINALS=1"
cat > "$UD/steam-clips-export.service" <<UNITEOF
[Unit]
Description=Turn Steam clips into one folder of .mp4 files

[Service]
Type=oneshot
$ENVLINES
ExecStart=/usr/bin/bash $BIN/export-clips.sh
Nice=10
UNITEOF
cat > "$UD/steam-clips-export.timer" <<UNITEOF
[Unit]
Description=Look for new Steam clips every 2 minutes

[Timer]
OnBootSec=1min
OnUnitActiveSec=2min

[Install]
WantedBy=timers.target
UNITEOF
systemctl --user daemon-reload
systemctl --user enable --now steam-clips-export.timer
echo "On. New Steam clips become .mp4 files in $OUT within a couple of minutes."
[ "$DELETE" = 1 ] && echo "Steam's original clip folders are deleted after conversion." || echo "Steam's original files are kept."
echo "Check: bash $HERE/install.sh --status      Run once now: bash $HERE/install.sh --now"
