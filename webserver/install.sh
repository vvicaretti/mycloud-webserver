#!/bin/sh
# install.sh $UPLOAD_PATH $INST_PATH
# Called by the OS5 app framework during installation.

UPLOAD_PATH="$1"
INST_PATH="$2"

cp -af "$UPLOAD_PATH/." "$INST_PATH/"
chmod +x "$INST_PATH"/*.sh "$INST_PATH/bin/"*

mkdir -p "$INST_PATH/var"
if [ ! -f "$INST_PATH/var/webserver.conf" ]; then
    cat > "$INST_PATH/var/webserver.conf" <<'EOF'
# webserver.conf — sourced by start.sh
# Directory that holds the static website. Must be an absolute path on the NAS,
# e.g. /mnt/HD/HD_a2/<ShareName>/<folder>. Set it in the dashboard settings page.
SITE_ROOT=
# Port to listen on.
LISTEN_PORT=8080
EOF
    chmod 644 "$INST_PATH/var/webserver.conf"
fi

exit 0
