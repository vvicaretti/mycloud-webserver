#!/bin/sh
# stop.sh $INST_PATH
# Launched when the user disables the app in the Web UI.

exec "$(dirname "$(readlink -f "$0")")/bin/webserver-ctl.sh" stop "${1:-/mnt/HD/HD_a2/Nas_Prog/webserver}"
