# Web Server app for WD My Cloud OS5

A generic static-website server app (Caddy 2.11.9) for WD My Cloud OS5 NAS
(built for the **EX2100**; other models just need a different `-m` model name,
see below). It serves **any folder on the NAS** as a website on a configurable
port, managed from a settings page inside the WD dashboard.

The app ships with **no built-in site path** — you pick the folder and port in
the dashboard after installing. The server refuses to start until a folder is
set.

## What's inside

    webserver/
    ├── apkg.rc            package metadata (read by mksapkg-OS5)
    ├── preinst.sh         install hook (no-op)
    ├── install.sh         copies app into /mnt/HD/HD_a2/Nas_Prog/webserver,
    │                      writes default var/webserver.conf on first install
    ├── init.sh            after-reboot hook (PATH symlinks)
    ├── start.sh / stop.sh thin wrappers around bin/webserver-ctl.sh
    ├── remove.sh          uninstall hook (leaves your site folder intact)
    ├── clean.sh           cleans generated apkg.xml / apkg.sign
    ├── webserver.png      dashboard icon
    ├── bin/caddy          Caddy 2.11.9, linux armv7, statically linked
    ├── bin/webserver-ctl.sh  start/stop/restart/status + writes Caddyfile
    └── web/               dashboard settings page (index.php, api.php, desc.xml)
                           served at /apps/webserver/ once installed

Settings (`webserver/var/webserver.conf`, editable from the UI):

    SITE_ROOT=        # absolute path of the folder to serve, e.g. /mnt/HD/HD_a2/<Share>/<site>
    LISTEN_PORT=8080

NAS share folders live under `/mnt/HD/HD_a2/<ShareName>/...`.

## Build

    ./build.sh
    # → WDMyCloudEX2100_webserver_1.0.0.bin (+ .sha256)

Uses Docker (linux/amd64 emulation) to run WD's `mksapkg-OS5` packer, including
the OpenSSL legacy-provider shim needed for its Blowfish `apkg.sign` step.

For another model, change `-m WDMyCloudEX2100` in `build.sh` (valid model names
are embedded in `mksapkg-OS5`; e.g. `MyCloudEX2Ultra`, `WDMyCloudEX4100`,
`MyCloudPR4100`) and rebuild.

## Install

1. WD dashboard → **Apps** → **Install an app manually** → choose the `.bin`.
2. The app installs to `/mnt/HD/HD_a2/Nas_Prog/webserver/`.
3. Open the **Web Server** app in the dashboard, set the **site folder**
   (absolute NAS path) and **port**, then Start.
4. Your site is at `http://<nas-ip>:<port>/`.

## References

- App format / packer: https://github.com/WDCommunity/wdpksrc (mksapkg-OS5)
- Format notes: https://github.com/goldstar611/WesternDigital-MyCloud-Apps
- Working app template: https://github.com/la32094uf/mycloud-tailscale
