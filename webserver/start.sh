#!/bin/sh
# start.sh $INST_PATH
# Launched when the user enables the app, and after init.sh on reboot.

INST_PATH="${1:-/mnt/HD/HD_a2/Nas_Prog/webserver}"

exec "$(dirname "$(readlink -f "$0")")/bin/webserver-ctl.sh" start "$INST_PATH"
