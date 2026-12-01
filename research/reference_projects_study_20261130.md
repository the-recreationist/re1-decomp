# Reference PS1 decomp projects study, for RE1 Director's Cut (SLUS-00551)

Date: 2026-11-30. Research only. Nothing from the cloned repos was run, built or executed; files were read only.

How to read this file. Local claims come from files I opened in the three read-only clones, and the file path is given. The clones are in a reference folder on the Windows side. Paths starting SH/ mean the clone silent-hill-decomp (commit ae9ba34f). Paths starting SOTN/ mean the clone sotn-decomp (commit c0089297). Paths starting SR/ mean the clone soul-re (commit c194b655). Flags quoted from those files are verbatim.

Web claims are different. They came through a fetch tool that summarises pages, so even where it shows quoted lines they must be treated as "reported by the fetch tool, not verified by me". Re-open the URL before relying on any of them. Anything I infer is labelled GUESS.

Counts of INCLUDE_ASM lines were made by a text search of each src folder at the cloned commit. They are a rough indicator, not the projects' official progress figures.


## 0. The most important finding first

Two repositories on GitHub claim a complete byte-matching decompilation of Resident Evil Director's Cut Dual Shock Version (USA, SLUS-00747, 1998). That is not our disc (ours is SLUS-00551, EXE dated 1997-08-28), but it is the same game one revision later.

Both of them, independently, report the same compiler: GCC 2.6.3 for the main program at -O2 with -G0, the overlays at -O0, and Sony assembler ASPSX 2.56. Details and sources are in section 9. Neither repo has a licence file, so their code cannot be copied.

I found no decompilation of our exact version (SLUS-00551) and none of the 1996 original.


## 1. Silent Hill decomp (Vatuu / shdecompilations)

### 1.1 Status and how a match is proved

The README says it is "An in-progress decompilation" and that the percentage "tracks how much of the game's compiled code has been matched". The actual numbers are live badges from decomp.dev, so the percentage is not in the repo. Source: SH/README.md lines 8 to 53.

My text search found 21 INCLUDE_ASM lines and 104 mentions of NON_MATCHING across 507 C and header files in SH/src. So it is close to fully matched for the code that has been split. GUESS: near complete; check decomp.dev for the real figure.

A match is proved by SHA-256. The Makefile target `checksum` runs `sha256sum --ignore-missing --check "$(CONFIG_DIR)/checksum.sha"`, and the default `build` target depends on it. The check is skipped only when SKIP_ASM is 1. Source: SH/Makefile lines 589 and 717 to 722. The checksum file lists one hash per built binary, for example build/USA/out/SLUS_007.07 and build/USA/out/1ST/BODYPROG.BIN. Source: SH/configs/USA/checksum.sha.

Each splat config also carries a sha1 of the original input file. Source: SH/configs/USA/main.yaml line 2.

CI runs `make GAME_VERSION=... generate` then `make GAME_VERSION=... CHECKSUM=1 build` for five game versions. The game files are not in the repo; CI copies them out of a private container image (`cp -r -p /files/assets/...`). Source: SH/.github/workflows/check.yml.

Progress is measured with objdiff. `make report` builds with `NON_MATCHING=1 SKIP_ASM=1`, then runs `objdiff report generate > build/USA/progress.json`. A second method, `report-self`, compares the matching build against itself, relying on a `.NON_MATCHING` marker symbol on anything still included as assembly. Source: SH/Makefile lines 604 to 667.

Three build modes exist: normal (INCLUDE_ASM pulls in original assembly), NON_MATCHING=1 (compiles the alternative C inside `#ifdef NON_MATCHING` blocks), and SKIP_ASM=1 (leaves assembly out so only real C is counted). Source: SH/Makefile lines 198 to 204 and SH/include/decomp/include_asm.h.

### 1.2 Layout, game data and extraction

The disc image goes in rom/image, which holds only a .gitkeep file. The Makefile reads `rom/image/SLUS-00707.bin`. Source: SH/Makefile lines 96 and 150.

The .gitignore keeps all game-derived material out: `asm/`, `assets/`, `build/`, `rom/`, `linkers/`, `expected/`, `permuter/`, plus `objdiff.json` and `ctx.c`. There is one exception line, `!*/place-the-bin-and-cue-here`. Source: SH/.gitignore.

Extraction is `make extract`: dumpsxiso with flags `-x "rom/USA" -s "rom/USA/layout.xml" "rom/image/SLUS-00707.bin"`, then their own Python tool tools/silentassets/extract.py which unpacks the game's two container files into assets/USA. Source: SH/Makefile lines 150 to 152 and 682 to 685. Rebuilding a disc uses mkpsxiso with `-y -q`.

`make setup` does extract then generate (splat). Source: SH/Makefile lines 673 to 676.

Correction to the earlier research file: it said the dumpsxiso and mkpsxiso usage was a summary. The verbatim flags are the ones just quoted.

### 1.3 splat configuration

Main executable, SH/configs/USA/main.yaml. Key options verbatim: `platform: psx`, `compiler: GCC`, `find_file_boundaries: False`, `gp_value: 0x80022BB0`, `global_vram_start: 0x80010000`, `global_vram_end: 0x80200000`, `use_legacy_include_asm: False`, `asm_function_macro: glabel`, `asm_jtbl_label_macro: jlabel`, `asm_data_macro: dlabel`, `generate_asm_macros_files: False`, `section_order: [".rodata", ".text", ".data", ".sdata", ".sbss", ".bss"]`, `subalign: 4`, `ld_bss_is_noload: False`, `hasm_in_src_path: True`, `o_path: ../../lib`, string guesser levels 2.

The main segment starts at file offset 0x800 with `vram: 0x80010000`, `align: 4`, `subalign: 4`, `bss_size: 0x1EC8`. Before it is a `header` segment at 0x0.

