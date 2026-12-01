#!/usr/bin/env python3
"""check_commit.py - INTEGRITY items 18 and 9 (hook part): commit size and protected paths.

Looks at what is staged, with the commit message file from the commit-msg hook, and FAILs if:
  1. more than MAX_SRC_LINES lines changed (added plus removed) under SRC_PATHS, or more
     than MAX_C_FILES .c files are touched, unless the message has a line
     "Mechanical: <the command that generated the change>";
  2. a protected path (the list in check_protected.py) is touched, unless the message has
     a line that is exactly "Approved-by: owner";
  3. the commit touches both source files (SRC_PATHS) and protected files - never allowed.
Honest limit: the marker lines are plain text. They record a claim of approval that the owner
reviews in the history; they cannot prove who typed them.
Usage: python3 -I -B check_commit.py <repo> --msg FILE
Exit 0 = clean, 1 = findings, 2 = crash or setup error.
"""
import argparse
import os
import re
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import integrity_common as ic  # noqa: E402
import check_protected  # noqa: E402

# Configuration. Source folders the size limit applies to (none exists yet; add as created).
SRC_PATHS = ("src/",)
MAX_SRC_LINES = 400
MAX_C_FILES = 10

APPROVED = re.compile(r"^Approved-by: owner\s*$", re.M)
MECHANICAL = re.compile(r"^Mechanical: \S.*$", re.M)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("repo")
    ap.add_argument("--msg", required=True)
    a = ap.parse_args()
    repo = os.path.abspath(a.repo)
    with open(a.msg, encoding="utf-8", errors="replace") as f:
        msg = f.read()
    approved, mechanical = bool(APPROVED.search(msg)), bool(MECHANICAL.search(msg))

    names, src_lines = [], 0
    for raw in ic.git(repo, "diff", "--cached", "--no-renames", "--numstat", "-z").split(b"\0"):
        if not raw:
            continue
        added, removed, name = raw.decode("utf-8", "surrogateescape").split("\t", 2)
        names.append(name)
        if name.startswith(SRC_PATHS):
            # A binary file shows "-" for both counts; it has no line count (check 5 fails it).
            src_lines += sum(int(x) for x in (added, removed) if x != "-")
    c_files = [n for n in names if n.lower().endswith(".c")]
    src = [n for n in names if n.startswith(SRC_PATHS)]
    prot = [n for n in names if check_protected.is_protected(n)]

    rep = ic.Report("check_commit", [])
    if src_lines > MAX_SRC_LINES and not mechanical:
        rep.fail("(commit)", 0, f"{src_lines} changed lines under {', '.join(SRC_PATHS)}, limit "
                 f"{MAX_SRC_LINES}; needs a 'Mechanical: <command>' line if generated")
    if len(c_files) > MAX_C_FILES and not mechanical:
        rep.fail("(commit)", 0, f"{len(c_files)} .c files touched, limit {MAX_C_FILES}; needs a "
                 f"'Mechanical: <command>' line if generated")
    if prot and not approved:
        for n in prot:
            rep.fail(n, 0, "protected path touched without a line 'Approved-by: owner' in the message")
    if prot and src:
        rep.fail("(commit)", 0, f"touches both source ({src[0]}...) and protected files ({prot[0]}...); "
                 f"split it into two commits")
    rep.finish(f"{len(names)} staged file(s), {src_lines} source line(s), {len(c_files)} .c file(s), "
               f"{len(prot)} protected")


if __name__ == "__main__":
    ic.run(main)
