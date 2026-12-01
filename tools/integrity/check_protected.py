#!/usr/bin/env python3
"""check_protected.py - INTEGRITY item 9: protected files are unchanged, originals intact.

Part 1. Every file on disk matching PROTECTED below is compared with its SHA-256 in
tools/integrity/protected_manifest.sha256. FAIL on every changed, removed or added file.
The manifest cannot hold its own hash; it is still a protected path for the commit hook,
and a copy belongs on the NAS backup.
Part 2. The original programs listed in checksums/original_programs.sha1 must number
exactly EXPECTED_ORIGINALS, all be present, and all match their pinned SHA-1.
This check always reads the working tree (there is no --staged form).
--generate writes the manifest (only with the owner's approval: it is a protected file).
Usage: python3 -I -B check_protected.py <repo> [--generate] [--manifest FILE]
Exit 0 = clean, 1 = findings, 2 = crash or setup error.
"""
import argparse
import fnmatch
import hashlib
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import integrity_common as ic  # noqa: E402

# A pattern ending in /* covers everything under that folder, at any depth.
PROTECTED = [
    "checksums/*",
    "tools-setup/integrity_no_game_bytes.py",
    "tools-setup/test_integrity_no_game_bytes.sh",
    "tools/integrity/*",  # all checks, allowlist.txt, tool_manifest.sha256, hooks, self-test
    "CLAUDE.md",
    "docs/INTEGRITY.md",
    "docs/TESTING.md",
    "LICENSE",
]
MANIFEST = "tools/integrity/protected_manifest.sha256"
ORIGINALS = "checksums/original_programs.sha1"
EXPECTED_ORIGINALS = 13


def is_protected(rel):
    return any(fnmatch.fnmatchcase(rel, p) for p in PROTECTED)


def file_hash(path, algo):
    h = hashlib.new(algo)
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def scan(repo):
    found = {}
    for pat in PROTECTED:
        if pat.endswith("/*"):
            for dirpath, _dirs, filenames in os.walk(os.path.join(repo, pat[:-2])):
                for fn in filenames:
                    rel = os.path.relpath(os.path.join(dirpath, fn), repo)
                    if rel != MANIFEST:
                        found[rel] = file_hash(os.path.join(repo, rel), "sha256")
        elif os.path.isfile(os.path.join(repo, pat)):
            found[pat] = file_hash(os.path.join(repo, pat), "sha256")
    return found


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("repo")
    ap.add_argument("--generate", action="store_true")
    ap.add_argument("--manifest")
    a = ap.parse_args()
    repo = os.path.abspath(a.repo)
    manifest = a.manifest or os.path.join(repo, MANIFEST)
    found = scan(repo)

    if a.generate:
        missing = [p for p in PROTECTED if not p.endswith("/*") and p not in found]
        if missing:
            print(f"SETUP ERROR: protected file(s) missing: {', '.join(missing)}", file=sys.stderr)
            sys.exit(2)
        with open(manifest, "w", encoding="utf-8", newline="\n") as f:
            f.write("# Protected-file manifest (INTEGRITY item 9). Protected file. Written by check_protected.py --generate.\n")
            for rel in sorted(found):
                f.write(f"{found[rel]}  {rel}\n")
        print(f"check_protected: wrote {len(found)} entries to {manifest}")
        sys.exit(0)

    pinned = {}
    with open(manifest, encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\n")
            if line and not line.startswith("#"):
                sha, rel = line.split("  ", 1)
                pinned[rel] = sha
    if not pinned:
        print(f"SETUP ERROR: {manifest} has no entries", file=sys.stderr)
        sys.exit(2)
    rep = ic.Report("check_protected", [])
    for rel in sorted(set(pinned) | set(found)):
        if rel not in found:
            rep.fail(rel, 0, "protected file removed (in the manifest, not on disk)")
        elif rel not in pinned:
            rep.fail(rel, 0, "protected file added (on disk, not in the manifest)")
        elif pinned[rel] != found[rel]:
            rep.fail(rel, 0, "protected file changed (SHA-256 differs from the manifest)")

    count = 0
    with open(os.path.join(repo, ORIGINALS), encoding="utf-8") as f:
        for num, line in enumerate(f, 1):
            if not line.strip():
                continue
            count += 1
            sha, rel = line.split(None, 1)
            rel = rel.strip()
            path = os.path.join(repo, rel)
            if not os.path.isfile(path):
                rep.fail(ORIGINALS, num, f"original program missing on disk: {rel}")
            elif file_hash(path, "sha1") != sha:
                rep.fail(ORIGINALS, num, f"original program does not match its pinned SHA-1: {rel}")
    if count != EXPECTED_ORIGINALS:
        rep.fail(ORIGINALS, 0, f"lists {count} original programs, expected {EXPECTED_ORIGINALS}")
    rep.finish(f"compared {len(found)} protected files with {len(pinned)} manifest entries, "
               f"checked {count} original programs")


if __name__ == "__main__":
    ic.run(main)
