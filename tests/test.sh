#!/usr/bin/env bash
# Checks every script with FAKE flatpak/systemctl/ffmpeg programs in a temporary home folder. Run:  bash tests/test.sh
# It cannot prove that the recorder works on your screen; it proves the scripts do what they say.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0; FAIL=0
ok()  { PASS=$((PASS + 1)); }
bad() { FAIL=$((FAIL + 1)); echo "FAIL: $1"; }
eq()  { if [ "$2" = "$3" ]; then ok; else bad "$1 (got '$2', wanted '$3')"; fi; }
has() { if grep -q -- "$3" "$2" 2>/dev/null; then ok; else bad "$1 (no '$3' in $2)"; fi; }

new_home() {
  T="$(mktemp -d)"; export HOME="$T/home"; mkdir -p "$HOME" "$T/bin"
  export PATH="$T/bin:$PATH"; export XDG_RUNTIME_DIR="$T/run"; mkdir -p "$XDG_RUNTIME_DIR"
  export CALLS="$T/calls.log"; : > "$CALLS"
  for c in systemctl loginctl flatpak journalctl; do
    printf '#!/bin/sh\necho "%s $*" >> "$CALLS"\n[ "%s" = flatpak ] && [ "$1" = info ] && exit 0\nexit 0\n' "$c" "$c" > "$T/bin/$c"; chmod +x "$T/bin/$c"
  done
}

