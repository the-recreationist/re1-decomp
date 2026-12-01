#!/usr/bin/env python3
"""check_weakening.py - INTEGRITY item 12 (diff scan): no check is quietly weakened.

Reads the staged diff (git diff --cached), or a commit range with --range A..B, and looks
at lines ADDED to script and build files (see is_script) for:
  - "|| true" or "|| :"            (an error is swallowed)
  - a make recipe line starting with "-"  (make ignores the error; Makefile and .mk only)
  - "exit 0", "sys.exit(0)", "exit(0)"    (a forced success)
  - "continue-on-error"
  - skip markers: SKIP_CHECK, SKIP_ASM, --no-verify
  - any new entry line in tools/integrity/allowlist.txt (a widened allow-list)
Every hit is a FAIL unless the commit message file given with --msg has a line that is
exactly "Approved-by: owner"; then hits are printed as APPROVED and the check passes.
Usage: python3 -I -B check_weakening.py <repo> [--range A..B] [--msg FILE]
Exit 0 = clean or approved, 1 = findings, 2 = crash or setup error.
"""
import argparse
import os
import re
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import integrity_common as ic  # noqa: E402

SCRIPT_EXT = {".sh", ".bash", ".py", ".mk", ".mak", ".ld", ".lds", ".yml", ".yaml", ".toml",
              ".cfg", ".ini", ".json", ".ps1", ".cmake", ".ninja"}
SCRIPT_DIRS = ("tools/", "tools-setup/", ".github/")
PATTERNS = [
    (re.compile(r"\|\|\s*(?:true\b|:(?:\s|;|$))"), "'|| true' swallows an error"),
    (re.compile(r"(?<![\w.])exit\s+0\b|(?<!\w)exit\s*\(\s*0\s*\)"), "forced success exit"),
    (re.compile(r"continue-on-error"), "continue-on-error"),
    (re.compile(r"SKIP_CHECK|SKIP_ASM|--no-verify"), "skip marker"),
]
APPROVED = re.compile(r"^Approved-by: owner\s*$", re.M)
HUNK = re.compile(r"^@@ -\d+(?:,\d+)? \+(\d+)")


def is_make(path):
    base = os.path.basename(path)
    return base.lower().startswith(("makefile", "gnumakefile")) or base.endswith((".mk", ".mak"))


def is_script(path):
    base = os.path.basename(path)
    ext = os.path.splitext(base)[1].lower()
    return (ext in SCRIPT_EXT or ext == "" or is_make(path) or base == "CMakeLists.txt"
            or path.startswith(SCRIPT_DIRS))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("repo")
    ap.add_argument("--range", dest="rng")
    ap.add_argument("--msg")
    a = ap.parse_args()
    repo = os.path.abspath(a.repo)
    approved = False
    if a.msg:
        with open(a.msg, encoding="utf-8", errors="replace") as f:
            approved = bool(APPROVED.search(f.read()))
    what = [a.rng] if a.rng else ["--cached"]
    diff = ic.git(repo, "diff", "--no-color", "--no-ext-diff", "--no-renames", "-U0", *what).decode("latin-1")

    findings = []
    path, lineno, in_hunk, files = None, 0, False, 0
    for line in diff.split("\n"):
        if line.startswith("diff --git "):
            path, in_hunk = None, False
        elif not in_hunk and line.startswith("+++ "):
            path = None if line[4:] == "/dev/null" else line[4:].split("/", 1)[1].rstrip("\t")
            files += 1
        elif line.startswith("@@"):
            lineno, in_hunk = int(HUNK.match(line).group(1)), True
        elif in_hunk and line.startswith("+") and path:
            added = line[1:]
            if path == ic.ALLOWLIST:
                if added.strip() and not added.startswith("#"):
                    findings.append((path, lineno, "allow-list entry added"))
            elif is_script(path):
                for rx, label in PATTERNS:
                    if rx.search(added):
                        findings.append((path, lineno, f"{label}: {added.strip()[:100]}"))
                if is_make(path) and re.match(r"\t@?-", added):
                    findings.append((path, lineno, f"make recipe line starts with '-': {added.strip()[:100]}"))
            lineno += 1

    for p, n, msg in findings:
        print(f"{'APPROVED' if approved else 'FAIL '} check_weakening: {p}:{n}: {msg}")
    source = f"range {a.rng}" if a.rng else "staged diff"
    if findings and approved:
        print(f"check_weakening: {source}, {files} file(s): {len(findings)} finding(s), all covered by "
              f"'Approved-by: owner' in the commit message: PASS")
        sys.exit(0)
    print(f"check_weakening: {source}, {files} file(s): {len(findings)} FAIL: "
          f"{'CLEAN' if not findings else 'PROBLEMS (needs a line Approved-by: owner in the commit message)'}")
    sys.exit(1 if findings else 0)


if __name__ == "__main__":
    ic.run(main)
