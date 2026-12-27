# RemoteTv: Auto-Wake TV, Switch HDMI, Set Volume & Hourly Weather Brightness

Turns your living-room Fire TV on automatically when you boot your laptop with the HDMI cable plugged in, switches to your HDMI port (1–4), sets your preferred volume, and adjusts TV brightness from live weather and sunset — plus checks the weather every **1 hour** (only touching the TV when brightness actually changes).

Lives in its own repository: **https://github.com/Aswinksanthosh/RemoteTv**

## Quick install

- **Bazzite (Linux):**
  ```bash
  git clone https://github.com/Aswinksanthosh/RemoteTv
  cd RemoteTv
  which adb || brew install android-platform-tools
  bash linux/tv-wake-install.sh <TV_IP> 3 30 <LAT> <LON>
  ```
- **Windows:**
  Clone `RemoteTv` and double-click **`Setup-TV-Wake.cmd`**.

For full step-by-step instructions, diagrams, and the **How it works** breakdown, open the web guide:
https://aswinksanthosh.github.io/Tutorials/#remotetv