The option migrate_rodata_to_functions is not set in the Silent Hill configs I read.

Symbol files are per binary: `symbol_addrs_path` lists configs/USA/sym.bodyprog.txt and configs/USA/sym.main.txt. Symbol lines look like `g_OvlDynamic = 0x80010000; // type:u32`. Source: SH/configs/USA/sym.main.txt.

Overlays. Every overlay has its own yaml and is linked on its own. The engine overlay BODYPROG.BIN has `start: 0x0`, `vram: 0x80024B60`. Source: SH/configs/USA/bodyprog.yaml. Every map overlay loads at the same address, `vram: 0x800C9578`. Source: SH/configs/USA/maps/map0_s00.yaml.

Overlays sharing addresses are handled by never linking them together. Each overlay's yaml lists the symbol files of the main executable and the engine first, then its own (for example sym.main.txt, sym.bodyprog.txt, maps/sym.map0_s00.txt). The link step passes `-T` for the overlay's own undefined_syms_auto and undefined_funcs_auto files plus one shared hand-written file, configs/USA/lib_externs.ld, which fixes library function addresses such as `printf = 0x80012F3C;`. Source: SH/Makefile lines 259 to 267 and SH/configs/USA/lib_externs.ld.

Splat is run as `python3 -m splat split --disassemble-all <yaml>`. Source: SH/Makefile lines 123 and 148.

Small oddity, for the record: the configs name `reloc_addrs_path` files (rel.main.txt) and the map yaml names `extensions_path: tools/splat_ext`, but I did not find those files in the clone. I did not investigate further.

### 1.4 Compile pipeline, verbatim

Tools: `CROSS := mips-linux-gnu`, `CPP := $(CROSS)-cpp`, `CC := tools/gcc-2.8.1-psx/cc1`, `CC272 := tools/gcc-2.7.2-cdk/cc1`. Source: SH/Makefile lines 112 to 119.

Preprocessor flags: `-Iinclude -I build/USA -Iinclude/psyq -Iinclude/decomp -D_LANGUAGE_C -DUSE_INCLUDE_ASM -P -MMD -MP -undef -Wall -lang-c -nostdinc -DVER_USA`. Source: SH/Makefile lines 139 to 141.

Compiler flags: `-O2 $(DL_FLAGS) -mips1 -mcpu=3000 -w -funsigned-char -fpeephole -ffunction-cse -fpcc-struct-return -fcommon -fverbose-asm -msoft-float -mgas -fgnu-linker -quiet`. Source: SH/Makefile line 174.

The -G value: `-G8` for files under /main/ and for libkpad, `-G0` for everything else, which means all overlays. Source: SH/Makefile lines 168 to 170.

maspsx flags: `--gnu-as-path mips-linux-gnu-as --aspsx-version=2.77 --run-assembler` followed by the assembler flags. For libkpad the version is 2.67. Two sound files (smf_mid, smf_io) add `--expand-div`. Two targets (bodyprog, screens/stf_roll) add `--use-comm-section`. Source: SH/Makefile lines 176 to 185.

Assembler flags: `-EL -Iinclude ... -O2 -G0-or-G8 -march=r3000 -mtune=r3000 -no-pad-sections`. Linker flags: `-EL -G0-or-G8 -O2 -nostdlib --no-check-sections`. Source: SH/Makefile lines 172 to 173.

The steps are: cpp to a .i file; convert text encoding from UTF-8 to Shift-JIS with a Python wrapper; cc1 to a .c.s file; maspsx to a .c.o file. Source: SH/Makefile lines 740 to 780.

libkpad is compiled with a different compiler. The comment says "Switch compiler to 2.7.2-cdk / 2.7.2-970404 for `libkpad` code." Source: SH/Makefile line 769. So one game can contain code from more than one compiler and assembler version.

How they chose the compiler: I found no document in the repo explaining it. The only provenance note is SH/tools/gcc-2.8.1-psx/README.md: "The binaries in this folder were downloaded from the releases of the old-gcc repo." That corrects the earlier research file, which said the origin was not stated.

### 1.5 Sony library handling

Silent Hill does not decompile the Sony libraries. It links the original PSY-Q object files. There are 213 .o files under SH/lib, in folders libapi, libc, libcard, libcd, libds, libetc, libgpu, libgs, libgte, libpad, libpress, libspu. The splat config places them with the `o` segment type, for example `[0x29BC, o, libapi/a36] #EnterCriticalSection`. Source: SH/configs/USA/main.yaml lines 85 to 123.

Library versions are recorded per library in SH/lib/versions.txt, for example "libc (1): 4.4.0.0", "libcd (4): 4.3.1.0", "libgpu (7): 4.3.0.0". So the game mixes PSY-Q 4.3 and 4.4 libraries.

Identification used the lab313ru signature database: a config comment links to github.com/lab313ru/psx_psyq_signatures file 470/LIBSPU.LIB.json. Source: SH/configs/USA/main.yaml line 98. The Analysis Guide also mentions the Ghidra loader's "PsyQ Signatures" option. Source: SH/docs/Analysis Guide.md line 35.

Some objects had to be edited to fit, for example "libgpu/sys.o: resized .bss section to 0x5F0" and several with "reordered weak .bss variables". Source: SH/lib/versions.txt.

Licence note. Those .o files and the headers in SH/include/psyq are Sony SDK material. The repo's GPL licence cannot cover them. For us this approach means committing Sony binaries, which our assets rule forbids. GUESS on how the .o files were made (not stated in the repo): extracted from the PSY-Q .LIB archives and converted to ELF.

### 1.6 Matching workflow and guides

SH/docs/Analysis Guide.md covers loading the main program plus overlays into Ghidra with their script tools/ghidra_scripts/LoadSHOverlays.py, and a decomp.me walkthrough. Useful points from it:

Choose the "Silent Hill" preset under PlayStation on decomp.me. Generate context with `tools/m2ctx.py <file.c>`.

