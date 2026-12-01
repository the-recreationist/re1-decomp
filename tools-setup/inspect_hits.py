#!/usr/bin/env python3
"""inspect_hits.py - read-only: show the 32-byte windows of an original program at given offsets,
as 32-bit words and as distinct-byte counts, to judge whether a game-bytes hit is meaningful.
Usage: python3 -I inspect_hits.py <program> <hex-offset> [<hex-offset> ...]
"""
import sys

data = open(sys.argv[1], "rb").read()
for h in sys.argv[2:]:
    off = int(h, 16)
    w = data[off:off + 32]
    words = [int.from_bytes(w[i:i + 4], "little") for i in range(0, 32, 4)]
    print(f"0x{off:X}: words {[hex(x) for x in words]}  distinct bytes {len(set(w))}")

# Floor: distribution of distinct-byte counts over all 4-aligned 32-byte windows of this program.
counts = {}
for o in range(0, len(data) - 31, 4):
    c = len(set(data[o:o + 32]))
    counts[c] = counts.get(c, 0) + 1
total = sum(counts.values())
low = sum(v for k, v in counts.items() if k < 8)
print(f"windows: {total}; with fewer than 8 distinct bytes: {low} ({100*low/total:.1f}%)")
print("distinct-byte histogram (count: windows):", dict(sorted(counts.items())))
