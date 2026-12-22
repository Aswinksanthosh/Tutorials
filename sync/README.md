# Sync clips to your phone

Installs Resilio Sync (free Home version), runs it as your user service and starts it at boot. Point it at `~/Videos/Clips` and clips appear on your phone. No size limit.

Web version: https://aswinksanthosh.github.io/Tutorials/#sync

```bash
bash install.sh                                   # download, install, start at boot
bash install.sh --tarball ~/Downloads/resilio-sync_x64.tar.gz   # if the download fails, use a file you downloaded by hand
bash install.sh --status
bash install.sh --remove                          # your synced files stay
```

Then, once, in Desktop mode: open http://localhost:8888/gui/ on the laptop, create the Resilio account, add the folder, and connect the Resilio app on your phone.
