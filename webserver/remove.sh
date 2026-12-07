#!/bin/sh
# remove.sh $INST_PATH
# Called by OS5 when the user removes the app.

INST_PATH="${1:-/mnt/HD/HD_a2/Nas_Prog/webserver}"

# Stop the server first
"$INST_PATH/stop.sh" 2>/dev/null

# Remove symlinks created by init.sh
rm -f /usr/sbin/webserver-start /usr/sbin/webserver-stop
# Remove only what we published; rmdir fails if anything else still lives
# there, so foreign content is never deleted.
WEB_DIR=/var/www/apps/webserver
rm -f "$WEB_DIR/index.php" "$WEB_DIR/api.php" "$WEB_DIR/desc.xml" "$WEB_DIR/webserver.png"
rmdir "$WEB_DIR" 2>/dev/null

# NOTE: we deliberately do NOT delete the site directory —
# the website content must survive app removal.

echo "[webserver] Removed. Your site directories were left intact."
exit 0
