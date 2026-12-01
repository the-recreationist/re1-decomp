#!/usr/bin/env python3
"""check_tool_manifest.py - INTEGRITY item 8: the tools have not changed.

The manifest (tools/integrity/tool_manifest.sha256) holds the SHA-256 of every file under
the tool roots: gcc, src, mkpsxiso, bin, venv (the whole virtual environment, which covers
every installed Python package), ghidra and ghidra-ext, all under the tools directory
recorded in the manifest's "# root:" line (a tools directory under the home directory is
recorded as ~/..., so the manifest names no user). A symbolic link is recorded as the SHA-256 of
the text "SYMLINK " plus its target. Directories named __pycache__ are not hashed, because
Python rewrites them when a tool runs. Files ending ".sla.lock" under ghidra are not hashed: Ghidra
creates them while it runs (owner-approved 2026-11-30). Any other added file is still a failure.
Default mode verifies: FAIL on every added, removed or changed file.
--generate writes the manifest (only with the owner's approval: it is a protected file).
Not covered: programs installed by Ubuntu packages (system python3, MIPS binutils, Java).
Usage: python3 -I -B check_tool_manifest.py <repo> [--generate] [--tools DIR] [--manifest FILE]
  --tools is used only with --generate (default ~/re1-tools).
Exit 0 = clean, 1 = findings, 2 = crash or setup error.
"""
import argparse
import hashlib
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import integrity_common as ic  # noqa: E402

ROOTS = ["gcc", "src", "mkpsxiso", "bin", "venv", "ghidra", "ghidra-ext"]
MANIFEST = "tools/integrity/tool_manifest.sha256"


def digest(path):
    if os.path.islink(path):
        return hashlib.sha256(b"SYMLINK " + os.readlink(path).encode("utf-8", "surrogateescape")).hexdigest()
    if not os.path.isfile(path):
        return hashlib.sha256(b"SPECIAL FILE").hexdigest()
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def scan(tools, need_all):
    found = {}
    for root in ROOTS:
        base = os.path.join(tools, root)
        if not os.path.isdir(base):
            if need_all:
                print(f"SETUP ERROR: tool directory missing: {base}", file=sys.stderr)
                sys.exit(2)
            continue  # verify mode: every manifest entry under it is reported as removed
        for dirpath, dirnames, filenames in os.walk(base):
            dirnames[:] = sorted(d for d in dirnames if d != "__pycache__")
            links = [d for d in dirnames if os.path.islink(os.path.join(dirpath, d))]
            for fn in filenames + links:
                if root == "ghidra" and fn.endswith(".sla.lock"):
                    continue  # Ghidra's temporary lock files while it runs (owner-approved 2026-11-30)
                full = os.path.join(dirpath, fn)
                found[os.path.relpath(full, tools)] = digest(full)
    return found


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("repo")
    ap.add_argument("--generate", action="store_true")
    ap.add_argument("--tools")
    ap.add_argument("--manifest")
    a = ap.parse_args()
    manifest = a.manifest or os.path.join(os.path.abspath(a.repo), MANIFEST)

    if a.generate:
        tools = os.path.abspath(a.tools or os.path.expanduser("~/re1-tools"))
        found = scan(tools, need_all=True)
        home = os.path.expanduser("~")
        shown = "~" + tools[len(home):] if tools.startswith(home + os.sep) else tools
        with open(manifest, "w", encoding="utf-8", errors="surrogateescape", newline="\n") as f:
            f.write("# Tool manifest (INTEGRITY item 8). Protected file. Written by check_tool_manifest.py --generate.\n")
            f.write(f"# root: {shown}\n")
            for rel in sorted(found):
                f.write(f"{found[rel]}  {rel}\n")
        print(f"check_tool_manifest: wrote {len(found)} entries for {tools} to {manifest}")
        sys.exit(0)

    if a.tools:
        print("SETUP ERROR: --tools is only for --generate; verify uses the manifest's root line", file=sys.stderr)
        sys.exit(2)
    tools, pinned = None, {}
    with open(manifest, encoding="utf-8", errors="surrogateescape") as f:
        for line in f:
            line = line.rstrip("\n")
            if line.startswith("# root: "):
                tools = os.path.expanduser(line[len("# root: "):])
            elif line and not line.startswith("#"):
                sha, rel = line.split("  ", 1)
                pinned[rel] = sha
    if not tools or not pinned:
        print(f"SETUP ERROR: {manifest} has no root line or no entries", file=sys.stderr)
        sys.exit(2)
    found = scan(tools, need_all=False)
    rep = ic.Report("check_tool_manifest", [])
    for rel in sorted(set(pinned) | set(found)):
        if rel not in found:
            rep.fail(os.path.join(tools, rel), 0, "removed (in the manifest, not on disk)")
        elif rel not in pinned:
            rep.fail(os.path.join(tools, rel), 0, "added (on disk, not in the manifest)")
        elif pinned[rel] != found[rel]:
            rep.fail(os.path.join(tools, rel), 0, "changed (SHA-256 differs from the manifest)")
    rep.finish(f"compared {len(found)} files under {tools} with {len(pinned)} manifest entries")


if __name__ == "__main__":
    ic.run(main)