For functions with jump tables, paste the jump table data in a `.section .rodata` block ahead of the function text, or m2c cannot decompile it.

If .rodata offsets or branch targets look wrong on decomp.me, remove other functions' bodies from the context, because their rodata gets placed first.

There is no compiler-quirk guide in this repo. SH/docs/Coding Conventions.md is style only. The wiki was not in the clone.

### 1.7 Tooling glue worth learning from

tools/postbuild.py patches "garbage bytes" back into built binaries. Its header explains that the original linker psylink "seems to have a bug where random memory bytes were used as padding bytes between TU segments". It holds a table of offset and byte values per version. Expect the same problem in RE1.

tools/psylink_commons.py reproduces psylink's placement of uninitialised globals. Its header says psylink ordered them "by a hash of the name (its length plus the sum of its characters, mod 512)", which GNU ld cannot copy, so the script writes addresses into the linker script.

tools/objdiff/objdiff_generate.py builds objdiff.json from a category file, tools/objdiff/config-retail.yaml. objdiff version is pinned in tools/objdiff/source.txt as v3.8.3 objdiff-cli.

tools/hide_jtbl_syms.py hides splat's jtbl symbols so objdiff does not count jump tables as missing data.

tools/compare_elf_to_splat.py and tools/find_sym_overlaps.py check the symbol files against the built ELF. tools/func_rater.py scores unmatched functions by difficulty. permute.sh wraps decomp-permuter; permute_defaults.toml sets `compiler_type = "base"`.

### 1.8 Licence

GNU General Public License version 3. Source: SH/LICENSE.


## 2. Castlevania SOTN decomp (Xeeynamo)

### 2.1 Status and how a match is proved

The README calls it "A work-in-progress decompilation" that "compiles byte-for-byte to the same binaries". It covers PS1 US, a PSP build, and Saturn. Source: SOTN/README.md.

My search found 3041 INCLUDE_ASM lines and 812 NON_MATCHING mentions in SOTN/src, but that folder mixes PS1, PSP and Saturn code, so the number says little about the PS1 version alone.

A match is proved by SHA-1. config/check.us.sha lists one hash per output, for example `54828d4e44ea9575f2a0917ff63def42a304abff  build/us/main.exe`. The check is done by their own Go tool, tools/sotn-assets/check.go, which reads `config/check.<version>.sha`. It can be skipped with the environment variable SKIP_CHECK. Source: SOTN/tools/sotn-assets/build.go line 58 and check.go line 105.

CI step "Build binaries and check if they match" runs `make build`. Game files come from a private repository fetched with a secret token. Source: SOTN/.github/workflows/validate-and-report.yml.

Progress: tools/progress.py uses the mapfile_parser library and uploads to a service called frogress; a decomp.dev report.json is also produced. Their INCLUDE_ASM macro emits a `<name>.NON_MATCHING` symbol so tools can count unmatched functions. Source: SOTN/tools/progress.py and SOTN/include/include_asm.h.

### 2.2 Layout, game data and extraction

The disc goes in disks/. The README there says "You need to rename the CUE file as sotn.us.cue". Source: SOTN/disks/README.

.gitignore excludes `asm/`, `build/`, `expected/`, `disks/`, `nonmatchings/`, `/assets/`, `objdiff*.json`, `ctx.c`, ninja files. Source: SOTN/.gitignore.

Extraction is their own Go tool: `bin/sotn-disk extract disks/sotn.us.cue disks/us`. Assets are then handled by another Go tool driven by config/assets.us.yaml. Source: SOTN/Makefile lines 199 to 240.

### 2.3 splat configuration

Main executable, SOTN/config/splat.us.main.yaml. Verbatim options: `platform: psx`, `compiler: GCC`, `find_file_boundaries: yes`, `use_legacy_include_asm: no`, `asm_jtbl_label_macro: jlabel`, `disassemble_all: true`, `global_vram_start: 0x80010000`, `section_order` of .rodata, .text, .data, .bss, `ld_generate_symbol_per_data_segment: true`, `create_undefined_funcs_auto: no`, `create_undefined_syms_auto: yes`. Segment `[0x800, header]` then code at `start: 0x00000800`, `vram: 0x80010000`, `align: 4`, `subalign: 4`.

They do not set gp_value or ld_bss_is_noload. That fits their -G0 build.

Overlays: one yaml each. The engine overlay DRA.BIN is at `vram: 0x800A0000` with section order .data, .rodata, .text, .bss, .sbss. Every stage overlay loads at `vram: 0x80180000`, and stage configs set `migrate_rodata_to_functions: no`. Source: SOTN/config/splat.us.dra.yaml and splat.us.stnz0.yaml.

Shared addresses are again handled by separate links. Each link gets `-T config/undefined_syms.us.txt` (a hand-kept list of cross-binary globals such as `g_api = 0x8003C774;`) plus that overlay's auto files. Source: SOTN/tools/builds/gen.py lines 763 to 800. The weapon overlays, where many files share one address, add `exclusive_ram_id: weapon` and `symbol_name_format: $SEG_$VRAM`. Source: SOTN/config/splat.us.weapon.yaml.

splat is pinned old: `splat64==0.34.1`, `spimdisasm==1.35.0`. Source: SOTN/tools/requirements-python.txt.

### 2.4 Compile pipeline, verbatim

The build is generated by SOTN/tools/builds/gen.py into ninja rules. The C rule, lines 892 to 900, is this chain:

`cpp -nostdinc $cpp_flags -MMD -MF $out.d -lang-c -Iinclude -Iinclude/psxsdk -undef -Wall -fno-builtin` plus defines `-Dmips -D__GNUC__=2 -D__OPTIMIZE__ -D__mips__ -D__mips -Dpsx -D__psx__ -D__psx -D_PSYQ -D__EXTENSIONS__ -D_MIPSEL -D_LANGUAGE_C -DLANGUAGE_C -DNO_LOGS -DHACKS -DUSE_INCLUDE_ASM -D_internal_version_$version -DSOTN_STR`

