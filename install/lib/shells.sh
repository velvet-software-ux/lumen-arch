#!/usr/bin/env bash

set -u

LUMEN_STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/lumen"
LUMEN_MODE_FILE="$LUMEN_STATE_DIR/mode"

lumen_mode() {
    local mode=""
    [[ -r $LUMEN_MODE_FILE ]] && mode=$(head -1 "$LUMEN_MODE_FILE")
    printf '%s\n' "${mode:-lumen}"
}

lumen_set_mode() {
    mkdir -p "$LUMEN_STATE_DIR"
    printf '%s\n' "$1" > "$LUMEN_MODE_FILE"
}

lumen_instances() {
    quickshell list -a -j 2>/dev/null
}

lumen_pids() {
    local pattern=$1
    lumen_instances | awk -v pat="$pattern" '
        /"config_path"/ {
            line = $0
            sub(/.*"config_path"[[:space:]]*:[[:space:]]*"/, "", line)
            sub(/".*/, "", line)
            path = line
        }
        /"pid"/ {
            line = $0
            sub(/.*"pid"[[:space:]]*:[[:space:]]*/, "", line)
            sub(/[^0-9].*/, "", line)
            if (path ~ pat && line != "") print line
        }
    '
}

lumen_omarchy_pids() {
    lumen_pids '/omarchy/shell/shell[.]qml$'
}

lumen_lumen_pids() {
    lumen_pids 'quickshell/(lumen|default)/shell[.]qml$|/lumen/shell[.]qml$'
}

lumen_any_shell_pids() {
    lumen_pids 'shell[.]qml$'
}

lumen_stop_pids() {
    local pid alive
    for pid in "$@"; do
        [[ -n $pid ]] && kill "$pid" 2>/dev/null
    done

    for _ in $(seq 1 40); do
        alive=0
        for pid in "$@"; do
            [[ -n $pid ]] && kill -0 "$pid" 2>/dev/null && alive=1
        done
        ((alive)) || return 0
        sleep 0.1
    done

    for pid in "$@"; do
        [[ -n $pid ]] && kill -9 "$pid" 2>/dev/null
    done
}

lumen_wait_for() {
    local pattern=$1
    for _ in $(seq 1 60); do
        lumen_pids "$pattern" | grep -q . && return 0
        sleep 0.25
    done
    return 1
}

lumen_stop_omarchy_shell() {
    local pid pids attempt

    pkill -f '/usr/share/omarchy/bin/omarchy-restart-shell$' 2>/dev/null

    for attempt in 1 2 3 4 5 6 7 8; do
        pids=$(lumen_omarchy_pids)
        [[ -z $pids ]] && return 0

        for pid in $pids; do
            quickshell kill --pid "$pid" >/dev/null 2>&1
        done

        sleep 0.2

        pids=$(lumen_omarchy_pids)
        if [[ -n $pids ]]; then
            lumen_stop_pids $pids
        fi

        pkill -f '/usr/share/omarchy/bin/omarchy-launch-shell$' 2>/dev/null
        sleep 0.2
    done

    [[ -z $(lumen_omarchy_pids) ]]
}
