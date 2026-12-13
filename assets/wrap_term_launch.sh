#!/usr/bin/env sh

cat ~/.local/state/lumen/sequences.txt 2>/dev/null

exec "$@"