piped to `tools/sotn_str/target/release/sotn_str process --sjis`

piped to `bin/cc1-psx-26 -G0 -w -funsigned-char -fpeephole -ffunction-cse -fpcc-struct-return -fcommon -fverbose-asm -msoft-float -g -quiet -mcpu=3000 -fgnu-linker -mgas -gcoff $cc_flags` where cc_flags defaults to `-O2`

piped to `bin/cmaspsx $aspsx_ver` where the default is 2.34

piped to `mipsel-linux-gnu-as -Iinclude -march=r3000 -mtune=r3000 -no-pad-sections -O1 -G0 -o $out`.

Link: `mipsel-linux-gnu-ld -nostdlib --no-check-sections $ld_flags -Map $map_out -T $in $symbols_arg -o $out`. Then `mipsel-linux-gnu-objcopy -O binary`. Source: gen.py lines 918 to 927.

So SOTN uses -G0 everywhere, GCC 2.6.3, and ASPSX 2.34.

Per-file overrides are done with a comment on the first lines of the C file, for example `//! PSYQ=3.3 O=1`. The code maps PSYQ 3.3 to ASPSX 2.21 and PSYQ 3.5 to ASPSX 2.34. Source: gen.py lines 130 to 182. Files using it include src/main/psxsdk/libgpu/font.c and sys.c (PSYQ=3.3), src/sd/sd.c (PSYQ=3.3 O=1) and src/weapon/w_029.c (O=1). So again one game mixes library versions and optimisation levels.

Corrections to the earlier research file. First, it was unsure what cmaspsx is. It is tools/builds/cmaspsx.c, whose header says "C port of maspsx by Mark Street ... Minimalistic port that works specifically for SOTN Decomp", MIT licensed, compiled with the host cc. Second, the compiler: the repo now builds cc1-psx-26 from the plain gcc-2.6.3 source tarball plus their own patch, via SOTN/tools/builds/cc1-psx-26/Dockerfile, configured with `--target=mips-sony-psx --with-endian-little --with-gnu-as`. The download is checked against SOTN/bin/cc1-psx-26.tar.gz.sha256. Third, the preprocessor is the host `cpp`, not a MIPS one.

