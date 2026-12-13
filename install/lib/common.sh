#!/usr/bin/env bash

LUMEN_MARKER="lumen"
LUMEN_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
LUMEN_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
LUMEN_STATE_DIR="$LUMEN_STATE_HOME/lumen"
LUMEN_BIN_DIR="$HOME/.local/bin"
LUMEN_MODE_FILE="$LUMEN_STATE_DIR/mode"
LUMEN_DRY_RUN=0

lumen_log() {
    printf '  %s\n' "$*"
}

lumen_step() {
    printf '\n== %s\n' "$*"
}

lumen_warn() {
    printf '  ! %s\n' "$*" >&2
}

lumen_die() {
    printf '  x %s\n' "$*" >&2
    exit 1
}

lumen_run() {
    if ((LUMEN_DRY_RUN)); then
        printf '  [dry] %s\n' "$*"
        return 0
    fi
    "$@"
}

lumen_has() {
    command -v "$1" >/dev/null 2>&1
}

lumen_backup_once() {
    local file=$1 stamp
    [[ -f $file ]] || return 1
    stamp="$file.bak.lumen"
    if [[ ! -e $stamp ]]; then
        lumen_run cp -a "$file" "$stamp"
    fi
    printf '%s\n' "$stamp"
}

lumen_block_start() {
    printf -- '-- >>> %s: %s' "$LUMEN_MARKER" "$1"
}

lumen_block_end() {
    printf -- '-- <<< %s: %s' "$LUMEN_MARKER" "$1"
}

lumen_has_block() {
    grep -qF -- "$(lumen_block_start "$2")" "$1" 2>/dev/null
}

lumen_write_block() {
    local file=$1 name=$2 body=$3 tmp
    tmp=$(mktemp)
    awk -v start="$(lumen_block_start "$name")" -v end="$(lumen_block_end "$name")" '
        $0 == start { skip = 1; next }
        $0 == end { skip = 0; next }
        !skip { print }
    ' "$file" > "$tmp"

    {
        cat "$tmp"
        printf '%s\n' "$(lumen_block_start "$name")"
        printf '%s\n' "$body"
        printf '%s\n' "$(lumen_block_end "$name")"
    } > "$tmp.out"

    lumen_run install -Dm644 "$tmp.out" "$file"
    rm -f "$tmp" "$tmp.out"
}

lumen_remove_block() {
    local file=$1 name=$2 tmp
    lumen_has_block "$file" "$name" || return 0
    tmp=$(mktemp)
    awk -v start="$(lumen_block_start "$name")" -v end="$(lumen_block_end "$name")" '
        $0 == start { skip = 1; next }
        $0 == end { skip = 0; next }
        !skip { print }
    ' "$file" > "$tmp"
    lumen_run install -Dm644 "$tmp" "$file"
    rm -f "$tmp"
}

lumen_ensure_dir() {
    lumen_run mkdir -p "$1"
}
