#!/bin/sh
# webserver-ctl.sh: central control for the web server app.
# Used by start.sh/stop.sh internals and by the dashboard settings page (api.php).
# Usage: webserver-ctl.sh <action> [inst_path]
#   start    - start caddy using the saved config
#   stop     - stop caddy
#   restart  - stop, then start
#   status   - prints "running <pid>" or "stopped"
#   conf     - prints path of the settings file

APP_DIR="$(readlink -f "$(dirname "$0")/..")"
INST_PATH="${2:-$APP_DIR}"
CONF="$INST_PATH/var/webserver.conf"
PID_FILE=/var/run/webserver.pid

# Read config; SITE_ROOT stays empty until the user configures it.
[ -f "$CONF" ] && . "$CONF"
SITE_ROOT="${SITE_ROOT:-}"
LISTEN_PORT="${LISTEN_PORT:-8080}"

is_running() {
    [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null
}

start_server() {
    if is_running; then
        echo "already running (PID $(cat "$PID_FILE"))"
        return 0
    fi
    if [ -z "$SITE_ROOT" ]; then
        echo "ERROR: no site folder configured; set SITE_ROOT in $CONF" >&2
        return 1
    fi
    if [ ! -x "$INST_PATH/bin/caddy" ]; then
        echo "ERROR: $INST_PATH/bin/caddy not executable" >&2
        return 1
    fi
    if [ ! -d "$SITE_ROOT" ]; then
        echo "ERROR: site folder $SITE_ROOT does not exist" >&2
        return 1
    fi
    mkdir -p "$INST_PATH/var"

    cat > "$INST_PATH/var/Caddyfile" <<EOF
:$LISTEN_PORT {
	root * "$SITE_ROOT"
	file_server
	log {
		output file $INST_PATH/var/access.log
	}
}
EOF

    "$INST_PATH/bin/caddy" run --config "$INST_PATH/var/Caddyfile" \
        >> "$INST_PATH/var/webserver.log" 2>&1 &
    echo $! > "$PID_FILE"
    echo "started (PID $(cat "$PID_FILE"), root=$SITE_ROOT, port=$LISTEN_PORT)"
}

stop_server() {
    if [ -f "$PID_FILE" ]; then
        PID=$(cat "$PID_FILE")
        if kill -0 "$PID" 2>/dev/null; then
            kill "$PID"; sleep 1
            kill -0 "$PID" 2>/dev/null && kill -9 "$PID"
            echo "stopped (PID $PID)"
        else
            echo "already stopped"
        fi
        rm -f "$PID_FILE"
    else
        killall caddy 2>/dev/null && echo "stopped (killed by name)" || echo "already stopped"
    fi
}

case "${1:-}" in
    start)   start_server ;;
    stop)    stop_server ;;
    restart) stop_server; sleep 1; start_server ;;
    status)  if is_running; then echo "running $(cat "$PID_FILE")"; else echo "stopped"; fi ;;
    conf)    echo "$CONF" ;;
    *)       echo "usage: $0 {start|stop|restart|status|conf} [inst_path]" >&2; exit 2 ;;
esac
