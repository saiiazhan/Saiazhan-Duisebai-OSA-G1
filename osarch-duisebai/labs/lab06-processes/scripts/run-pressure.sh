#!/usr/bin/env bash
# Lab 6, steps 35-36: memory pressure on the Linux guest, with evidence.
# Writes evidence/memory-pressure.txt and evidence/kernel-log-extract.txt.
#
# Run from the lab folder:   bash scripts/run-pressure.sh
# Needs sudo only for reading the kernel log at the end.
set -u
cd "$(dirname "$0")/.."
OUT=evidence/memory-pressure.txt
LOG=evidence/kernel-log-extract.txt
HOG_OUT=evidence/memhog-output.txt
START=$(date '+%Y-%m-%d %H:%M:%S')

snap() {  # one labelled sample: the command and its output
  echo "----- $1  $(date '+%H:%M:%S') -----"
  echo '$ free -h';               free -h
  echo '$ swapon --show';         swapon --show
  echo
}

{
  echo "Lab 6 memory pressure run on $(hostname), started $START"
  echo '$ uname -a'; uname -a
  echo '$ nproc'; nproc
  echo
  echo "=================== BEFORE ==================="
  snap "before"
  echo '$ vmstat 1 3'; vmstat 1 3
  echo
} > "$OUT"

if ! swapon --show | grep -q .; then
  echo "WARNING: no swap is active - the machine will go straight to OOM." | tee -a "$OUT"
  echo "Create swap first (see the guide), or record this as what went wrong." | tee -a "$OUT"
fi

echo "=================== DURING ===================" >> "$OUT"
python3 scripts/memhog.py "${CHUNK_MB:-64}" "${DELAY:-0.3}" > "$HOG_OUT" 2>&1 &
HOG=$!
echo "memhog started, pid $HOG (output in $HOG_OUT)" | tee -a "$OUT"

# Sample every 2 s while the hog is alive. Look at the timestamps afterwards:
# gaps much longer than 2 s are the machine becoming unresponsive.
while kill -0 "$HOG" 2>/dev/null; do
  snap "during" >> "$OUT"
  echo '$ vmstat 1 2 | tail -1   (si/so = swap in/out per second)' >> "$OUT"
  vmstat 1 2 | tail -1 >> "$OUT"
  echo >> "$OUT"
  sleep 1
done
wait "$HOG"; RC=$?
echo "memhog exited with code $RC (137 = killed by SIGKILL, i.e. the OOM killer)" | tee -a "$OUT"
echo "Last lines from memhog:" >> "$OUT"; tail -5 "$HOG_OUT" >> "$OUT"
echo >> "$OUT"

sleep 5
echo "=================== AFTER ====================" >> "$OUT"
snap "after (5 s)" >> "$OUT"
sleep 25
snap "after (30 s)" >> "$OUT"

{
  echo "Kernel log extract, $(hostname), since $START"
  echo
  echo "\$ sudo journalctl -k --since \"$START\" --no-pager | grep -i -E 'oom|out of memory|killed process'"
  sudo journalctl -k --since "$START" --no-pager | grep -i -E 'oom|out of memory|killed process'
  echo
  echo "\$ sudo journalctl -k --since \"$START\" --no-pager  (full kernel messages for the run)"
  sudo journalctl -k --since "$START" --no-pager
  echo
  echo "\$ journalctl -u systemd-oomd --since \"$START\" --no-pager  (userspace OOM daemon, if it acted first)"
  journalctl -u systemd-oomd --since "$START" --no-pager 2>&1
} > "$LOG"

echo "Done: $OUT, $LOG"
