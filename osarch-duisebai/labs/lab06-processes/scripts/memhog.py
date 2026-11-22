#!/usr/bin/env python3
"""Allocate memory in chunks until the kernel stops us (Lab 6, step 35).

Every page of every chunk is written to, so the memory is really used
(an untouched allocation costs nothing and would never cause swapping).

Usage: python3 memhog.py [chunk_mb] [delay_s] [limit_mb]
  chunk_mb  size of one step, default 64
  delay_s   pause between steps, default 0.3 (so you can watch it happen)
  limit_mb  stop at this total; default 0 = no limit, run until killed
"""
import os
import sys
import time

chunk_mb = int(sys.argv[1]) if len(sys.argv) > 1 else 64
delay = float(sys.argv[2]) if len(sys.argv) > 2 else 0.3
limit_mb = int(sys.argv[3]) if len(sys.argv) > 3 else 0

PAGE = os.sysconf("SC_PAGE_SIZE")
size = chunk_mb * 1024 * 1024
hold = []
total = 0

print(f"memhog pid={os.getpid()} chunk={chunk_mb}MB page={PAGE}B", flush=True)
while limit_mb == 0 or total < limit_mb:
    t0 = time.monotonic()
    block = bytearray(size)
    block[::PAGE] = b"\x01" * len(range(0, size, PAGE))  # touch every page
    hold.append(block)
    total += chunk_mb
    took = time.monotonic() - t0
    # 'took' grows sharply once the kernel has to swap to find free pages
    print(f"{time.strftime('%H:%M:%S')} allocated={total}MB step_took={took:.2f}s", flush=True)
    time.sleep(delay)

print(f"limit reached ({total}MB), holding for 30 s", flush=True)
time.sleep(30)
