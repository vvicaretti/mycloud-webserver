#!/bin/sh
# install.sh $UPLOAD_PATH $INST_PATH
#
# OS5 framework convention (verified against a working app, mycloud-tailscale):
#   $1 = unpacked upload dir, named after the package (…/webserver)
#   $2 = the parent install dir, /mnt/HD/HD_a2/Nas_Prog
# The app dir is $2/<basename>. Some firmware versions may pass the final app
# dir instead, so both are handled below.

path_src="$1"
path_des="$2"

# Normalize: accept either the parent dir or the final app dir as $2
case "$path_des" in
    */Nas_Prog/webserver) APP_DIR="$path_des" ;;
    *)                    APP_DIR="$path_des/$(basename "${path_src:?}")" ;;
esac

# Preserve user settings across upgrades
TMP_CONF=/tmp/webserver.conf.upgrade
[ -f "$APP_DIR/var/webserver.conf" ] && cp -f "$APP_DIR/var/webserver.conf" "$TMP_CONF"

rm -rf "$APP_DIR"
mv -f "$path_src" "$APP_DIR" || { echo "install.sh: mv $path_src -> $APP_DIR failed" >&2; exit 1; }

chmod +x "$APP_DIR"/*.sh "$APP_DIR/bin/"* 2>/dev/null
mkdir -p "$APP_DIR/var"

if [ -f "$TMP_CONF" ]; then
    mv -f "$TMP_CONF" "$APP_DIR/var/webserver.conf"
elif [ ! -f "$APP_DIR/var/webserver.conf" ]; then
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
