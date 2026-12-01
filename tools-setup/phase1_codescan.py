#!/usr/bin/env python3
"""phase1_codescan.py - read-only heuristic: does a file contain MIPS code?

Counts aligned occurrences of the little-endian word 0x03E00008 ("jr $ra", the MIPS function
return) per KB. Real R3000 code has many; data rarely does. This is a HEURISTIC to flag files
for a closer look, not proof. It is first calibrated on known cases: the 13 PS-X EXE files
(known code) and TIM/PIX images (known data).
Usage: python3 -I phase1_codescan.py <extracted_dir>
"""
import os
import sys
from collections import defaultdict

JR_RA = (0x03E00008).to_bytes(4, "little")


def density(path):
    data = open(path, "rb").read()
    n = sum(1 for i in range(0, len(data) - 3, 4) if data[i:i + 4] == JR_RA)
    return n, len(data), (n * 1024 / len(data)) if data else 0.0


root = sys.argv[1]
by_ext = defaultdict(list)
for d, _, names in os.walk(root):
    for nm in names:
        p = os.path.join(d, nm)
        ext = nm.rsplit(".", 1)[-1].upper() if "." in nm else "(none)"
        if nm.startswith("SLUS"):
            ext = "MAIN"
        n, size, dens = density(p)
        by_ext[ext].append((dens, n, size, os.path.relpath(p, root)))

print("Per type: files, highest jr-ra per KB, total jr-ra count")
for ext in sorted(by_ext):
    rows = by_ext[ext]
    print(f"  {ext:7s} {len(rows):4d} files, max {max(r[0] for r in rows):6.2f}/KB, total {sum(r[1] for r in rows)}")
print("Non-program files with any jr-ra hits (top 20 by density):")
others = [r for e, rs in by_ext.items() if e not in ("EXE", "MAIN") for r in rs if r[1] > 0]
for dens, n, size, rel in sorted(others, reverse=True)[:20]:
    print(f"  {dens:6.2f}/KB  {n:5d} hits  {size:9d} bytes  {rel}")
