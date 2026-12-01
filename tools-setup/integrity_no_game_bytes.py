#!/usr/bin/env python3
"""integrity_no_game_bytes.py - fail if any git-tracked file contains the original game's bytes.

Checks every file tracked by git (or staged, with --staged) in the repo:
  1. Whole-file match: the file's SHA-1 equals the SHA-1 of any extracted disc file
     (game/extracted_sha1.txt), i.e. a game file committed under another name.
  2. Raw-byte runs: any WINDOW-byte run, at any offset, that also occurs in one of the 13
     original programs (checksums/original_programs.sha1). Index = all WINDOW-byte windows
     of the originals at 4-byte alignment; the scan tests every offset of each tracked file,
     so an embedded copy is found whatever its alignment in the tracked file.
  3. Disguised runs: numbers written as text (hex 0x.., or .word/.byte/.half lists, or C
     array initialisers) are decoded to little-endian bytes per detected element width and
     scanned the same way. This catches a program pasted in as a hex array or data list.
Windows with fewer than MIN_DISTINCT different byte values are ignored (approved by the owner
2026-11-30). Measured floor on SLUS_005.51: 11.6% of 4-aligned 32-byte windows have fewer than 8
distinct bytes (zero runs and 0/1 flag tables); every false alarm seen was a 2-value flag table
that ordinary number lists in text match by chance. Real code windows have 15 to 20 distinct
bytes, so copied code is still caught.
Exit code 0 = clean, 1 = game bytes found (each hit is listed), 2 = usage/setup error.
Usage: python3 -I integrity_no_game_bytes.py <repo> [--staged] [--window N] [--extra FILE...]
  --extra scans additional untracked files too (used by the self-test).
"""
import hashlib
import os
import re
import subprocess
import sys

WINDOW = 32
MIN_DISTINCT = 8


def load_originals(repo):
    sums = os.path.join(repo, "checksums", "original_programs.sha1")
    progs = []
    with open(sums) as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            digest, rel = line.split(None, 1)
            path = os.path.join(repo, rel)
            data = open(path, "rb").read()
            if hashlib.sha1(data).hexdigest() != digest:
                print(f"SETUP ERROR: {rel} does not match its recorded SHA-1", file=sys.stderr)
                sys.exit(2)
            progs.append((rel, data))
    return progs


def build_index(progs, window):
    index = {}
    for rel, data in progs:
        for off in range(0, len(data) - window + 1, 4):
            w = data[off:off + window]
            if len(set(w)) < MIN_DISTINCT:
                continue  # low-variety window (zero runs, flag tables): not evidence
            index.setdefault(w, (rel, off))
    return index


def scan_bytes(blob, index, window):
    hits = []
    i, n = 0, len(blob)
    while i <= n - window:
        w = blob[i:i + window]
        if w in index:
            hits.append((i, index[w]))
            i += window  # report each run once, roughly
        else:
            i += 1
    return hits


NUM = re.compile(r"(?<![\w.])(0[xX][0-9a-fA-F]+|\d+)(?![\w.])")
DIRECTIVE = re.compile(r"^\s*\.(word|4byte|long|int|half|short|2byte|hword|byte|ascii)\b", re.I)


def decode_numbers(text):
    """Yield (label, bytes) decodings of number sequences found in text."""
    words, halves, bytes_ = [], [], []
    for line in text.splitlines():
        m = DIRECTIVE.match(line)
        # Hex as hex; everything else as decimal (leading zeros allowed, e.g. "00747").
        nums = [int(x, 16) if x[:2] in ("0x", "0X") else int(x, 10) for x in NUM.findall(line)]
        if m:
            kind = m.group(1).lower()
            if kind in ("word", "4byte", "long", "int"):
                words.extend(v & 0xFFFFFFFF for v in nums)
            elif kind in ("half", "short", "2byte", "hword"):
                halves.extend(v & 0xFFFF for v in nums)
            elif kind == "byte":
                bytes_.extend(v & 0xFF for v in nums)
        else:
            # Generic number lists (C initialisers, JSON, etc.): try every width.
            words.extend(v & 0xFFFFFFFF for v in nums)
            halves.extend(v & 0xFFFF for v in nums if v <= 0xFFFF)
            bytes_.extend(v for v in nums if v <= 0xFF)
    out = []
    if words:
        out.append(("as 32-bit words", b"".join(v.to_bytes(4, "little") for v in words)))
    if halves:
        out.append(("as 16-bit halves", b"".join(v.to_bytes(2, "little") for v in halves)))
    if bytes_:
        out.append(("as bytes", bytes(bytes_)))
    return out


def tracked_files(repo, staged):
    cmd = ["git", "-C", repo, "diff", "--cached", "--name-only", "--diff-filter=ACMR"] if staged \
        else ["git", "-C", repo, "ls-files"]
    names = subprocess.run(cmd, check=True, capture_output=True, text=True).stdout.splitlines()
    return [n for n in names if os.path.isfile(os.path.join(repo, n))]


def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__, file=sys.stderr)
        sys.exit(2)
    repo = os.path.abspath(args[0])
    staged = "--staged" in args
    window = WINDOW
    if "--window" in args:
        window = int(args[args.index("--window") + 1])
    extra = args[args.index("--extra") + 1:] if "--extra" in args else []

    game_hashes = {}
    gs = os.path.join(repo, "game", "extracted_sha1.txt")
    if os.path.isfile(gs):
        for line in open(gs):
            if line.strip():
                d, rel = line.split(None, 1)
                game_hashes[d] = rel.strip()
    progs = load_originals(repo)
    index = build_index(progs, window)

    files = [(n, os.path.join(repo, n)) for n in tracked_files(repo, staged)]
    files += [(e, e) for e in extra]
    problems = 0
    for name, path in files:
        blob = open(path, "rb").read()
        d = hashlib.sha1(blob).hexdigest()
        if d in game_hashes:
            print(f"GAME FILE: {name} is identical to disc file {game_hashes[d]}")
            problems += 1
            continue
        for off, (rel, poff) in scan_bytes(blob, index, window):
            print(f"GAME BYTES: {name} at byte {off} matches {rel} offset 0x{poff:X} ({window}+ bytes, raw)")
            problems += 1
        try:
            text = blob.decode("utf-8")
        except UnicodeDecodeError:
            continue
        for label, decoded in decode_numbers(text):
            for off, (rel, poff) in scan_bytes(decoded, index, window):
                print(f"GAME BYTES: {name} contains numbers that decode ({label}) to {rel} offset 0x{poff:X}")
                problems += 1
    print(f"scanned {len(files)} files against {len(progs)} original programs "
          f"({len(index)} distinct {window}-byte windows) and {len(game_hashes)} disc file hashes: "
          f"{'CLEAN' if problems == 0 else str(problems) + ' PROBLEM(S)'}")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    try:
        main()
    except SystemExit:
        raise
    except Exception as exc:  # a crash must never look like a result: exit 2, not 0 or 1
        import traceback
        traceback.print_exc()
        print(f"CHECK CRASHED: {exc!r}", file=sys.stderr)
        sys.exit(2)
