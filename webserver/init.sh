#!/bin/sh
# init.sh $INST_PATH
# Called by OS5 after each reboot before start.sh.

INST_PATH="$1"

# Make helper scripts reachable from PATH
ln -sf "$INST_PATH/start.sh" /usr/sbin/webserver-start
ln -sf "$INST_PATH/stop.sh"  /usr/sbin/webserver-stop

exit 0
