# Instant replay

Keeps the last 5 or 10 minutes of your screen. Press save and they become one `.mp4` in `~/Videos/Clips`. Works in Desktop mode and Steam Gaming Mode.

Web version: https://aswinksanthosh.github.io/Tutorials/#replay

```bash
bash install.sh                                          # install (asks first; --yes to skip the questions)
bash ~/.local/share/instant-replay/save.sh 60            # save the last 30, 60, 300 or 600 seconds
bash ~/.local/share/instant-replay/shortcuts.sh --icons  # desktop icons
bash ~/.local/share/instant-replay/shortcuts.sh --keys   # KDE keys: F5 = 1 min, F6 = 10 min, F7 = 30 sec, F8 = 5 min
bash ~/.local/share/instant-replay/set-length.sh 600     # keep 10 minutes (300 = back to 5)
bash install.sh --status                                 # is it running?
bash install.sh --doctor                                 # why not?
bash install.sh --remove                                 # turn it off (your .mp4 files stay)
```

A plain F5 is taken from every program; use `--keys Ctrl+Alt+` to avoid that. Keys are untested on your system.
