#!/usr/bin/env python3
"""phase2_density.py - read-only: map code vs data across a PS-X EXE by counting jr $ra
(0x03E00008) per block, and report the last jr $ra and the first/last addresses of each run
of code-like blocks. Heuristic for choosing where to look, not proof of section boundaries.
Usage: python3 -I phase2_density.py <program> [block_size_hex]
"""
import struct
import sys

data = open(sys.argv[1], "rb").read()
block = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x1000
load = struct.unpack_from("<I", data, 0x18)[0]
body = data[0x800:]
JR = (0x03E00008).to_bytes(4, "little")
pos = [i for i in range(0, len(body) - 3, 4) if body[i:i + 4] == JR]
print(f"load 0x{load:08X}, body 0x{len(body):X} bytes, jr ra count {len(pos)}")
print(f"first jr ra 0x{load + pos[0]:08X}, last jr ra 0x{load + pos[-1]:08X}")
runs, cur = [], None
for b in range(0, len(body), block):
    n = sum(1 for p in pos if b <= p < b + block)
    code = n > 0
    if code and cur is None:
        cur = [b, b]
    elif code:
        cur[1] = b
    elif cur is not None:
        runs.append(cur); cur = None
if cur:
    runs.append(cur)
for s, e in runs:
    print(f"code-like blocks 0x{load + s:08X} - 0x{load + e + block - 1:08X}")
# Per-block counts near the end of the last run, to see the transition.
last = pos[-1] // block * block
for b in range(max(0, last - 4 * block), min(len(body), last + 4 * block), block):
    n = sum(1 for p in pos if b <= p < b + block)
    print(f"  block 0x{load + b:08X}: {n} jr ra")
