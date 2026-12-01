#!/usr/bin/env python3
"""phase1_inspect.py - read-only inspection of the extracted disc (phase 1 steps 3-5).

Prints, for every file that starts with the PS-X EXE magic: its load address, entry point,
text size, and SHA-1. Also summarises the stage folders (file counts, extensions, and whether
same-named files are identical across folders) so the game-mode question can be answered.
Header layout used (PS-X EXE, documented in the psx-spx reference, "CDROM File Formats",
"PS-X EXE"): 0x00 magic "PS-X EXE", 0x10 initial pc, 0x14 initial gp, 0x18 t_addr (load
address), 0x1C t_size, 0x30 initial sp base, 0x4C region marker string.
Usage: python3 -I phase1_inspect.py <extracted_dir>
"""
import hashlib
import os
import struct
import sys
from collections import Counter, defaultdict


def sha1(path):
    h = hashlib.sha1()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def main():
    root = sys.argv[1]
    files = []
    for d, _, names in os.walk(root):
        for n in names:
            files.append(os.path.join(d, n))
    files.sort()

    print("== PS-X EXE files (magic at offset 0)")
    exe_count = 0
    for p in files:
        with open(p, "rb") as f:
            head = f.read(0x800)
        if not head.startswith(b"PS-X EXE"):
            if p.upper().endswith(".EXE") or os.path.basename(p).startswith("SLUS"):
                print(f"  NOTE {os.path.relpath(p, root)}: named like a program but has NO PS-X EXE magic")
            continue
        exe_count += 1
        pc, gp, t_addr, t_size = struct.unpack_from("<4I", head, 0x10)
        sp_base = struct.unpack_from("<I", head, 0x30)[0]
        marker = head[0x4C:0x80].split(b"\x00")[0].decode("ascii", "replace")
        size = os.path.getsize(p)
        print(f"  {os.path.relpath(p, root)}: file {size} bytes, load 0x{t_addr:08X}, "
              f"text size 0x{t_size:X}, entry 0x{pc:08X}, gp 0x{gp:08X}, sp 0x{sp_base:08X}, "
              f"size check {'OK' if size == t_size + 0x800 else 'MISMATCH'}, marker '{marker}', sha1 {sha1(p)}")
    print(f"  total PS-X EXE files: {exe_count}")

    print("== stage folders")
    stages = defaultdict(list)
    for p in files:
        rel = os.path.relpath(p, root).split(os.sep)
        if len(rel) == 3 and rel[0] == "PSX" and rel[1].startswith("STAGE"):
            stages[rel[1]].append(rel[2])
    for s in sorted(stages):
        exts = Counter(n.rsplit(".", 1)[-1].upper() for n in stages[s])
        sample = ", ".join(sorted(stages[s])[:4])
        print(f"  {s}: {len(stages[s])} files, {dict(sorted(exts.items()))}; e.g. {sample}")

    print("== identical file contents across different stage folders (first 15 groups)")
    by_hash = defaultdict(list)
    for s in stages:
        for n in stages[s]:
            by_hash[sha1(os.path.join(root, "PSX", s, n))].append(f"{s}/{n}")
    groups = [v for v in by_hash.values() if len({x.split('/')[0] for x in v}) > 1]
    print(f"  groups of identical files spanning more than one stage folder: {len(groups)}")
    for g in groups[:15]:
        print("   ", ", ".join(g))


if __name__ == "__main__":
    main()
