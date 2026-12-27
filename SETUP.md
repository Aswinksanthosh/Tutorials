# Setup: pick what you need

Each folder is a **separate, standalone program** with its own installer. Install one, some or all. The same guide as a web page: https://aswinksanthosh.github.io/Tutorials/

Commands go in a terminal (Konsole on Bazzite).

| Folder | What it is | You need first | Install |
|---|---|---|---|
| [replay/](replay/) | Keeps the last 5 or 10 minutes of the screen, saves them as one `.mp4` | Flatpak (built into Bazzite) | `bash replay/install.sh` |
| [steam-clips/](steam-clips/) | Turns Steam's clip folders into plain `.mp4` files in one folder | ffmpeg | `bash steam-clips/install.sh` |
| [sync/](sync/) | Resilio Sync: clips appear on your phone, starts at boot | curl | `bash sync/install.sh` |
| [remotetv/](remotetv/) | Auto-wake TV on HDMI boot, switch port, set volume & hourly weather brightness (Bazzite + Windows) | ADB, Node.js | see its README |
| [vibe-hub/](vibe-hub/) | A page on your phone with a Pull button per code project | git, Node.js 20+, Tailscale | `bash vibe-hub/install.sh` |
| [remotepc/](remotepc/) | Control a **Windows** PC from your phone (its own project) | Windows, Tailscale | see its README |

All at once, asking before each part: `bash install.sh`

## Safety
- No outside server is used. Your clips stay on your devices.
- Scripts only touch your home folder and your own user services. None needs root; one optional step asks for your password to start things at boot.
- The Vibe Hub pairing link contains a secret key: do not post it or share a screenshot of the address bar.
- Read a script before you run it. They are short.

## Known limits
- Controller buttons mapped to F5 to F8 did **not** work in Steam Gaming Mode when tested. Save from the phone, a desktop icon or the terminal.
- Tested on Nvidia only. AMD and Intel are untested.
- Steam's share button refuses files over 100 MB: use sync.

## Check the scripts
`bash tests/test.sh` runs every script against fake system programs in a temporary folder (no Bazzite needed).
