# Steam clips to one folder

Turns every new Steam clip (a folder of small video pieces) into one normal `.mp4` in `~/Videos/Clips`, by itself every 2 minutes. No re-encoding.

Web version: https://aswinksanthosh.github.io/Tutorials/#clips

```bash
bash install.sh                      # install; asks whether to delete Steam's originals (default: no, they are kept)
bash install.sh --delete-originals   # install and delete each Steam clip folder once its .mp4 is complete
bash install.sh --now                # run once right now
bash install.sh --status             # is it running?
bash install.sh --doctor             # why did no .mp4 appear?
bash install.sh --remove             # turn it off (your .mp4 files stay)
```
