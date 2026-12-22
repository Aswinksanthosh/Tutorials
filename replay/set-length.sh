#!/usr/bin/env bash
# How long the instant replay keeps: 5 or 10 minutes. A longer buffer uses more RAM, so 10 minutes also lowers the quality one step.
# The recorder restarts, so its buffer is empty for a moment.
#   bash set-length.sh 300     5 minutes (default)
#   bash set-length.sh 600     10 minutes (use it for a long fight, then switch back)
set -euo pipefail
case "${1:-}" in
  300) Q=high ;;
  600) Q=medium ;;
  *) echo "Choose 300 (5 minutes) or 600 (10 minutes)." >&2; exit 2 ;;
esac
DIR="${CONF_DIR:-$HOME/.config/instant-replay}"
mkdir -p "$DIR"
printf 'REPLAY_SECS=%s\nREPLAY_Q=%s\n' "$1" "$Q" > "$DIR/replay.env"
systemctl --user restart instant-replay.service
echo "Replay now keeps $(( $1 / 60 )) minutes. The recorder restarted, so it starts empty."
