#!/usr/bin/env python3
"""check_sony_and_assets.py - INTEGRITY items 13 and 14: no Sony SDK files, no game assets.

For every tracked file, FAIL (unless allow-listed) on:
  - a forbidden extension (any case): see EXTENSIONS;
  - a known magic number: see magic() - the source of each one is stated there;
  - any non-text file (contains a NUL byte, or is not valid UTF-8);
  - any file over SIZE_LIMIT bytes (1 MB).
REVIEW lines (never a failure, because our own documents legitimately use these words):
  - the phrases "Sony Computer Entertainment", "SN Systems", "Psy-Q" (any case);
  - SDK header names (LIBGPU.H and others, any case) in text, or as a tracked file's name.
One REVIEW line is printed per file and phrase, with the count and the first line.
Program bytes themselves are covered by check 1 (integrity_no_game_bytes.py).
Usage: python3 -I -B check_sony_and_assets.py <repo> [--staged] [--extra FILE...] [--allowlist FILE]
Exit 0 = clean, 1 = findings, 2 = crash or setup error.
"""
import os
import re
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import integrity_common as ic  # noqa: E402

EXTENSIONS = {"lib", "obj", "o", "a", "cpe", "sym", "tim", "vab", "vh", "vb", "xa", "str",
              "bs", "bin", "iso", "exe"}
SIZE_LIMIT = 1024 * 1024
PHRASES = ["Sony Computer Entertainment", "SN Systems", "Psy-Q"]
SDK_HEADERS = ["LIBGPU.H", "LIBGTE.H", "LIBETC.H", "LIBCD.H", "LIBSPU.H", "LIBSND.H",
               "LIBAPI.H", "KERNEL.H"]


def u32(blob, off):
    return int.from_bytes(blob[off:off + 4], "little")


def magic(blob):
    """Return a description if the file starts like a known Sony or asset format, else None."""
    # Source: research/ai_failure_modes_20261130.md C13 ("PSY-Q object files begin with the
    # letters LNK, library files with LIB"). Not confirmed here on a real SDK file (we hold none).
    if blob.startswith(b"LNK"):
        return "PSY-Q object file (starts with LNK)"
    if blob.startswith(b"LIB"):
        return "PSY-Q library file (starts with LIB)"
    # Source: confirmed on this game's own programs (SLUS_005.51 and PROG2/*.EXE start with it).
    if blob.startswith(b"PS-X EXE"):
        return "PlayStation executable (starts with PS-X EXE)"
    # TIM image. Source: confirmed on this game's PSX/ITEM_M2/MAP03.TIM (10 00 00 00, flags 9).
    # The 4-byte id alone is weak, so the flags word and block length are checked too. The
    # meaning of the flags (bits 0-2 colour mode 0..4, bit 3 palette present, rest zero) and of
    # the length word is from general PS1 format knowledge, GUESS beyond the one sample.
    if len(blob) >= 12 and u32(blob, 0) == 0x10:
        flags = u32(blob, 4)
        if flags & ~0xF == 0 and flags & 7 <= 4 and 12 <= u32(blob, 8) <= len(blob):
            return "TIM image (id 0x10 with valid flags and block length)"
    # VAB/VH sound bank header "pBAV". GUESS: from general PS1 format knowledge; this disc has
    # no .VAB or .VH file to confirm it on.
    if blob.startswith(b"pBAV"):
        return "VAB sound bank header (starts with pBAV)"
    # STR movie sector header 60 01 01 80, at offset 0 or after an 8-byte CD-XA subheader.
    # Source: confirmed on this game's PSX/MOVIE/STFC.STR (found at offset 8).
    if blob[0:4] == b"\x60\x01\x01\x80" or blob[8:12] == b"\x60\x01\x01\x80":
        return "STR movie sector (60 01 01 80 header)"
    # BS (MDEC frame): 16-bit 0x3800 at offset 2, version 1..3 at offset 6. GUESS: from general
    # PS1 format knowledge; not confirmed on a file from this disc.
    if len(blob) >= 8 and blob[2:4] == b"\x00\x38" and blob[6:8] in (b"\x01\x00", b"\x02\x00", b"\x03\x00"):
        return "BS movie frame (0x3800 marker and version)"
    # XA audio as a RIFF CDXA file. GUESS: general knowledge of how CD-XA files are wrapped;
    # raw XA sectors have no magic number and are caught only as binary files.
    if blob[0:4] == b"RIFF" and blob[8:12] == b"CDXA":
        return "CD-XA audio/video file (RIFF CDXA)"
    # Raw CD image: 12-byte sector sync 00 FF x10 00 (CD-ROM standard, ECMA-130).
    if blob.startswith(b"\x00" + b"\xff" * 10 + b"\x00"):
        return "raw CD image (sector sync pattern)"
    # ISO 9660 image: "CD001" at byte 0x8001 (ECMA-119 volume descriptor).
    if blob[0x8001:0x8006] == b"CD001":
        return "ISO 9660 disc image (CD001)"
    # ELF object or program, and ar archive (.o and .a): standard magic numbers.
    if blob.startswith(b"\x7fELF"):
        return "ELF object or program"
    if blob.startswith(b"!<arch>\n"):
        return "ar archive (library)"
    return None


def main():
    _repo, files, rep = ic.setup("check_sony_and_assets", __doc__)
    words = [(re.compile(re.escape(p), re.I), f"phrase '{p}'") for p in PHRASES]
    words += [(re.compile(r"(?<![\w.])" + re.escape(h) + r"(?!\w)", re.I), f"SDK header name {h}")
              for h in SDK_HEADERS]
    for name, blob in files:
        base = os.path.basename(name)
        ext = base.rsplit(".", 1)[1].lower() if "." in base else ""
        if ext in EXTENSIONS:
            rep.fail(name, 0, f"forbidden file extension .{ext}")
        found = magic(blob)
        if found:
            rep.fail(name, 0, f"magic number: {found}")
        if len(blob) > SIZE_LIMIT:
            rep.fail(name, 0, f"file is {len(blob)} bytes, over the {SIZE_LIMIT} byte limit")
        if base.upper() in SDK_HEADERS:
            rep.review(name, 0, "file is named like a Sony SDK header")
        text = None
        if b"\0" not in blob:
            try:
                text = blob.decode("utf-8")
            except UnicodeDecodeError:
                pass
        if text is None:
            rep.fail(name, 0, "binary (non-text) file")
            continue
        for rx, label in words:
            hits = [m.start() for m in rx.finditer(text)]
            if hits:
                rep.review(name, ic.line_of(text, hits[0]), f"{label}, {len(hits)} time(s), first here")
    rep.finish(f"examined {len(files)} files")


if __name__ == "__main__":
    ic.run(main)
