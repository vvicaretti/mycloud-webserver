#!/bin/sh
# init.sh $APP_PATH
# Called by OS5 after each reboot and when the app is enabled.
# The installer passes the app path as first argument; fall back to our own dir.

if [ -n "$1" ] && [ -x "$1/start.sh" ]; then
    APP_DIR="$1"
else
    APP_DIR="$(dirname "$(readlink -f "$0")")"
fi

chmod +x "$APP_DIR"/*.sh "$APP_DIR"/bin/* 2>/dev/null

# Helper scripts reachable from PATH
ln -sf "$APP_DIR/start.sh" /usr/sbin/webserver-start
ln -sf "$APP_DIR/stop.sh"  /usr/sbin/webserver-stop

# Settings page: CenterType=1 apps are served by the dashboard from
# /var/www/apps/<name> (Apache DocumentRoot is /var/www). The firmware does
# not create this link; the app must publish it here on every boot.
# Published by explicit allowlist so stray files in web/ never go live.
WEB_DIR="/var/www/apps/webserver"
if ! mkdir -p "$WEB_DIR"; then
    logger -t webserver "cannot create $WEB_DIR; settings page will not be published"
elif [ ! -d "$APP_DIR/web" ]; then
    logger -t webserver "$APP_DIR/web missing; settings page will not be published"
else
    ln -sf "$APP_DIR/web/index.php" \
           "$APP_DIR/web/api.php" \
           "$APP_DIR/web/desc.xml" \
           "$APP_DIR/webserver.png" "$WEB_DIR/"
fi

# Recreate default config if it went missing
if [ ! -f "$APP_DIR/var/webserver.conf" ]; then
    mkdir -p "$APP_DIR/var"
    cat > "$APP_DIR/var/webserver.conf" <<'EOF'
# webserver.conf — sourced by start.sh
# Directory that holds the static website. Must be an absolute path on the NAS,
# e.g. /mnt/HD/HD_a2/<ShareName>/<folder>. Set it in the dashboard settings page.
SITE_ROOT=
# Port to listen on.
LISTEN_PORT=8080
EOF
    chmod 644 "$APP_DIR/var/webserver.conf"
fi

exit 0
