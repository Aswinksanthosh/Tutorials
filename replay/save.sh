#!/usr/bin/env bash
# Saves the instant replay as ONE .mp4 in the clips folder.
#   bash save.sh 30      last 30 seconds
#   bash save.sh 60      last 1 minute
#   bash save.sh 300     last 5 minutes
#   bash save.sh 600     everything the recorder holds (up to 10 minutes)   <- default
# Anything else is refused. Prints one line, and shows a desktop notification when it was not started from a terminal.
set -euo pipefail
OUT="${OUT_DIR:-$HOME/Videos/Clips}"
PGREP="${PGREP:-pgrep}"; PKILL="${PKILL:-pkill}"
say() {
  echo "$1"
  if [ ! -t 1 ] && command -v notify-send >/dev/null 2>&1; then notify-send "Instant replay" "$1" || true; fi
}
# GPU Screen Recorder saves "the last N seconds" when it gets a real-time signal: SIGRTMIN+2 = 30 s, +3 = 60 s, +4 = 5 min
# (from its documentation, from memory: unverified on your system). SIGUSR1 saves the whole buffer.
case "${1:-600}" in
  30)  SIG="-$((34 + 2))" ;;
  60)  SIG="-$((34 + 3))" ;;
  300) SIG="-$((34 + 4))" ;;
  600) SIG="-USR1" ;;
  *) echo "Only 30, 60, 300 or 600 seconds can be saved." >&2; exit 2 ;;
esac
PROC="gpu-screen-reco"   # the program's name as Linux shows it (cut to 15 letters)
if ! "$PGREP" -x "$PROC" >/dev/null 2>&1; then
  say "Instant replay is not running. Start it: systemctl --user start instant-replay.service"
  exit 1
fi
START="$(date +%s)"
"$PKILL" "$SIG" -x "$PROC"
for _ in $(seq 1 20); do
  sleep 0.5
  f="$(find "$OUT" -maxdepth 1 -type f -name '*.mp4' -newermt "@$START" 2>/dev/null | head -1)"
  if [ -n "$f" ]; then say "Saved $(basename "$f")"; exit 0; fi
done
say "Asked the recorder to save, but no new .mp4 appeared in $OUT within 10 seconds."
exit 1
