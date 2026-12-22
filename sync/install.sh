#!/usr/bin/env bash
# Resilio Sync (free Home version) for Linux: downloads it, runs it as a background service of YOUR user, and starts it at boot.
# Resilio then keeps a folder (for example your clips) identical on your laptop and your phone.
#   bash install.sh                     download from Resilio's website and install
#   bash install.sh --tarball FILE      use a file you already downloaded (resilio-sync_x64.tar.gz) instead
#   bash install.sh --status | --remove
set -euo pipefail
URL="${RESILIO_URL:-https://download-cdn.resilio.com/stable/linux/resilio-sync/x64/0/resilio-sync_x64.tar.gz}"   # Resilio's Linux download (unverified from here; if it fails, download it by hand and use --tarball)
DEST="${INSTALL_DIR:-$HOME/.local/share/resilio-sync}"
UD="$HOME/.config/systemd/user"
TARBALL=""
ACTION=install
while [ $# -gt 0 ]; do
  case "$1" in
    --tarball) TARBALL="${2:-}"; [ -n "$TARBALL" ] || { echo "--tarball needs a file name" >&2; exit 2; }; shift ;;
    --status) ACTION=status ;;
    --remove) ACTION=remove ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done
case "$ACTION" in
  status)
    systemctl --user is-enabled resilio-sync.service 2>&1 || true
    systemctl --user is-active resilio-sync.service 2>&1 || true
    echo "linger (starts at boot): $(loginctl show-user "${USER:-$(id -un)}" -p Linger 2>/dev/null || echo unknown)"
    exit 0 ;;
  remove)
    systemctl --user disable --now resilio-sync.service 2>/dev/null || true
    rm -f "$UD/resilio-sync.service"
    systemctl --user daemon-reload 2>/dev/null || true
    echo "Off. Your synced files and Resilio's settings (~/.sync) stay. The program stays in $DEST; delete that folder to remove it."
    exit 0 ;;
esac
case "$DEST" in *[[:space:]]*) echo "The install path has a space in it; use one without spaces." >&2; exit 1 ;; esac
mkdir -p "$DEST" "$UD"
if [ -z "$(find "$DEST" -name rslsync -type f 2>/dev/null | head -1)" ]; then
  if [ -z "$TARBALL" ]; then
    command -v curl >/dev/null 2>&1 || { echo "curl was not found. Download Resilio by hand and run: bash install.sh --tarball FILE" >&2; exit 1; }
    TARBALL="$(mktemp -t resilio.XXXXXX.tar.gz)"
    echo "Downloading Resilio Sync..."
    curl -fL --retry 2 -o "$TARBALL" "$URL" || { rm -f "$TARBALL"; echo "The download failed. Download the Linux x64 .tar.gz from Resilio's website by hand, then run: bash install.sh --tarball FILE" >&2; exit 1; }
  fi
  tar -xzf "$TARBALL" -C "$DEST"
fi
RSL="$(find "$DEST" -name rslsync -type f | head -1)"
[ -n "$RSL" ] || { echo "rslsync was not found inside the download. Check the file." >&2; exit 1; }
chmod +x "$RSL"
cat > "$UD/resilio-sync.service" <<UNITEOF
[Unit]
Description=Resilio Sync

[Service]
ExecStart=$RSL --nodaemon
Restart=on-failure

[Install]
WantedBy=default.target
UNITEOF
systemctl --user daemon-reload
systemctl --user enable --now resilio-sync.service
loginctl enable-linger "${USER:-$(id -un)}" 2>/dev/null || echo "Could not turn on linger without a password. In a terminal run: sudo loginctl enable-linger ${USER:-$(id -un)}   (so it also starts at boot)"
echo
echo "Resilio Sync is running and starts at boot."
echo "Finish the setup once, in Desktop mode: open http://localhost:8888/gui/ in a browser on this laptop, create the Resilio account, add your clips folder,"
echo "then install Resilio on your phone and connect it to that folder."
