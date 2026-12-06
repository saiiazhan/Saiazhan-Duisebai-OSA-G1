#!/usr/bin/env bash
# bandit.sh - connect to a given OverTheWire Bandit level over SSH.
# Usage: ./bandit.sh <level>      e.g. ./bandit.sh 5
set -euo pipefail

readonly HOST="bandit.labs.overthewire.org"
readonly PORT=2220
readonly MAX_LEVEL=34

usage() {
    echo "Usage: $0 <level>   (level = whole number 0-${MAX_LEVEL})" >&2
}

if [[ $# -ne 1 ]]; then
    echo "Error: expected exactly one argument, the level number." >&2
    usage
    exit 1
fi

level="$1"

if [[ ! "$level" =~ ^[0-9]+$ ]]; then
    echo "Error: '$level' is not a number." >&2
    usage
    exit 1
fi

# 10# forces base 10 so that '08' is not read as invalid octal
level=$((10#$level))

if (( level > MAX_LEVEL )); then
    echo "Error: level ${level} is out of range (0-${MAX_LEVEL})." >&2
    usage
    exit 1
fi

echo "Connecting to bandit${level}@${HOST}:${PORT} ..."
exec ssh -p "$PORT" "bandit${level}@${HOST}"
