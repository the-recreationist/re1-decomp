#!/usr/bin/env python3
"""integrity_common.py - helpers shared by the checks in tools/integrity/.

Conventions (docs/INTEGRITY.md): exit 0 = clean, 1 = findings, 2 = crash or setup error.
Each finding is one line: "FAIL  check: file:line: message". REVIEW lines never fail a check.
ALLOWED lines are FAIL findings covered by an allow-list entry.

Allow-list (tools/integrity/allowlist.txt), one entry per line, four TAB-separated fields:
  check_name <TAB> path_or_pattern <TAB> reason <TAB> approved YYYY-MM-DD by owner
The pattern is a shell-style pattern matched against the repo-relative path ("*" also
matches "/"). A malformed line is a setup error (exit 2), so it can never allow anything.
"""
import argparse
import fnmatch
import os
import re
import subprocess
import sys
import traceback

APPROVAL = re.compile(r"^approved \d{4}-\d{2}-\d{2} by owner$")
ALLOWLIST = "tools/integrity/allowlist.txt"


def git(repo, *args, data=None):
    """Run git in repo and return its stdout as bytes. A git error raises (exit 2)."""
    return subprocess.run(["git", "-C", repo, *args], check=True, capture_output=True,
                          input=data).stdout


def tracked(repo, staged):
    """Return [(name, bytes)] for every tracked file.

    staged=False: content of the working-tree file (tracked files deleted on disk are skipped).
    staged=True: content of every file in the index, i.e. exactly what a commit would hold.
    """
    out = []
    if not staged:
        for raw in git(repo, "ls-files", "-z").split(b"\0"):
            name = raw.decode("utf-8", "surrogateescape")
            path = os.path.join(repo, name)
            if name and os.path.isfile(path):
                with open(path, "rb") as f:
                    out.append((name, f.read()))
        return out
    entries = []
    for raw in git(repo, "ls-files", "-s", "-z").split(b"\0"):
        if not raw:
            continue
        meta, name = raw.split(b"\t", 1)
        mode, sha, _stage = meta.split()
        if mode != b"160000":  # not a submodule link
            entries.append((name.decode("utf-8", "surrogateescape"), sha))
    data = git(repo, "cat-file", "--batch", data=b"".join(sha + b"\n" for _, sha in entries))
    pos = 0
    for name, sha in entries:
        nl = data.index(b"\n", pos)
        header = data[pos:nl].split()
        if len(header) != 3 or header[0] != sha:
            raise RuntimeError(f"unexpected git cat-file output for {name}: {data[pos:nl]!r}")
        size = int(header[2])
        out.append((name, data[nl + 1:nl + 1 + size]))
        pos = nl + 1 + size + 1
    return out


def load_allowlist(path, check):
    """Return the patterns allow-listed for one check. Malformed file: exit 2."""
    patterns = []
    with open(path, encoding="utf-8") as f:
        for num, line in enumerate(f, 1):
            line = line.rstrip("\n")
            if not line.strip() or line.startswith("#"):
                continue
            fields = line.split("\t")
            if len(fields) != 4 or not all(x.strip() for x in fields) or not APPROVAL.match(fields[3]):
                print(f"SETUP ERROR: {path}:{num}: malformed allow-list entry", file=sys.stderr)
                sys.exit(2)
            if fields[0] == check:
                patterns.append(fields[1])
    return patterns


class Report:
    def __init__(self, check, allow):
        self.check, self.allow = check, allow
        self.fails = self.reviews = self.allowed = 0

    def fail(self, name, line, msg):
        where = f"{name}:{line}" if line else name
        if any(fnmatch.fnmatchcase(name, p) for p in self.allow):
            self.allowed += 1
            print(f"ALLOWED {self.check}: {where}: {msg}")
        else:
            self.fails += 1
            print(f"FAIL  {self.check}: {where}: {msg}")

    def review(self, name, line, msg):
        self.reviews += 1
        print(f"REVIEW {self.check}: {name}:{line}: {msg}" if line else f"REVIEW {self.check}: {name}: {msg}")

    def finish(self, what):
        print(f"{self.check}: {what}: {self.fails} FAIL, {self.reviews} REVIEW, {self.allowed} ALLOWED: "
              f"{'CLEAN' if self.fails == 0 else 'PROBLEMS'}")
        sys.exit(1 if self.fails else 0)


def setup(check, doc):
    """Parse the common command line. Returns (repo, [(name, bytes)], Report)."""
    ap = argparse.ArgumentParser(description=doc, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("repo")
    ap.add_argument("--staged", action="store_true", help="scan the index instead of the working tree")
    ap.add_argument("--extra", nargs="*", default=[], help="also scan these files (self-test)")
    ap.add_argument("--allowlist", help="allow-list file (default: tools/integrity/allowlist.txt in repo)")
    a = ap.parse_args()
    repo = os.path.abspath(a.repo)
    allow = load_allowlist(a.allowlist or os.path.join(repo, ALLOWLIST), check)
    files = tracked(repo, a.staged)
    for e in a.extra:
        with open(e, "rb") as f:
            files.append((e, f.read()))
    return repo, files, Report(check, allow)


def line_of(text, pos):
    return text.count("\n", 0, pos) + 1


def run(main):
    """Run a check's main(). A crash must never look like a result: exit 2, not 0 or 1."""
    try:
        main()
    except SystemExit:
        raise
    except BaseException as exc:
        traceback.print_exc()
        print(f"CHECK CRASHED: {exc!r}", file=sys.stderr)
        sys.exit(2)
    print("CHECK ENDED WITHOUT A RESULT", file=sys.stderr)
    sys.exit(2)
