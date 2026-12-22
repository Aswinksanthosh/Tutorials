#!/usr/bin/env bash
# Asks about each program and runs its installer. Every folder also works alone: bash replay/install.sh, bash sync/install.sh ...
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ask() { local a=""; read -r -p "$1 [y/N] " a || return 1; case "${a:-n}" in [Yy]*) return 0 ;; *) return 1 ;; esac; }
echo "Pick what you need. Each part is separate; say n to skip."
echo
ask "1. Instant replay (save the last minutes of your game as .mp4)?"          && bash "$HERE/replay/install.sh"
ask "2. Steam clips to one folder of .mp4 files?"                              && bash "$HERE/steam-clips/install.sh"
ask "3. Resilio Sync (clips appear on your phone, starts at boot)?"            && bash "$HERE/sync/install.sh"
ask "4. Vibe Hub (a page on your phone with a Pull button per project)?"       && bash "$HERE/vibe-hub/install.sh"
echo
echo "RemotePc (control a Windows PC from your phone) is for Windows, see remotepc/README.md."