# ---- every script parses
for f in "$ROOT"/install.sh "$ROOT"/*/install.sh "$ROOT"/replay/*.sh "$ROOT"/steam-clips/export-clips.sh; do
  bash -n "$f" 2>/dev/null && ok || bad "syntax $f"
done

# ---- replay/save.sh
new_home
mkdir -p "$T/clips"
printf '#!/bin/sh\nexit 0\n' > "$T/bin/pgrep"; chmod +x "$T/bin/pgrep"
printf '#!/bin/sh\necho "$@" >> "$CALLS"\ntouch "$OUT_DIR/Replay_test.mp4"\n' > "$T/bin/pkill"; chmod +x "$T/bin/pkill"
r="$(OUT_DIR="$T/clips" bash "$ROOT/replay/save.sh" 60 2>&1)"; eq "save 60 prints" "$r" "Saved Replay_test.mp4"
has "save 60 sends signal 37" "$CALLS" "^-37 -x gpu-screen-reco"
rm "$T/clips/"*.mp4; : > "$CALLS"
OUT_DIR="$T/clips" bash "$ROOT/replay/save.sh" 600 >/dev/null 2>&1; has "save 600 sends USR1" "$CALLS" "^-USR1"
OUT_DIR="$T/clips" bash "$ROOT/replay/save.sh" 45 >/dev/null 2>&1; eq "save 45 refused" "$?" "2"
printf '#!/bin/sh\nexit 1\n' > "$T/bin/pgrep"
OUT_DIR="$T/clips" bash "$ROOT/replay/save.sh" 60 >/dev/null 2>&1; eq "save when not running fails" "$?" "1"

# ---- replay/set-length.sh
new_home
CONF_DIR="$T/conf" bash "$ROOT/replay/set-length.sh" 600 >/dev/null; has "length 600 env" "$T/conf/replay.env" "REPLAY_SECS=600"; has "length 600 quality" "$T/conf/replay.env" "REPLAY_Q=medium"
has "length restarts the service" "$CALLS" "systemctl --user restart instant-replay.service"
CONF_DIR="$T/conf" bash "$ROOT/replay/set-length.sh" 90 >/dev/null 2>&1; eq "length 90 refused" "$?" "2"

# ---- replay/replay-run.sh picks the screen that exists
new_home
printf '#!/bin/sh\necho "W=$WAYLAND_DISPLAY"\n' > "$T/bin/fake-flatpak"; chmod +x "$T/bin/fake-flatpak"
python3 -c "import socket,sys; s=socket.socket(socket.AF_UNIX); s.bind(sys.argv[1]); input()" "$XDG_RUNTIME_DIR/gamescope-0" < /dev/zero > /dev/null 2>&1 &
G=$!; sleep 0.5
r="$(env -u WAYLAND_DISPLAY FLATPAK="$T/bin/fake-flatpak" DISPLAY=:0 bash "$ROOT/replay/replay-run.sh" x 2>/dev/null)"; eq "Gaming Mode screen picked" "$r" "W=gamescope-0"
python3 -c "import socket,sys; s=socket.socket(socket.AF_UNIX); s.bind(sys.argv[1]); input()" "$XDG_RUNTIME_DIR/wayland-0" < /dev/zero > /dev/null 2>&1 &
W=$!; sleep 0.5
r="$(env -u WAYLAND_DISPLAY FLATPAK="$T/bin/fake-flatpak" DISPLAY=:0 bash "$ROOT/replay/replay-run.sh" x 2>/dev/null)"; eq "Desktop screen preferred" "$r" "W=wayland-0"
kill $G $W 2>/dev/null

# ---- replay/install.sh
new_home
OUT_DIR="$T/clips" INSTALL_DIR="$T/inst" bash "$ROOT/replay/install.sh" --yes >/dev/null 2>&1; eq "replay install exit" "$?" "0"
U="$HOME/.config/systemd/user/instant-replay.service"
has "unit runs the wrapper" "$U" "ExecStart=/usr/bin/bash $T/inst/replay-run.sh"
has "unit writes to the clips folder" "$U" "-o $T/clips"
has "unit reads the length from the env file" "$U" 'REPLAY_SECS}'
[ -x "$T/inst/save.sh" ] && ok || bad "save.sh copied"
has "override for the folder" "$CALLS" "flatpak override --user --filesystem=$T/clips"
has "linger asked for" "$CALLS" "loginctl enable-linger"
OUT_DIR="$T/clips" INSTALL_DIR="$T/inst" bash "$ROOT/replay/install.sh" --remove >/dev/null 2>&1; [ ! -e "$U" ] && ok || bad "remove deletes the unit"

# ---- replay/shortcuts.sh
new_home
printf '#!/bin/sh\necho "kw $*" >> "$CALLS"\n' > "$T/bin/kwriteconfig6"; chmod +x "$T/bin/kwriteconfig6"
APPS_DIR="$T/apps" DESKTOP_DIR="$T/desk" bash "$ROOT/replay/shortcuts.sh" --icons >/dev/null 2>&1; eq "icons exit" "$?" "0"
has "icon exec" "$T/desk/instant-replay-save-60.desktop" "^Exec=bash $ROOT/replay/save.sh 60"
[ -x "$T/desk/instant-replay-save-600.desktop" ] && ok || bad "desktop icon is executable"
APPS_DIR="$T/apps" DESKTOP_DIR="$T/desk" bash "$ROOT/replay/shortcuts.sh" --keys "Ctrl+Alt+" >/dev/null 2>&1
has "key F5 with prefix" "$CALLS" "_launch Ctrl+Alt+F5,none,Replay: save last 1 minute"
has "key F6 is 10 minutes" "$CALLS" "instant-replay-save-600.desktop --key _launch Ctrl+Alt+F6"
APPS_DIR="$T/apps" DESKTOP_DIR="$T/desk" bash "$ROOT/replay/shortcuts.sh" --remove >/dev/null 2>&1; [ ! -e "$T/desk/instant-replay-save-60.desktop" ] && ok || bad "remove icons"

# ---- steam-clips/export-clips.sh
new_home
printf '#!/bin/sh\nfor a; do last="$a"; done\nprintf mp4data > "$last"\n' > "$T/bin/ffmpeg"; chmod +x "$T/bin/ffmpeg"
CL="$T/clips-in"; mkdir -p "$CL/clip_730_20260101_120000/video/bg_730_x" "$T/apps"
S="$CL/clip_730_20260101_120000/video/bg_730_x"; echo a > "$S/init-stream0.m4s"; echo b > "$S/chunk-stream0-00001.m4s"; echo c > "$S/init-stream1.m4s"; echo d > "$S/chunk-stream1-00001.m4s"
printf '"AppState"\n{\n\t"name"\t\t"Test Game"\n}\n' > "$T/apps/appmanifest_730.acf"
run_export() { CLIPS_DIR="$CL" STEAMAPPS_DIR="$T/apps" OUT_DIR="$T/out" MIN_AGE_SECS=0 VIDEO_DIR="$T/none" DONE_DIR="$T/done" "$@" bash "$ROOT/steam-clips/export-clips.sh" 2>&1; }
r="$(run_export env)"; [ -s "$T/out/Test_Game_20260101_120000.mp4" ] && ok || bad "clip converted ($r)"
[ -d "$CL/clip_730_20260101_120000" ] && ok || bad "original kept by default"
rm "$T/out/"*.mp4; rm -f "$T/done/"*
run_export env DELETE_ORIGINALS=1 >/dev/null; [ ! -d "$CL/clip_730_20260101_120000" ] && ok || bad "original deleted with DELETE_ORIGINALS=1"
rm -f "$T/out/"*.mp4

# ---- steam-clips/install.sh
new_home
OUT_DIR="$T/out" INSTALL_DIR="$T/inst" bash "$ROOT/steam-clips/install.sh" --delete-originals </dev/null >/dev/null 2>&1; eq "steam install exit" "$?" "0"
has "service deletes originals" "$HOME/.config/systemd/user/steam-clips-export.service" "DELETE_ORIGINALS=1"
has "timer every 2 min" "$HOME/.config/systemd/user/steam-clips-export.timer" "OnUnitActiveSec=2min"
OUT_DIR="$T/out2" INSTALL_DIR="$T/inst" bash "$ROOT/steam-clips/install.sh" </dev/null >/dev/null 2>&1
if grep -q DELETE_ORIGINALS "$HOME/.config/systemd/user/steam-clips-export.service"; then bad "default keeps originals"; else ok; fi

# ---- sync/install.sh (with a fake Resilio download)
new_home
mkdir -p "$T/pkg"; printf '#!/bin/sh\nsleep 1\n' > "$T/pkg/rslsync"; tar -czf "$T/r.tar.gz" -C "$T/pkg" rslsync
INSTALL_DIR="$T/resilio" bash "$ROOT/sync/install.sh" --tarball "$T/r.tar.gz" >/dev/null 2>&1; eq "sync install exit" "$?" "0"
has "sync unit path" "$HOME/.config/systemd/user/resilio-sync.service" "ExecStart=$T/resilio/rslsync --nodaemon"
has "sync enabled now" "$CALLS" "enable --now resilio-sync.service"
has "sync linger" "$CALLS" "loginctl enable-linger"
INSTALL_DIR="$T/resilio2" bash "$ROOT/sync/install.sh" --tarball "$T/missing.tar.gz" >/dev/null 2>&1; [ $? -ne 0 ] && ok || bad "missing tarball fails"

echo "passed: $PASS  failed: $FAIL"
[ "$FAIL" = 0 ]