How they chose the compiler: not explained in the repo or on the wiki Decompilation page (fetch summary of https://github.com/Xeeynamo/sotn-decomp/wiki/Decompilation).

### 2.5 Sony library handling

SOTN decompiles the Sony libraries to C alongside the game. They live in SOTN/src/main/psxsdk with folders libapi, libc, libcard, libcd, libetc, libgpu, libgs, libgte, libsnd, libspu, and are listed in the splat config as ordinary `c` segments, for example `[0x192C, c, psxsdk/libgpu/ext]`. Headers are in SOTN/include/psxsdk.

How functions were identified is not documented in the files I read.

Reuse and licence: this matched library C is under the repo's AGPL-3.0 licence as far as the repo states, though the underlying code is Sony's. It targets PSY-Q 3.3 and 3.5 era libraries. Copying it would bind us to AGPL terms and needs an owner decision; studying it is fine.

### 2.6 Matching workflow and guides

The repo has only SOTN/docs/STYLE.md and NAMING.md (style). The workflow is on the wiki. Fetch summary of the Decompilation page: build and get all OK; pick a function from a difficulty-sorted list; check whether it duplicates a function in another overlay; generate C with m2c; diff with asm-differ; "Keep refactoring the code until the two assemblies match"; use `#ifndef NON_MATCHING` for logically equivalent code that does not match. On decomp.me the compiler is "gcc 2.6.3-psx + maspsx" with the preset "Castlevania: Symphony of the Night". The page links to separate wiki pages on jump tables and register tricks, which I did not read.

### 2.7 Tooling glue worth learning from

tools/symbols.py: sort symbol files, cross-reference symbols between two overlays or two game revisions, remove orphan symbols, and export symbols from an ELF or map file.

tools/dirt_patcher.py with config/dirt.us.json: the same idea as Silent Hill's postbuild script, a list of offset and byte values patched into the built binary to reproduce linker padding garbage.

tools/dups (Rust): finds duplicate functions across overlays with a similarity threshold.

tools/sotn_permuter: a wrapper around decomp-permuter. permuter_settings.us.toml sets `compiler_type = "gcc"`, the full compile command, `asm_prelude_file = "include/main.inc"`, and a decomp.me mapping `"mipsel-linux-gnu-cpp" = "psyq4.0"`. decomp-permuter is pinned to commit b44b0622.

diff_settings.py for asm-differ takes `--overlay` and `--version` arguments.

### 2.8 Licence

GNU Affero General Public License version 3. Source: SOTN/LICENSE and SOTN/src/LICENSE.


## 3. Soul Reaver decomp, soul-re (fmil95)

### 3.1 Status and how a match is proved

Target is a prototype build dated 1999-07-14 that ships with a full debug symbol file, not the retail release. Source: SR/README.md and SR/docs/INSTALL.MD. That is a big advantage we will not have.

My search found 15 INCLUDE_ASM lines and 32 NON_MATCHING mentions across 114 files in SR/src, so the game code is nearly all matched. GUESS: near complete; official numbers are on the project's progress site.

A match is proved by a direct file comparison, not a hash file: `diff game/SLUS_007.08 build/KAIN2.EXE && printf "EXE: OK\n"`, and the same for each overlay .bin. It is on by default (`COMPARE ?= 1`) and turned off by NON_MATCHING=1. Source: SR/Makefile lines 6, 26 to 28, 326 to 328, 347 to 349. Each splat yaml also has a sha1.

CI: `make setup` then `make -j12` in a private container that holds the game files. Source: SR/.github/workflows/verify.yml. Progress uses `objdiff report generate` and publishes a site with tools/scripts/progress_site.py. Source: SR/.github/workflows/progress_report.yml.

A nice detail: with SKIP_ASM, their INCLUDE_ASM macro emits a two-instruction stub under each function's name "so every function shows up in the report as an unmatched symbol instead of vanishing". Source: SR/include/include_asm.h.

### 3.2 Layout, game data and extraction

Game files go in game/. Its own .gitignore is two lines: `*` and `!.gitignore`, so the folder exists in git but nothing in it is tracked. Source: SR/game/.gitignore. The root .gitignore also lists `SLUS_007.08`, `asm/`, `build/`, `expected/`, `*.DAT`, `bigfile/`, every overlay .bin and .drm, and `include/Libs/psyq_4.3`.

Extraction: `cd-dat-utils unpack` unpacks the game's big archive, and `cd-dat-utils undrm` removes the runtime relocation from the overlays so they can be split. Source: SR/Makefile lines 241 to 245.

### 3.3 splat configuration

Main executable, SR/config/splat/SLUS_007.08.yaml. Verbatim options: `platform: psx`, `compiler: GCC`, `find_file_boundaries: False`, `gp_value: 0x800D7598`, `use_legacy_include_asm: False`, `section_order: [".rodata", ".text", ".data", ".sdata", ".sbss", ".bss"]`, `auto_link_sections: []`, `create_undefined_funcs_auto: False`, `create_undefined_syms_auto: False`, `ld_bss_is_noload: True`, `subalign: 4`, `migrate_rodata_to_functions: True`, `hasm_in_src_path: True`, `make_full_disasm_for_code: True`, `asm_jtbl_label_macro: jlabel`. The code segment has `bss_size: 0xDDC8` and `bss_contains_common: True`.

Overlays, for example SR/config/splat/hunter.yaml: `vram: 0x88000000`, `ld_bss_is_noload: False`, `global_vram_start: 0x80010000`, `global_vram_end: 0x800E0000`, symbol files are the main list plus the overlay's own. All overlays use the same made-up address 0x88000000 and are linked separately, each with its own undefined_syms_auto and undefined_funcs_auto files.

The Makefile has a line marked "Temporary hack for noload segment wrong alignment" that edits the generated linker script with sed. Source: SR/Makefile lines 303 to 304. So ld_bss_is_noload True needed a workaround there.

### 3.4 Compile pipeline, verbatim

`CC := tools/gcc-2.8.1-psx/cc1`. `CFLAGS := -O2 -G4096 -gcoff -quiet -fsigned-char`. `CPPFLAGS := -Iinclude -Isrc -DTARGET_PSX`. Source: SR/Makefile lines 68 and 88 to 90.

`MASPSX := python3 tools/maspsx/maspsx.py --use-comm-section --max-comm-alignment 4 --aspsx-version=2.81 -G4096`. Source: line 60.

`ASFLAGS := -Iinclude -march=r3000 -mtune=r3000 -no-pad-sections`, with `mips-linux-gnu-as -EL`. Link flags: `--no-check-sections -nostdlib` plus `-T` symbol files.

The compile line is `$(CPP) $(CPPFLAGS) ... -ffreestanding ... $< | $(CC) $(CFLAGS) | $(MASPSX) $(if $(findstring Overlays,$@),--expand-div -G0,) ... | $(AS) $(ASFLAGS) -o $@`. Source: line 285.

So the main program uses -G4096 (nearly everything addressed through the gp register) and overlays use -G0 with --expand-div.

Per-file overrides are plain Makefile lines. Some main-program files add `-G0` (CINEPSX, MEMCARD, MCASSERT, MENUUTIL). About 25 files add `-funsigned-char`. Source: lines 146 to 214. This shows that char signedness and -G can differ file by file inside one game.

The final EXE is padded: `objcopy -O binary --gap-fill 0x00 --pad-to 0x0C3000`. Source: line 325.

A host gcc syntax check runs before each compile (`-fsyntax-only -fno-builtin -std=gnu90 -Wall -Wextra`) to get modern warnings. Source: lines 104 to 105 and 283.

How they chose the compiler: not explained in the repo.

### 3.5 Sony library handling

The libraries are left as assembly and never decompiled. The splat config has 126 `asm` segments, 27 `data` and 14 `rodata` segments named by library and module, for example `[0x0AA27C, asm, lib/libetc/intr]` and `[0x0AD068, asm, lib/libgte/mtx_05]`. The module names show they were identified against PSY-Q library members, but the method is not documented.

Sony headers are not committed. The Makefile looks for them in include/Libs/psyq_4.3, which is git-ignored, and defines USE_PSYQ only if present. The repo carries its own SDK.h and gte_macros.h instead.

This is the approach that fits our asset rules best: name the library code, keep it as extracted assembly (never committed), write our own headers.

### 3.6 The decompilation reference

SR/docs/DECOMPILATION.MD is a beginner's pattern guide. Most useful points:

GTE macros. If m2c prints "unknown instruction: mtc2" or mfc2, ctc2, swc2, the source used a Sony GTE macro (gte_ prefix). A full macro list is at github.com/Decompollaborate/rabbitizer docs/r3000gte/gte_macros.h.

Array access. m2c writes `*(base + index * 32)`; if 32 is the struct size, rewrite as `base[index]`.

Absolute value. `a = b; if (a < 0) a = -a;` is usually `abs(b)`.

Loops. A guarded `if (cond) { do { ... } while (cond); }` is a `while` loop. The same shape with the counter changed inside is a `for` loop. The guide stresses that the loop form changes "what instructions are emitted, the order of emission, and the registers that are used".

Bit clearing. `flags &= 0xF7FF` should be written `flags &= ~0x800`.

Division by a power of two. `if (x < 0) x += 0xFFF; return x >> 12;` is signed `x / 4096`.

Stack variables. A variable m2c names sp10 is at stack size minus its offset from the top; adjacent spXX names are usually fields of one struct on the stack.

Hand-written assembly functions exist and are left alone.

SR/docs/CONTRIBUTING.MD adds process rules: one matched function per commit; mark any helper variable or filler statement with a comment, for example `do {} while (0); // garbage code for reordering`; and if a function matches on decomp.me but not in the build, keep both the INCLUDE_ASM and the C inside `#ifndef NON_MATCHING`.

### 3.7 Tooling glue worth learning from

tools/scripts/comm_to_sbss.py sits between maspsx and the assembler and turns listed common symbols into real definitions in a fixed order, because "GNU ld allocates COMMON symbols in hash-table order" and cannot copy psylink. The Makefile lists the symbols per file in COMM_SBSS variables.

tools/splat_ext/_c.py is a small splat extension so INCLUDE_ASM lines inside #included .c files are found. tools/scripts/first_diff.py finds the first differing instructions between built and original. tools/scripts/permute.py takes a decomp.me scratch link.

permuter_settings.toml.in: `compiler_type = "gcc"`, a `[preserve_macros]` section protecting `gte_.+`, MAX and MIN, and a decomp.me compiler mapping to "gcc2.8.1-psx".

### 3.8 Licence

MIT. Source: SR/LICENSE.


## 4. Side by side, in sentences

Compiler. Silent Hill (1999) and Soul Reaver (1999) use GCC 2.8.1. SOTN (1997) uses GCC 2.6.3. Silent Hill also has one library built with GCC 2.7.2.

Assembler version passed to maspsx. SOTN 2.34 and 2.21. Silent Hill 2.77 and 2.67. Soul Reaver 2.81.

-G value. SOTN -G0 everywhere. Silent Hill -G8 for the main program and -G0 for overlays. Soul Reaver -G4096 for the main program and -G0 for overlays. In all three, overlays are -G0.

Sony libraries. Silent Hill links original Sony objects. SOTN decompiles them to C. Soul Reaver leaves them as assembly.

Match check. Silent Hill SHA-256 file. SOTN SHA-1 file. Soul Reaver direct diff against the original.

Every project links each overlay separately and feeds it the main program's symbols through linker `-T` files.

Every project needed a fix for psylink behaviour that GNU ld cannot copy: padding garbage (Silent Hill, SOTN) or the order of uninitialised globals (Silent Hill, Soul Reaver).


## 5. decomp.me presets

I could not read the decomp.me preset list directly; its API returned HTTP 403 to the fetch tool. What the repos themselves say:

Silent Hill: preset "Silent Hill" under PlayStation. Source: SH/docs/Analysis Guide.md line 97.

Soul Reaver: presets "Legacy of Kain: Soul Reaver" and "Legacy of Kain: Soul Reaver (overlays)"; compiler id "gcc2.8.1-psx". Source: SR/docs/CONTRIBUTING.MD and SR/permuter_settings.toml.in.

SOTN: preset "Castlevania: Symphony of the Night", compiler "gcc 2.6.3-psx + maspsx" (wiki, fetch summary). Their permuter file maps to a compiler id "psyq4.0". Source: SOTN/tools/sotn_permuter/permuter_settings.us.toml.

Whether a Resident Evil preset exists on decomp.me: NOT CHECKED, could not reach the list.


## 6. Existing Resident Evil and Capcom decompilations

All of this section is from GitHub search results and repo pages read through the fetch tool on 2026-11-30. Treat every detail as unverified until the pages are opened directly.

ThePerfectVale/Resident-Evil-Directors-Cut-Dualshock-Decompilation. https://github.com/ThePerfectVale/Resident-Evil-Directors-Cut-Dualshock-Decompilation . Target: Director's Cut Dual Shock, USA, SLUS-00747. It lists a main program SLUS_007.47 and 12 overlay executables in PSXUSA/PROG2: LOGO, PROLOGUE, TITLE, SELECT, ENDING and STAGE1 to STAGE7. Claimed status: 100 percent, 2430 of 2430 functions, checked by SHA-1, no assembly left. Compiler: GCC 2.6.3 PSX built from source. Tools: splat, m2c, maspsx, mkpsxiso. No licence file. It has a docs folder including matching_guide.md, psyq_sdk.md, project_history.md, disc_contents.md and re1_ram_map.md.

MeganGrass/bio1-ds. https://github.com/MeganGrass/bio1-ds . Target: Director's Cut Dual Shock (1998). Claims "The main executables and all overlays are completely decompiled and byte-matching." It builds on Windows with the real Sony tools rather than maspsx. Its makefile comments reportedly say: compile with GCC 2.6.3's cc1, assemble "with ASPSX 2.56 (PSY-Q 4.0)", link with PSYLINK 2.52; "The main program is compiled at -O2, the overlays at -O0"; flags `-O2 -G0` and `-O0 -G0`. No licence file.

MeganGrass/bio2-ds and MeganGrass/bio2-proto. Resident Evil 2 Dual Shock (1998) and a 1996 RE2 prototype, both claimed complete and byte-matching. The RE2 readme says symbol names came mostly from a 1997 beta disc's MAIN.SYM debug file. No licence file.

ecruells/resident-evil-pc-decomp. Resident Evil 1 PC port (1997). A functional rewrite from Ghidra output, not byte-matching. Claims 1716 of 1717 game-logic functions. GPL-3.0. Useful to us as a readable description of game logic, with original PC addresses in comments. Because the PC port and PS1 version share game logic (GUESS, likely but unverified), it may help with naming.

anzaldoivan/dino-crisis-2-decomp. Dino Crisis 2, PS1 USA, SLUS-01279. Matching, early stage, SHA-1 checks on the executable and 82 overlays. Compiler version not stated on the page. Tooling MIT; "No license is asserted over the reimplemented sources".

Others, not PS1 or not matching: recvx-decomp (Code Veronica X, PS2, MIT, described as completed), adonis-singh/re4 (RE4 GameCube, byte-identical), caprado/REOF2 and GalaxyNostalgia/Outbreak-decomp (Outbreak, PS2), cakehonolulu/Bullseye (Dead Aim, PS2), three RE2 Nintendo 64 projects, and two Dino Crisis "recomp" (recompilation) projects by alexbeavs-ps1-ports.

Not found: any decompilation of SLUS-00551, of the 1996 original Resident Evil, of RE3, or of Dino Crisis 1 as a matching PS1 project. The search covered GitHub repository names and descriptions only, and I read only the first page of each result list. Projects on other hosts or with unusual names could have been missed.


## 7. What the Dual Shock projects report about the toolchain

From ThePerfectVale's dualshock/Makefile, as quoted by the fetch tool:

`CFLAGS := -quiet -G0 -mcpu=3000 -mips1 -fno-builtin -msoft-float`. Optimisation is `-O2` for files under main/ and `-O0` for everything else. `MASPSXFLAGS := --aspsx-version=2.56 --expand-div`. `ASFLAGS := -EL -march=r3000 -mtune=r3000 -mabi=32 -no-pad-sections -O1 -G0 -Iinclude`. `LDFLAGS := -EL -m elf32ebmip -nostdlib --no-check-sections`. Compiler path `old-gcc-build/gcc-2.6.3-psx`.

How they identified the compiler (project_history.md and matching_guide.md, fetch summary): they tested "the first 15 test functions"; GCC 2.6.3 matched 15, 2.7.2 matched 13, 2.8.1 matched 4. They note "Capcom code never uses $gp", which is why -G0. They cite a frame pointer (`move $fp,$sp`) in overlay functions as the evidence for -O0.

Sony libraries (psyq_sdk.md, fetch summary): most libraries are PSY-Q 3.7; the sound libraries LIBSND and LIBSPU are 3.3 "with 2 newer pieces"; LIBPAD is 4.2, added for the Dual Shock controller. 687 Sony functions were named automatically with a script using the ghidra_psx_ldr signatures. Library code is "named and skipped". The main program is roughly 326 KB of Capcom code followed by 188 KB of Sony library code. One mislabel was found by hand (SpuRead versus SpuWrite), so signature matches need spot checks.

splat settings they needed (matching_guide.md, fetch summary): `ld_align_section_vram_end: False`, because splat's default 16-byte alignment "shifted all code by 8 bytes"; `subalign 4`; each executable has its own gp value; the main program's address range declared as the global range for overlays. Symbol-file comments must not contain a colon, because splat reads `key:value` as an attribute.

Matching quirks they list for this compiler (fetch summary, about 78 rules; the guide was cut off partway). The ones most likely to matter early:

At -O0, every local variable takes a stack slot in declaration order, and the compiler emits a real nop before a label or loop.

At -O0, `abs()` becomes a real function call; `x++` on memory, `x += 1` and `x = x + 1` can each compile differently; the left side of a comparison is loaded first.

At -O2, reusing one variable versus two changes register choice; wrapping code in `do { } while (0)` changes register priority; statement order changes instruction scheduling.

A fixed numeric address and a named symbol compile to different instruction pairs (lui and ori versus lui and addiu), so each access must be written the way Capcom wrote it.

ASPSX 2.56 behaviour: two nops after mflo, and every division expanded with zero and overflow checks ending in break 6 and break 7.

Main-program jump tables are 4-byte aligned; overlay jump tables needed an alignment fix from `.align 3` to `.align 2`.

Stale object files can make a broken file look matched, so delete objects before rebuilding.


## 8. RE1 file format and PC reverse-engineering pointers

reevengi-tools wiki by pmandin. https://github.com/pmandin/reevengi-tools/wiki/Resident-Evil-1-file-formats . An index of 26 RE1 file types with detail pages for .RDT (room description), .EMD (enemy and player 3D model), .EMW, .BSS (PlayStation background and mask images), .DOR (door animation), .PAK (PC backgrounds), .PTC, .TIM, .TMD and .VB. Several types are marked "Unknown" (.HED, .HSB, .STF, .ESP, .DAT, .BIN). The RDT page documents a header with object counts and 19 offsets, partly marked unknown. I found no page there for the room script bytecode.

ThePerfectVale docs (see section 6). File names in its config folder suggest it documents room scripts, the RDT camera and model records, the enemy work areas and a RAM map (for example scd_event, rdt_camera, re1_ram_map.md). For the Dual Shock version, so addresses will differ from ours. GUESS: the structures will mostly carry over.

Classic REbirth. https://classicrebirth.com/ . Patches for the PC ports of RE1, RE2, RE3 and Dino Crisis. The site offers downloads only; no source code or format documentation was found on the pages read.

ecruells/resident-evil-pc-decomp (section 6): the nearest thing to open source for RE1 game logic. GPL-3.0.

Bio2ScriptViewer by samuelyuan. https://github.com/samuelyuan/Bio2ScriptViewer . Documents RE2 room scripts. RE2 only; the RE1 script format may differ.

The Cutting Room Floor page for the PlayStation game. https://tcrf.net/Resident_Evil_(PlayStation) . Build dates and unused content; background, not formats.


## 9. What this means for RE1

### Phase 2, splat round trip

Recommendation: before writing any config, list the files on our disc and check whether it has the same structure as the Dual Shock disc, namely one main program plus separate overlay executables for logo, title, each stage and so on. Evidence: ThePerfectVale reports 12 overlay EXEs in PSXUSA/PROG2 for SLUS-00747. GUESS: SLUS-00551 has a similar set. This decides how many splat configs we need.

Recommendation: one splat yaml per executable, each linked separately, with the main program's symbol file listed in every overlay's `symbol_addrs_path` and `global_vram_start` and `global_vram_end` set. Evidence: all three reference projects do exactly this.

Recommendation: starting options to try, all taken from the reference configs: `platform: psx`, `compiler: GCC`, `find_file_boundaries: False`, `use_legacy_include_asm: False`, `asm_jtbl_label_macro: jlabel`, `subalign: 4`, segment `align: 4`, a `header` segment at 0x0 and code at 0x800. Decide `section_order` by looking at our binary, since the three projects differ. Leave `gp_value` out unless we find gp-relative code.

Recommendation: be ready to set `ld_align_section_vram_end: False`. Evidence: the Dual Shock project reports splat's default alignment shifted code by 8 bytes. This is a fetch-tool report and must be confirmed against splat's own documentation for our pinned version.

Recommendation: do the first round trip with everything as assembly and no C at all, and prove it with a checksum file kept in the repo, in the style of SH/configs/USA/checksum.sha, plus the sha1 field in each yaml. Make the default build target depend on the check, as Silent Hill does.

Recommendation: copy the data-hygiene pattern from Soul Reaver: a game folder whose own .gitignore is `*` and `!.gitignore`, plus root ignores for asm, build, expected, linkers, objdiff.json and ctx.c.

Recommendation: treat the Sony library region as named assembly segments, as Soul Reaver and the Dual Shock project do. It needs no Sony files in the repo. Do not link original Sony objects (Silent Hill's way) because that means committing Sony binaries. Do not copy SOTN's library C without an owner decision on its AGPL licence.

Recommendation: identify library functions with the lab313ru signature data (the Ghidra PSX loader or psx_psyq_signatures), then spot-check near-identical functions by hand. Evidence: Silent Hill's config cites that database; the Dual Shock project reports one wrong automatic label.

Warning, and an owner decision later: expect bytes in the original that no compiler or GNU linker output can reproduce, namely psylink padding garbage and the ordering of uninitialised globals. Silent Hill and SOTN patch such bytes into the built file from a table (postbuild.py, dirt_patcher.py). Under our rules that could look like loosening a check, so it should be discussed and recorded before we ever need it. The alternative both projects mention is keeping those bytes as raw data segments in the splat config.

Recommendation: pick one binutils prefix and keep it. Assembler flags common to all three projects are `-march=r3000 -mtune=r3000 -no-pad-sections`, and linker flags `-nostdlib --no-check-sections`.

### Phase 3, compiler identification

Recommendation: try GCC 2.6.3 PSX first, at -O2 with -G0 for the main program. Evidence: two separate projects report it for the Dual Shock revision of this same game, one of them with a 15, 13, 4 test result against 2.7.2 and 2.8.1; SOTN, another 1997 title, also uses 2.6.3. This is strong evidence but for a different build, so for SLUS-00551 it remains a GUESS until our own test functions match.

Recommendation: second choice GCC 2.7.2 PSX, then 2.6.0 and 2.5.7. GCC 2.8.x is unlikely for an August 1997 build. That last point is from my memory that GCC 2.8.0 was released in early 1998; it is unverified.

Recommendation: check the overlays separately and expect -O0 there. The quick test is whether overlay functions set up a frame pointer (`move $fp,$sp`) and store every local on the stack. Evidence: both Dual Shock projects report -O0 overlays. If true this is good news, since -O0 code is far easier to match.

Recommendation: settle -G by inspection before compiling anything. Search the disassembly for gp-relative loads and stores. If there are none, use -G0. Evidence: "Capcom code never uses $gp" in the Dual Shock notes; the three reference projects show how different this is per game.

Recommendation: for the assembler version, start maspsx at `--aspsx-version=2.56` with `--expand-div`, then compare two visible behaviours against our binary: the nops after mflo and mfhi, and the expanded division checks with break 6 and break 7. GUESS: our 1997 build may have used an older assembler than the 1998 Dual Shock build. The fallbacks are 2.34 (PSY-Q 3.5) and 2.21 (PSY-Q 3.3), using SOTN's version mapping in gen.py.

Recommendation: copy the identification method. Pick about 15 small, self-contained functions from the main program and a few from one overlay, write the C once, and compile it under each candidate compiler. Record the score per compiler in docs/KNOWLEDGE.md and docs/DECISIONS.md. This satisfies our rule about evidence before compiler settings.

Recommendation: expect exceptions. All three reference projects have files that need a different optimisation level, a different -G, different char signedness, or a different assembler version. Our rule 6 already requires evidence for each one; the SOTN `//!` header comment is a tidy way to record such overrides in the source file itself.

GUESS: our Sony libraries are mostly PSY-Q 3.x and do not include the 4.2 LIBPAD, since that was added for the Dual Shock controller. Check with the signature tool rather than assume.

### Licence and conduct

Neither Dual Shock repo has a licence, which means all rights reserved. We must not copy their C, symbol files or scripts. Reading their documentation to learn techniques is within our rules.

Owner decision needed: how far to use those repos at all. Their matched C for a near-identical binary could shortcut most of our work, and reading it closely blurs the line between learning a technique and copying. This should be decided and written in docs/DECISIONS.md before phase 4.


## 10. Uncertainties and things not done

The decomp.me preset list could not be read (HTTP 403).

All section 6 and 7 content is from fetch-tool summaries. The matching guide was read only about two thirds through; its sections on compiler bugs and bss ordering were not reached.

I did not read the Silent Hill or SOTN wikis beyond one SOTN page, so a compiler-identification note may exist there that I missed.

None of the three reference repos explains in its files how its compiler version was chosen.

Official progress percentages for the three projects were not retrieved; only INCLUDE_ASM line counts were made.

I did not check whether the two Dual Shock repos actually build or match. Their claims are their own.

GitHub searches covered names and descriptions, first result page only.
