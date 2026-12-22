# Vibe Hub

A page on your phone with one **Pull** button per code project on your laptop. It only runs `git pull --ff-only`, so it never overwrites unsaved work. Reachable only over Tailscale.

Web version: https://aswinksanthosh.github.io/Tutorials/#hub

```bash
brew install node     # once, if Node.js 20+ is missing (Bazzite)
bash install.sh       # gets Vibe Hub, makes it start with the laptop, adds a desktop icon
```

Then open the **Vibe Hub** desktop icon and go to Settings, Phones to add your phone (the phone needs Tailscale). Keep the pairing link secret.

Project: https://github.com/Aswinksanthosh/vibe-hub
