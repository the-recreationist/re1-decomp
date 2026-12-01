# Disc Identification

A matching decompilation only works against one exact release. RE1 came out on PS1 in several versions, and regional and later printings can differ. This file makes sure the project matches the right one, and records its fingerprints so every later check has a fixed reference.

Target: **Resident Evil: Director's Cut, North American release, PlayStation.**

Starting point: the owner owns the retail Director's Cut (US) disc. The project uses a disc image that is verified byte-identical to the Redump dump of that disc (see Recorded values). No new image is made unless the checks below show a problem.

## Steps

1. **Record where the image came from.** Ask the owner which program made the image and roughly when, and record the image format (for example, BIN and CUE). Do not guess these.
2. **Copy, never move.** Copy the image into the project's ignored game data folder (see `docs/ASSETS_AND_LEGAL.md`). The original stays where the owner keeps it, untouched.
3. **Fingerprint the image.** Record SHA-1 and MD5 checksums of the image files.
4. **Compare with a preservation database.** Look up the checksums in a disc preservation database such as Redump to confirm the exact release and printing. Record the database entry name and any revision number.
5. **If there is no match, stop and tell the owner.** A mismatch can mean a different printing, or an image made in a way that changed or dropped some data. Explain which seems more likely and why, and let the owner decide whether to re-image the disc. Do not start phase 2 on an unconfirmed image.
6. **Read the boot configuration.** The disc's boot configuration file names the main executable. Its name contains the product serial. Record both.
7. **Fingerprint the executable and every code file.** Record SHA-1 checksums of the main executable and every overlay found in phase 1. These become the expected checksums for the full build check. They are never edited afterward.
8. **Fill in the values below only from the owner's image.** Never from memory or websites alone.

## Recorded values

- Program used to make the image, and when: NOT CONFIRMED. The owner owns the retail Director's Cut (US) disc (confirmed by the owner, 2026-11-30). The image used is verified byte-identical to the Redump dump of that disc (exact size, SHA-1 and MD5 match below). The making program is not known, and it is not needed: the Redump match fixes the exact contents.
- Disc image format: BIN and CUE, one track, MODE2/2352. Cue file is 102 bytes, SHA-1 7D3179EE116303E62A3F19F608C685652EBC3545.
- Disc image SHA-1 (track 1 .bin, 707,027,664 bytes): D926CEC7AC6A1665CC00039AB92DEE6A6BEBE824
- Disc image MD5 (track 1 .bin): 50D96C24761EBF5926719C7090F8BF22
- Preservation database entry: Redump disc 123, http://redump.org/disc/123/ , "Resident Evil: Director's Cut", Sony PlayStation, serial SLUS-00551, EXE date 1997-08-28, edition "Original, Original with Demo", no LibCrypt, no anti-modchip, errors count 0, last modified 2020-07-05. Redump lists track 1 as 707,027,664 bytes, CRC-32 a973b63a, MD5 50d96c24761ebf5926719c7090f8bf22, SHA-1 d926cec7ac6a1665cc00039ab92dee6a6bebe824. That is an exact match for size, MD5 and SHA-1. Checked 2026-11-30. Redump notes the retail release included a bonus Resident Evil 2 demo disc; that is a separate disc and is not part of this image.
- Copy in the project: game/disc in the WSL repo (ignored by git), SHA-1 re-checked after the copy. Extracted with dumpsxiso 2.30 into game/extracted (922 files, 640 MB), layout file game/layout.xml.
- Product serial (from the boot configuration): SLUS-00551. SYSTEM.CNF reads "BOOT = cdrom:SLUS_005.51;1", "TCB = 4", "EVENT = 16", "STACK = 801FFF00". This agrees with Redump.
- Main executable name: SLUS_005.51 (651,264 bytes; PS-X EXE header: load address 0x80010000, text size 0x9E800, entry point 0x8005EF34, gp 0, stack 0x801FFFF0).
- Main executable SHA-1: f01522d6cad5141bb715d4057d64314a9343a3a0
- Overlay files and SHA-1 checksums: 12 PS-X EXE files in PSX/PROG2, all dated 1997-08-24 on the disc. Small programs load at 0x800E0000: LOGO.EXE 4,096 bytes 3f7f09553fc9ec31d0e9d4e52d43d0598d33d553; PROLOGUE.EXE 4,096 bytes fd8c787c3b681b5a1b1c4be6787e728c3ca4bf1a; TITLE.EXE 8,192 bytes c040eacca76f675e1fb645acbf78a2c133b85293; SELECT.EXE 22,528 bytes 1364ec3dd45a59ea8d98be922a851ac9eb6a8bb3; ENDING.EXE 26,624 bytes cf9346afa4b952d43702ecac2634805169209924. Stage programs load at 0x80105400: STAGE1.EXE 118,784 bytes 522becbfba785bf41d802c3a8c18930c0c83ee05; STAGE2.EXE 116,736 bytes 205884b3c28e77b5f0a110c3a67871d9b7c9bb55; STAGE3.EXE 182,272 bytes 7376915c806e32683795735faca49cb7bbeb14fc; STAGE4.EXE 186,368 bytes 0ebd41246a4df524e053f3baf555ce90a3511f90; STAGE5.EXE 163,840 bytes ba1cd0a063c7b3d6faa1321036f228dcf0e8e141; STAGE6.EXE 147,456 bytes fdba0d50e89d8f1727ec07f4fc34f3eba49c0fca; STAGE7.EXE 157,696 bytes f4e1970c0ec58d6caaaa0b4737b83a032d8602f9. Every header's file size equals text size plus 0x800. These 13 checksums are the permanent expected values, stored in checksums/original_programs.sha1, and are never edited.
- No other file on the disc contains code (see KNOWLEDGE.md, Game systems).
- Date recorded and by whom: 2026-11-30, Claude Code, from the copy in the project described above.
