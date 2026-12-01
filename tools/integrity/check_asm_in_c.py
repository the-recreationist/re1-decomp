#!/usr/bin/env python3
"""check_asm_in_c.py - INTEGRITY item 3 (text part): no assembly inside C.

In every tracked .c and .h file, finds the whole tokens asm, __asm and __asm__ outside
comments and string/character literals, and classifies each hit:
  register pin            - the declaration contains the word register
  label alias             - the token follows a declarator (a second name for a symbol)
  empty-or-marker string  - the string is empty or holds only assembler comments
  instruction text        - the string (or a { } block) holds assembler text
  unclassified            - none of the above could be decided
Every hit is a FAIL whatever its class, unless the file is allow-listed.
REVIEW lines (never a failure): the keyword volatile, and the words FAKEMATCH / fake match
anywhere in the file, comments included.
Limit: this reads source text, so asm hidden behind a macro defined elsewhere shows only at
the macro definition. The preprocessed-output part is PLANNED, phase 5.
Usage: python3 -I -B check_asm_in_c.py <repo> [--staged] [--extra FILE...] [--allowlist FILE]
Exit 0 = clean, 1 = findings, 2 = crash or setup error.
"""
import os
import re
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import integrity_common as ic  # noqa: E402

TOKEN = re.compile(r"(?<![\w$])(asm|__asm|__asm__)(?![\w$])")
QUALIFIERS = re.compile(r"\s*(?:(?:volatile|__volatile__|inline|__inline__|goto)\b\s*)*")
VOLATILE = re.compile(r"(?<![\w$])volatile(?![\w$])")
FAKE = re.compile(r"fake[\s_-]?match", re.I)
CONTROL = re.compile(r"(?:if|while|for|do|else|switch)\b")


def mask(text):
    """Blank out comments and literal contents (same length, newlines kept).

    Returns (masked text, [(start, end)] of the contents of each double-quoted string).
    """
    out = list(text)
    strings = []
    i, n = 0, len(text)

    def blank(a, b):
        for k in range(a, b):
            if out[k] != "\n":
                out[k] = " "

    while i < n:
        c = text[i]
        if text.startswith("/*", i):
            j = text.find("*/", i + 2)
            j = n if j < 0 else j + 2
            blank(i, j)
            i = j
        elif text.startswith("//", i):
            j = text.find("\n", i)
            j = n if j < 0 else j
            blank(i, j)
            i = j
        elif c in "\"'":
            j = i + 1
            while j < n and text[j] != c and text[j] != "\n":
                j += 2 if text[j] == "\\" else 1
            j = min(j, n)
            blank(i + 1, j)
            if c == '"':
                strings.append((i + 1, j))
            i = j + 1
        else:
            i += 1
    return "".join(out), strings


def classify(text, masked, strings, m):
    start = max(masked.rfind(ch, 0, m.start()) for ch in ";{}") + 1
    # Preprocessor lines (#include, #define NAME ..., and their backslash-continued lines)
    # are not part of a declaration, so they are dropped from the text before the token.
    kept, in_directive = [], False
    for ln in masked[start:m.start()].split("\n"):
        if not in_directive and ln.lstrip().startswith("#"):
            in_directive = True
        if not in_directive:
            kept.append(ln)
        in_directive = in_directive and ln.rstrip().endswith("\\")
    before = "\n".join(kept).strip()
    pos = QUALIFIERS.match(masked, m.end()).end()
    nxt = masked[pos:pos + 1]
    if re.search(r"(?<![\w$])register(?![\w$])", before):
        return "register pin"
    if before and not CONTROL.match(before):
        return "label alias"
    if nxt == "{":
        return "instruction text"
    if nxt != "(":
        return "unclassified"
    depth, end = 0, pos
    while end < len(masked):
        depth += {"(": 1, ")": -1}.get(masked[end], 0)
        if depth == 0:
            break
        end += 1
    body = "".join(text[a:b] for a, b in strings if pos < a and b <= end)
    parts = [p.strip() for p in re.split(r"\\n|\\t|;|\n", body)]
    if all(p == "" or p.startswith(("#", "//", "/*")) for p in parts):
        return "empty-or-marker string"
    return "instruction text"


def main():
    _repo, files, rep = ic.setup("check_asm_in_c", __doc__)
    counts = {}
    scanned = 0
    for name, blob in files:
        if not name.lower().endswith((".c", ".h")):
            continue
        scanned += 1
        text = blob.decode("latin-1")
        masked, strings = mask(text)
        for m in TOKEN.finditer(masked):
            kind = classify(text, masked, strings, m)
            counts[kind] = counts.get(kind, 0) + 1
            rep.fail(name, ic.line_of(text, m.start()), f"{m.group(1)} token, class: {kind}")
        for m in VOLATILE.finditer(masked):
            rep.review(name, ic.line_of(text, m.start()), "volatile keyword")
        for m in FAKE.finditer(text):
            rep.review(name, ic.line_of(text, m.start()), f"the words '{m.group(0)}'")
    per_class = ", ".join(f"{k}: {v}" for k, v in sorted(counts.items())) or "no asm tokens"
    rep.finish(f"searched {scanned} .c/.h files ({per_class})")


if __name__ == "__main__":
    ic.run(main)
