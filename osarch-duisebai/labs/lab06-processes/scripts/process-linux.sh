#!/usr/bin/env bash
# Lab 6, step 33 (Linux side): text evidence for the same figures htop shows.
# Usage: bash scripts/process-linux.sh <pid>    -> evidence/process-linux.txt
set -u
PID=${1:?usage: process-linux.sh <pid>}
cd "$(dirname "$0")/.."
OUT=evidence/process-linux.txt
run() { echo "\$ $*"; eval "$@"; echo; }
{
  echo "Process $PID on $(hostname), $(date '+%Y-%m-%d %H:%M:%S')"
  echo
  run "ps -o pid,ppid,user,stat,vsz,rss,nlwp,cmd -p $PID"
  run "ps -o pid,cmd -p \$(ps -o ppid= -p $PID)"          # the parent
  run "grep -E '^(Name|State|PPid|Threads|VmPeak|VmSize|VmRSS|RssAnon|RssFile|RssShmem|VmSwap)' /proc/$PID/status"
  run "ls -l /proc/$PID/fd"
  run "ls /proc/$PID/fd | wc -l"
  run "pstree -p -s $PID"
} > "$OUT" 2>&1
echo "Written $OUT"
