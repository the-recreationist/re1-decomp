#!/usr/bin/env python3
"""phase1_strings.py - read-only: list printable ASCII strings (5+ chars) in a file that match a pattern.
Usage: python3 -I phase1_strings.py <file> <regex>
"""
import re
import sys

data = open(sys.argv[1], "rb").read()
pat = re.compile(sys.argv[2], re.IGNORECASE)
found = {}
for m in re.finditer(rb"[\x20-\x7e]{5,}", data):
    s = m.group().decode("ascii")
    if pat.search(s) and s not in found:
        found[s] = m.start()
print(f"{len(found)} matching strings")
for s, off in sorted(found.items(), key=lambda kv: kv[1]):
    print(f"0x{off:06X}  {s}")
