#!/usr/bin/env bash
set -euo pipefail
trap 'echo "tool.sh: error on line $LINENO" >&2' ERR

usage() {
    echo "Usage: tool.sh disk | users | check NAME | newuser NAME | -h"
}
bad() {
    { printf 'tool.sh: %s. ' "$1"; usage; } >&2
    exit 2
}
disk() { df -h; }
users() { who; }
check() {
    id "$user" 2>/dev/null || { echo "tool.sh: account '$user' not found." >&2; exit 1; }
}
newuser() {
    if id "$user" &>/dev/null; then
        echo "tool.sh: account '$user' already exists - nothing changed." >&2
        exit 3
    fi
    if [[ "$EUID" != 0 ]]; then
        echo "tool.sh: run with sudo to create an account." >&2
        exit 1
    fi
    if [[ -e "/home/$user" || -L "/home/$user" ]]; then
        echo "tool.sh: existing home path, inspect it before creating the account." >&2
        exit 1
    fi
    getent group staff >/dev/null || groupadd staff
    useradd -m -U -d "/home/$user" -s /bin/bash -G staff "$user"
    chmod 750 "/home/$user"
    passwd "$user"
    chage -d 0 "$user"
    echo "Created $user. Change the password at first login."
}

action="${1:-}"
user="${2:-}"
if (( $# == 0 )); then
    echo '1 Disk usage | 2 Logged-on users | 3 Check account | 4 New user'
    read -r -p 'Choice: ' action || bad 'Choose 1-4'
    if [[ "$action" =~ ^(3|4|check|newuser)$ ]]; then
        read -r -p 'User name: ' user || bad 'Give a user name'
    fi
fi
if [[ "$action" =~ ^(3|4|check|newuser)$ ]]; then
    (( $# <= 2 )) || bad 'Too many arguments'
    [[ -n "$user" ]] || bad 'Give a user name, e.g. dabenova'
    export LC_ALL=C
    [[ "$user" =~ ^[a-z][a-z0-9]{2,15}$ ]] || bad 'Use 3-16 lowercase letters or digits starting with a letter'
else
    (( $# <= 1 )) || bad 'Unexpected argument'
fi
case "$action" in
    -h|--help) usage ;;
    disk|1) disk ;;
    users|2) users ;;
    check|3) check ;;
    newuser|4) newuser ;;
    *) bad 'Unknown entry' ;;
esac
