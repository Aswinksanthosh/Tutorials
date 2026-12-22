#!/usr/bin/env bash
# Instant replay for Linux (tested on Bazzite, Nvidia): keeps the last 5 or 10 minutes of the screen and saves them as one .mp4 on request.
# Runs as a background service of YOUR user (no root), in Desktop mode and in Steam Gaming Mode.
#   bash install.sh             install (asks before each step)
#   bash install.sh --yes       install without asking
#   bash install.sh --status    is it running?
#   bash install.sh --doctor    print what is needed to see why it does not record (no secrets)
#   bash install.sh --remove    turn it off (your .mp4 files stay)
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP="com.dec05eba.gpu_screen_recorder"
BIN="${INSTALL_DIR:-$HOME/.local/share/instant-replay}"
UD="$HOME/.config/systemd/user"
CONF="$HOME/.config/instant-replay"
OUT="${OUT_DIR:-$HOME/Videos/Clips}"
UNIT="instant-replay.service"
YES=0
ACTION=install
for a in "$@"; do
  case "$a" in
    --yes) YES=1 ;;
    --status) ACTION=status ;;
    --doctor) ACTION=doctor ;;
    --remove) ACTION=remove ;;
    *) echo "Unknown option: $a (use --yes, --status, --doctor or --remove)" >&2; exit 2 ;;
  esac
done
ask() { # ask "question" -> yes/no (always yes with --yes, always no when there is no keyboard)
  [ "$YES" = 1 ] && return 0
  local a=""
  read -r -p "$1 [Y/n] " a || return 1
  case "${a:-y}" in [Yy]*) return 0 ;; *) return 1 ;; esac
}

case "$ACTION" in
  status)
    systemctl --user is-enabled "$UNIT" 2>&1 || true
    systemctl --user is-active "$UNIT" 2>&1 || true
    journalctl --user -u "$UNIT" --no-pager -n 8 2>/dev/null | cut -c1-170 || true
    exit 0 ;;
  doctor)
    echo "== app"; flatpak info "$APP" 2>&1 | head -3 | cut -c1-120
    echo "== folder permission"; flatpak override --user --show "$APP" 2>&1 | head -5
    echo "== service"; systemctl --user is-enabled "$UNIT" 2>&1 || true; systemctl --user is-active "$UNIT" 2>&1 || true
    echo "linger (starts at boot): $(loginctl show-user "${USER:-$(id -un)}" -p Linger 2>/dev/null || echo unknown)"
    echo "== recorder process"; pgrep -ax gpu-screen-reco 2>&1 | cut -c1-170 | head -3 || echo "not running"
    echo "== last lines it printed"; journalctl --user -u "$UNIT" --no-pager -n 15 2>/dev/null | cut -c1-170
    echo "== newest clips"; ls -lt --time-style=+%F_%T "$OUT" 2>/dev/null | head -4 | cut -c1-150
    echo "== screen"; echo "${XDG_CURRENT_DESKTOP:-?} ${XDG_SESSION_TYPE:-?}"
    exit 0 ;;
  remove)
    systemctl --user disable --now "$UNIT" 2>/dev/null || true
    rm -f "$UD/$UNIT"
    systemctl --user daemon-reload 2>/dev/null || true
    echo "Off. Your .mp4 files stay. (The scripts stay in $BIN; delete that folder to remove them too.)"
    exit 0 ;;
esac

# ---- install ----
command -v flatpak >/dev/null 2>&1 || { echo "Flatpak was not found. Bazzite has it built in; on other systems install flatpak first." >&2; exit 1; }
case "$OUT" in *[[:space:]]*) echo "The clips folder path has a space in it; use a path without spaces (OUT_DIR=...)." >&2; exit 1 ;; esac
if ! flatpak info "$APP" >/dev/null 2>&1; then
  if ask "Install the free recorder app GPU Screen Recorder from Flathub?"; then
    flatpak install --user -y flathub "$APP"
  else
    echo "It is needed. Install it later with: flatpak install --user -y flathub $APP" >&2; exit 1
  fi
fi
mkdir -p "$OUT" "$UD" "$BIN" "$CONF"
for f in replay-run.sh save.sh set-length.sh shortcuts.sh; do
  [ -f "$HERE/$f" ] && install -m 755 "$HERE/$f" "$BIN/$f"
done
# the recorder (a Flatpak app) may only write to folders it is allowed to see
case "$OUT" in "$HOME/Videos"|"$HOME/Videos/"*) PERM=xdg-videos ;; *) PERM="$OUT" ;; esac
flatpak override --user --filesystem="$PERM" "$APP"
[ -f "$CONF/replay.env" ] || printf 'REPLAY_SECS=300\nREPLAY_Q=high\n' > "$CONF/replay.env"
cat > "$UD/$UNIT" <<UNITEOF
[Unit]
Description=Instant replay (keeps the last minutes of the screen)

[Service]
# 5 minutes by default; set-length.sh writes 5 or 10 minutes into the env file
Environment=REPLAY_SECS=300 REPLAY_Q=high
EnvironmentFile=-%h/.config/instant-replay/replay.env
ExecStart=/usr/bin/bash $BIN/replay-run.sh -w screen -f 60 -a default_output -c mp4 -k h264 -q \${REPLAY_Q} -r \${REPLAY_SECS} -o $OUT
Restart=on-failure
RestartSec=20

[Install]
WantedBy=default.target
UNITEOF
systemctl --user daemon-reload
systemctl --user enable "$UNIT"
systemctl --user restart "$UNIT"
if ask "Also start it at boot, before you log in (needs 'linger')?"; then
  loginctl enable-linger "${USER:-$(id -un)}" 2>/dev/null || echo "Could not turn on linger without a password. In a terminal run: sudo loginctl enable-linger ${USER:-$(id -un)}"
fi
echo
echo "On. It keeps the last 5 minutes. Clips go to $OUT."
echo "Save a clip:   bash $BIN/save.sh 60      (30, 60, 300 or 600 seconds)"
echo "Keys / icons:  bash $BIN/shortcuts.sh --icons    or    bash $BIN/shortcuts.sh --keys"
echo "10 minutes:    bash $BIN/set-length.sh 600"
echo "Check:         bash $HERE/install.sh --status"
