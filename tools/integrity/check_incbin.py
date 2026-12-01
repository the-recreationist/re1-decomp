#!/usr/bin/env python3
"""check_incbin.py - INTEGRITY item 2 (tracked-file part): no binary inclusion.

Searches every tracked text file for:
  - "incbin" in any case (.incbin directive, INCBIN-style macros);
  - objcopy reading binary input (-I binary, --input-target binary), also across
    backslash-continued lines;
  - linker script commands INPUT( BYTE( SHORT( LONG( QUAD( SQUAD( , which pull in files
    or place raw data.
A hit in a .md documentation file is a REVIEW line (docs name these words); a hit in any
other file is a FAIL unless allow-listed. Files with NUL bytes are skipped here: any binary
file is failed by check_sony_and_assets.py. Generated .s/.ld files in the build directory
are NOT covered yet (PLANNED, phase 2).
Usage: python3 -I -B check_incbin.py <repo> [--staged] [--extra FILE...] [--allowlist FILE]
Exit 0 = clean, 1 = findings, 2 = crash or setup error.
"""
import os
import re
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import integrity_common as ic  # noqa: E402

PATTERNS = [
    # The check's own name "check_incbin" is not a binary inclusion (approved by the owner 2026-11-30).
    (re.compile(r"(?<!check_)incbin", re.I), "incbin"),
    (re.compile(r"objcopy\b[^\n]*?(?:-I\s*binary\b|--input-target[=\s]+binary\b)"), "objcopy with binary input"),
    (re.compile(r"\b(?:INPUT|BYTE|SHORT|LONG|QUAD|SQUAD)\s*\("), "linker INPUT/data command"),
]


def main():
    _repo, files, rep = ic.setup("check_incbin", __doc__)
    scanned = 0
    for name, blob in files:
        if b"\0" in blob:
            continue
        scanned += 1
        text = blob.decode("latin-1")
        joined = text.replace("\\\n", "  ")  # same length, so offsets and line numbers hold
        for rx, label in PATTERNS:
            for m in rx.finditer(joined):
                line = ic.line_of(text, m.start())
                shown = text.splitlines()[line - 1].strip()[:100]
                if name.lower().endswith(".md"):
                    rep.review(name, line, f"{label} (documentation): {shown}")
                else:
                    rep.fail(name, line, f"{label}: {shown}")
    rep.finish(f"searched {scanned} text files of {len(files)}")


if __name__ == "__main__":
    ic.run(main)
