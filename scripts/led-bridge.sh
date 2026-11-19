#!/usr/bin/env bash
#
# led-bridge.sh - feed CHUNITHM slider LED frames to backflow on Linux.
#
# segatools can only hand LED data to two places on Windows: a named pipe
# (\\.\pipe\chuni_led) or a serial port. On Linux the named pipe needs the
# Outflow bridge running inside the Wine prefix, which is fiddly; the serial
# port is just a Unix device, so it can be bridged with socat alone.
#
#   segatools -> COM5 -> PTY -> socat -> backflow chuniio socket -> iPad
#
# Usage:
#   ./led-bridge.sh            start in the foreground
#   ./led-bridge.sh -d         start in the background
#   ./led-bridge.sh -k         stop a background instance
#
# segatools.ini needs:
#   [led]
#   controllerLedOutputPipe=0
#   controllerLedOutputSerial=1
#   serialPort=COM5
#   serialBaud=921600
#
set -euo pipefail

SOCK="${SOCK:-/tmp/chuniio_rgb.sock}"
LINK="${LINK:-/tmp/chuni_led_pty}"
PORT="${PORT:-COM5}"
LOG="${LOG:-/tmp/chuni-led-bridge.log}"
PIDFILE="${PIDFILE:-/tmp/chuni-led-bridge.pid}"
GAME_PREFIX="${GAME_PREFIX:-$HOME/CHUNI/Chuni-Charewa2/pfx}"
# Wine prefixes whose dosdevices must point at the PTY. The game runs in its own
# prefix, not ~/.wine, so linking only the default prefix leaves the game opening
# /dev/ttyS* (root:dialout) and silently dropping every LED frame. The launcher
# directory also carries a dosdevices tree, so link that as well when it exists.
if [[ -n ${WINE_DEVICES:-} ]]; then
    PREFIXES=("$WINE_DEVICES")
else
    PREFIXES=(
        "$GAME_PREFIX/dosdevices"
        "$(dirname "$GAME_PREFIX")/dosdevices"
        "$HOME/.wine/dosdevices"
    )
fi

info() { printf 'led-bridge: %s\n' "$*"; }
die() { printf 'led-bridge: %s\n' "$*" >&2; exit 1; }

stop() {
    if [[ -f $PIDFILE ]]; then
        local pid
        pid="$(cat "$PIDFILE")"
        if kill -0 "$pid" 2>/dev/null; then
            kill "$pid" 2>/dev/null || true
            info "stopped pid $pid"
        fi
        rm -f "$PIDFILE"
    fi
    pkill -f "socat PTY,link=$LINK" 2>/dev/null || true
    rm -f "$LINK"
}

start() {
    command -v socat >/dev/null || die "socat is required (apt install socat)"

    local found=0
    for devices in "${PREFIXES[@]}"; do
        [[ -d $devices ]] && found=1
    done
    (( found )) || die "no Wine prefix dosdevices found (looked in ${PREFIXES[*]})"

    # Wine recreates dosdevices/com* pointing at /dev/ttyS* every time it boots
    # the wineserver, which clobbers our symlink and (since /dev/ttyS* is
    # root:dialout) makes the port unopenable. Boot each prefix's server first so
    # our links survive.
    for devices in "${PREFIXES[@]}"; do
        [[ -d $devices ]] || continue
        local prefix
        prefix="$(dirname "$devices")"
        WINEPREFIX="$prefix" wineserver -p >/dev/null 2>&1 || true
    done
    for _ in $(seq 1 40); do
        pgrep -x wineserver >/dev/null && break
        pgrep -x wineserver64 >/dev/null && break
        sleep 0.25
    done

    rm -f "$LINK"

    # socat exits if backflow is not listening yet, so keep retrying. The PTY
    # link only exists while socat runs, which is what the caller waits on.
    # Detach every fd so a caller piping our output does not block on the loop.
    (
        while :; do
            socat "PTY,link=$LINK,raw,echo=0" "UNIX-CONNECT:$SOCK" >>"$LOG" 2>&1 || true
            sleep 1
        done
    ) </dev/null >>"$LOG" 2>&1 &
    local pid=$!
    echo "$pid" > "$PIDFILE"

    for _ in $(seq 1 60); do
        [[ -e $LINK ]] && break
        sleep 0.25
    done
    [[ -e $LINK ]] || die "socat never created $LINK (see $LOG)"

    local pty
    pty="$(readlink -f "$LINK")"
    for devices in "${PREFIXES[@]}"; do
        [[ -d $devices ]] || continue
        ln -sfn "$pty" "$devices/${PORT,,}"
        info "$PORT -> $pty -> $SOCK (${devices%/*})"
    done

    if [[ ! -S $SOCK ]]; then
        info "waiting for backflow to create $SOCK"
    fi
}

case "${1:-}" in
    -k|--stop) stop ;;
    -d|--daemon)
        start
        info "running in the background (pid $(cat "$PIDFILE")), log: $LOG"
        ;;
    ""|--foreground)
        start
        info "bridging; press Ctrl-C to stop"
        trap 'stop; exit 0' INT TERM
        wait "$(cat "$PIDFILE")"
        ;;
    *) die "unknown option: $1" ;;
esac
