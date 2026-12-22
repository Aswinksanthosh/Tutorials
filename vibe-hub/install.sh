#!/usr/bin/env bash
# Vibe Hub: gets the code from GitHub (or updates it) and runs its own installer, which makes it start with the laptop.
#   bash install.sh
# Needs: git, Node.js 20 or newer (on Bazzite: brew install node), and Tailscale on the laptop and the phone.
set -euo pipefail
DIR="${HUB_DIR:-$HOME/Documents/GitHub/vibe-hub}"
REPO="https://github.com/Aswinksanthosh/vibe-hub"
command -v git >/dev/null 2>&1 || { echo "git was not found." >&2; exit 1; }
command -v node >/dev/null 2>&1 || { echo "Node.js was not found. On Bazzite run: brew install node" >&2; exit 1; }
MAJOR="$(node -p 'process.versions.node.split(".")[0]')"
[ "$MAJOR" -ge 20 ] || { echo "Node.js $MAJOR is too old; version 20 or newer is needed." >&2; exit 1; }
if [ -d "$DIR/.git" ]; then
  git -C "$DIR" pull --ff-only
else
  mkdir -p "$(dirname "$DIR")"
  git clone "$REPO" "$DIR"
fi
bash "$DIR/linux/install.sh"
echo
echo "Next: open the 'Vibe Hub' icon on the desktop, then Settings > Phones to add your phone (it must be on Tailscale)."
