# RE1 Director's Cut (US, PS1) decomp - toolchain install research

Date of research: 2026-11-30. Research only; nothing was installed and no tool was run.

How this was gathered: every item below was read today from the upstream page named under "Source". The pages were read through a web-fetch tool that summarises page text, so in a few places the tool paraphrased instead of quoting. Command lines shown here are the ones the tool returned as quoted from the page. RULE FOR SETUP DAY: re-open the source URL and copy the command from the page itself before running it. Anything I could not confirm from an upstream page is labelled UNCERTAIN or NOT FOUND. Nothing here is filled in from memory.

Version numbers are "latest as of 2026-11-30". Tools with no releases are pinned by commit hash.


## 1. WSL and the default Ubuntu release

Version: WSL itself is versioned separately (check with `wsl --version` after install). I did not look up the current WSL release number; NOT CHECKED.

Prerequisite (Microsoft Learn): "You must be running Windows 10 version 2004 and higher (Build 19041 and higher) or Windows 11". This machine is Windows 11 Home, which satisfies that. The page does not mention any Home-edition restriction.

Install command (Microsoft Learn): open PowerShell as administrator, run `wsl --install`, then restart the machine. The page says this "will enable the features necessary to run WSL and install the Ubuntu distribution of Linux". New installs are WSL 2 by default.

Which Ubuntu: Microsoft Learn only says "Ubuntu", with no release number. The release is defined in Microsoft's distribution manifest in the microsoft/WSL GitHub repo. As read today, the manifest's default is "Ubuntu", and the entry "Ubuntu" points to the file ubuntu-26.04.1-wsl-amd64.wsl, the same file as "Ubuntu-26.04" (Ubuntu 26.04 LTS). Other entries offered: Ubuntu-24.04 (24.04.5), Ubuntu-22.04 (22.04.5), Ubuntu-20.04 (20.04.6).

So a bare `wsl --install` today gives Ubuntu 26.04.1 LTS. To pin a specific release instead, the documented form is `wsl --install -d <DistroName>` (for example Ubuntu-24.04); `wsl --list --online` lists valid names. Note: the manifest can change at any time, so confirm with `wsl --list --online` on setup day.

DECISION NEEDED (see section 13): 26.04 versus 24.04. sotn-decomp tests against 24.04; 26.04 ships much newer Python and binutils.

Self-check commands (Microsoft Learn): `wsl --version`, `wsl --status`, `wsl --list --verbose` (also `wsl -l -v`).

Other documented options: `--no-launch`, `--web-download`, `--no-distribution`, `--location`. Troubleshooting note on the page: `wsl --install` only works this way if WSL is not installed at all; if it prints help text, use `wsl --list --online` then `wsl --install -d <DistroName>`.

Sources:
https://learn.microsoft.com/en-us/windows/wsl/install (ms.date 2025-06-09, updated 2026-06-02)
https://learn.microsoft.com/en-us/windows/wsl/basic-commands (ms.date 2025-12-01, updated 2026-06-02)
https://raw.githubusercontent.com/microsoft/WSL/master/distributions/DistributionInfo.json


## 2. mkpsxiso and dumpsxiso (Lameguy64/mkpsxiso)

Version: v2.30, published 2026-07-06T10:41:47Z (GitHub API). Marked Latest. Both tools ship in the same package.

Install option A, prebuilt (README points to the Releases page, "built by github CI"). Linux assets for v2.30: mkpsxiso-2.30-Linux.deb, mkpsxiso-2.30-Linux.rpm, mkpsxiso-2.30-Linux.zip. Download URL pattern: https://github.com/Lameguy64/mkpsxiso/releases/download/v2.30/mkpsxiso-2.30-Linux.deb
The README does not give a command for installing the .deb. NOT DOCUMENTED upstream (the standard Ubuntu way would be apt/dpkg, but that is not from their docs). No checksums are published on the release as far as I could see; UNCERTAIN.

Install option B, build from source (README "Compiling"):
git clone --recurse-submodules https://github.com/Lameguy64/mkpsxiso.git
cd mkpsxiso
cmake --preset release
cmake --build --preset release
Optional install: `cmake --install ./build` (default /usr/local/bin on Linux, needs admin rights; `--install-prefix` on the first cmake command changes it). To pin, check out tag v2.30 after cloning (the checkout step is not in the README; it is implied by pinning).

Prerequisites (README): the `git`, `cmake` and `build-essential` packages. No minimum CMake version is stated in the README. Warning from README: downloading the repo ZIP leaves submodule folders empty; clone with --recurse-submodules.

Self-check: `mkpsxiso -h` or `mkpsxiso --help` ("Show help text") is documented in the wiki. For dumpsxiso the wiki has NO usage section; its options are only listed in the README changelog (-x output dir, -s XML name, -pt/--path-table, --lba, --raw, --force, --noxml, --quiet). A dumpsxiso help flag is NOT DOCUMENTED; UNCERTAIN whether `dumpsxiso -h` works.

Usage as seen in the Silent Hill decomp Makefile (summary by the fetch tool, not verbatim): dumpsxiso extracts rom/image/<name>.bin into rom/<version> and writes a layout XML; mkpsxiso rebuilds with `-y -q`.

Sources:
https://github.com/Lameguy64/mkpsxiso (README)
https://api.github.com/repos/Lameguy64/mkpsxiso/releases/latest
https://github.com/Lameguy64/mkpsxiso/wiki/MKPSXISO-Documentation


## 3. splat (ethteck/splat, PyPI splat64) with spimdisasm

splat64 version: 0.50.1, uploaded to PyPI 2026-10-10T13:03:49Z. The GitHub repo has no GitHub "releases"; PyPI is the release channel.

Install command (README and PyPI, same text): `python3 -m pip install -U splat64[mips]`
For a requirements file the README gives: `splat64[mips]>=0.50.1,<1.0.0`. For our pinning rule the exact form would be `splat64[mips]==0.50.1` (that exact-pin form is what the Silent Hill decomp uses).

Prerequisites: Python >=3.9. Core dependencies are pinned by splat itself (PyYAML 6.0.3, pylibyaml 0.1.0, tqdm 4.67.1, intervaltree 3.1.0, colorama 0.4.6). The `mips` extra is "Required when using the N64, PSX, PS2 or PSP platforms" and pulls spimdisasm>=1.42.1,<2.0.0, rabbitizer>=1.12.0,<2.0.0, pygfxd>=1.0.5, n64img>=0.3.3, crunch64>=0.5.1,<1.0.0.

spimdisasm version: 1.42.5, uploaded to PyPI 2026-11-30T11:54:47Z - that is TODAY, a few hours before this research. It requires Python >=3.9 and rabbitizer>=1.14.0,<2.0.0. Install command from its README: `python3 -m pip install -U spimdisasm`. CAUTION: because the mips extra only sets a range, an unpinned install today would pull this hours-old 1.42.5. The Silent Hill decomp pins spimdisasm==1.42.4 next to splat64[mips]==0.50.1. Recommend pinning spimdisasm explicitly (and rabbitizer) in our requirements file rather than letting the range float.

Usage / self-check (splat wiki Quickstart): `python3 -m splat create_config <rom>` and `python3 -m splat split <yaml>`. pyproject.toml also defines a console script named `splat`. A `--help` or `--version` flag for splat is NOT shown on the pages I read; UNCERTAIN. For spimdisasm the README documents `spimdisasm --help` and `spimdisasm disasmdis --help`.

Caveats: the Quickstart is written for N64 and assumes Ubuntu 20.04; it has no PSX-specific steps. Its `sudo apt update && sudo apt install -y python3 python3-pip` line is for the case where python3 is missing.

Sources:
https://github.com/ethteck/splat (README)
https://pypi.org/project/splat64/ and https://pypi.org/pypi/splat64/0.50.1/json
https://raw.githubusercontent.com/ethteck/splat/main/pyproject.toml
https://github.com/ethteck/splat/wiki/Quickstart
https://github.com/Decompollaborate/spimdisasm (README)
https://pypi.org/pypi/spimdisasm/1.42.5/json


## 4. GNU binutils for MIPS

Ubuntu packages (packages.ubuntu.com, all in the "universe" component):
binutils-mips-linux-gnu: jammy 22.04 = 2.38-1ubuntu1cross2; noble 24.04 = 2.42-2ubuntu1cross5; resolute 26.04 = 2.45.90.20260125-1ubuntu1cross1.
binutils-mipsel-linux-gnu on resolute 26.04 = 2.45.90.20260125-1ubuntu1cross1 (depends on binutils-common, libc6, libjansson4, libsframe3, libzstd1, zlib1g).
Note: the 26.04 version string 2.45.90.20260125 looks like a pre-release snapshot of binutils 2.46, not a final release. I only read the release pocket; an -updates pocket may carry something newer. UNCERTAIN.

Which one the reference projects use (they differ):
Silent Hill decomp uses the big-endian-named package: `binutils-mips-linux-gnu` plus `cpp-mips-linux-gnu`, prefix mips-linux-gnu-, and passes little-endian flags to as/ld.
sotn-decomp uses `binutils-mipsel-linux-gnu` plus `gcc-mipsel-linux-gnu`, prefix mipsel-linux-gnu-.
maspsx by default runs `mipsel-linux-gnu-as`; its `--gnu-as-path` flag points it at another assembler such as mips-linux-gnu-as.

Install command: neither Ubuntu's package page nor binutils upstream gives a command; the project docs do. Silent Hill wiki: `sudo apt update && sudo apt install git build-essential binutils-mips-linux-gnu cpp-mips-linux-gnu python3 python3-venv bchunk p7zip-full`. sotn-decomp wiki: `sudo apt-get install -y $(cat tools/requirements-debian.txt)` where that file lists binutils-mipsel-linux-gnu and gcc-mipsel-linux-gnu among others.

Pinning: apt installs whatever the Ubuntu release carries, so the pin is "Ubuntu release + package version string". Record the output of the version check at install time. An explicit apt version pin (package=version) is possible but is not from any of these docs.

Self-check: NOT DOCUMENTED on the pages read. (GNU tools conventionally answer `--version`, e.g. mipsel-linux-gnu-as --version; treat as unverified until run.)

Sources:
https://packages.ubuntu.com/search?keywords=binutils-mips-linux-gnu&searchon=names&suite=all&section=all
https://packages.ubuntu.com/resolute/binutils-mipsel-linux-gnu
https://github.com/Vatuu/silent-hill-decomp/wiki/Setup
https://raw.githubusercontent.com/Xeeynamo/sotn-decomp/master/tools/requirements-debian.txt


## 5. GCC 2.x PSY-Q-era compilers - candidate sources

Which compiler RE1 Director's Cut was built with is NOT known from this research; it has to be determined in phase 2/3 (by matching test functions). Candidates and how projects fetch them:

Candidate A, decompals/old-gcc. "Downloads, patches and builds old versions of GCC." Latest release: tag 0.17, published 2026-05-13T12:25:14Z. All builds target mipsel. Prebuilt assets (25) include PSX-patched builds: gcc-2.5.7-psx.tar.gz, gcc-2.6.0-psx.tar.gz, gcc-2.6.3-psx.tar.gz, gcc-2.7.2-psx.tar.gz, gcc-2.8.0-psx.tar.gz, gcc-2.8.1-psx.tar.gz, gcc-2.91.66-psx.tar.gz, gcc-2.95.2-psx.tar.gz, plus gcc-2.7.2-cdk.tar.gz and plain (non-psx) builds of 2.5.7 through 2.95.2. README: "use one of the prebuild binaries available from the" Releases page, or build with `VERSION=2.7.2.2 make` (uses per-version Dockerfiles, so building needs Docker). The README does not explain what the "-psx" patches change or which PSY-Q SDK release each corresponds to; NOT DOCUMENTED there. Download URL pattern would be https://github.com/decompals/old-gcc/releases/download/0.17/<asset> (pattern inferred from GitHub convention, confirm on the release page).

Candidate B, sotn-decomp's own toolchain release. Makefile rule: `wget -O $@ https://github.com/Xeeynamo/sotn-decomp/releases/download/cc1-psx-26/$*.tar.gz`. Release "Toolchain for PSX, PSP, Saturn", published 2023-04-05; asset cc1-psx-26.tar.gz is described as GCC 2.6.3 with minor PS1 patches, built from a decompals/old-gcc commit.

Candidate C, compilers committed in the project repo. Silent Hill decomp has directories tools/gcc-2.8.1-psx and tools/gcc-2.7.2-cdk in its repo (directories, not submodules). How they were originally obtained is NOT stated on the pages read; the names match old-gcc assets.

Candidate D, decomp.me's compiler packages. Mentioned in the sotn release notes ("decompme packages") as a source for other compilers. I did not research that repo; NOT CHECKED.

How they are used: only cc1 is taken from the old GCC. The pipeline (from sotn-decomp's build generator) is system `cpp` -> old `cc1` -> maspsx -> modern GNU `as`. Self-check for cc1: NOT DOCUMENTED.

Sources:
https://github.com/decompals/old-gcc
https://api.github.com/repos/decompals/old-gcc/releases/latest
https://raw.githubusercontent.com/Xeeynamo/sotn-decomp/master/Makefile
https://api.github.com/repos/Xeeynamo/sotn-decomp/releases/tags/cc1-psx-26
https://api.github.com/repos/Vatuu/silent-hill-decomp/contents/tools


## 6. maspsx (mkst/maspsx)

Version: no releases or tags. Pin by commit. Latest commit on master: 2ef6e9cdd32a08d63955bd1982cb07d2c9e912fc, dated 2026-11-27 06:21:48 UTC ("aspsx: Fix byte-swapped disassembly in test fixtures (#163)").

What it is (README): "The goal of maspsx is to facilitate the replacement of the combination of ASPSX.EXE + psyq-obj-parser when attempting to generate byte-perfect ELF objects."

Install: the README has NO install section and states no Python version. Reference projects add it as a git submodule (Silent Hill: tools/maspsx -> https://github.com/mkst/maspsx.git) and run `python3 tools/maspsx/maspsx.py`. For us: git clone, then check out the pinned commit. Dependencies: NOT DOCUMENTED (the latest commit message mentions spimdisasm in test fixtures only).

Documented flags: `--aspsx-version` (experimental, e.g. --aspsx-version=2.78), `--run-assembler` (runs mipsel-linux-gnu-as; default is output to stdout), `--passthrough`, `--gnu-as-path`, `--dont-force-G0`, `--expand-div`, `--macro-inc`, `--use-comm-section`, `--use-comm-for-lcomm`, `--max-comm-alignment` (default 16), `-G` (experimental; pass as one argument like -G8, not "-G 8"). Tip from README: pass `-gcoff` to gcc to get line numbers for asm-differ. ASPSX version columns covered in its "Known Differences" table: 1.05/1.07, 2.05/2.08, 2.21, 2.30/2.34, 2.56, 2.67, 2.77/2.79, 2.81/2.86. The README does not map ASPSX versions to PSY-Q SDK releases.

Self-check: a help command is NOT DOCUMENTED in the README. UNCERTAIN.

Sources:
https://github.com/mkst/maspsx and https://raw.githubusercontent.com/mkst/maspsx/master/README.md
https://api.github.com/repos/mkst/maspsx/commits?per_page=1


## 7. m2c (matt-kempster/m2c)

Version: no releases. Pin by commit. Latest commit on master: c632946b8cfbe8fce442b522dba92dfa72f1f317, dated 2026-10-22T21:54:00Z ("Don't crash decompiling functions declared as data").

Install (README "Installation as Python Package"): add to requirements.txt: `m2c @ git+https://github.com/matt-kempster/m2c.git`, or pinned: `m2c @ git+https://github.com/matt-kempster/m2c.git@[YOUR REF HERE]`. Alternative used by sotn-decomp and Silent Hill: git submodule under tools/m2c and run `python3 m2c.py`. sotn's Makefile additionally runs `pip install --upgrade pycparser` for it, and its requirements pin `pycparser<3`.

Prerequisites: the README states no Python version. Optional: graphviz (pip package plus `sudo apt install graphviz`) for visualisation only.

Usage (README): `python3 m2c.py [options] [-t <target>] [--context <context file>] [-f <function name>] <asmfile>...` or, when installed as a package, `m2c [options] ...`. Targets are platform-compiler-language; platforms include `mipsel` ("MIPS (with O32 ABI, little endian)"), compilers include `gcc`, languages `c` and `c++`. The only literal example on the page is `--target mips-ido-c`; the PS1 form `mipsel-gcc-c` follows the stated pattern but is not shown literally. UNCERTAIN until run.

Self-check: "Run with --help to see which options are available."

Sources:
https://github.com/matt-kempster/m2c and https://raw.githubusercontent.com/matt-kempster/m2c/master/README.md
https://api.github.com/repos/matt-kempster/m2c/commits?per_page=1


## 8. asm-differ and objdiff

asm-differ (simonlindholm/asm-differ). No releases; pin by commit. Latest commit: 0dd09af8f8008f1f880327cf0aca3b26d2562ea2, dated 2026-09-06T17:37:56Z.
Install (README): dependencies via `python3 -m pip install --user colorama watchdog levenshtein cxxfilt`; optional `python3 -m pip install argcomplete`. Or as a package: `pip install 'asm-differ @ git+https://github.com/simonlindholm/asm-differ.git'` and then run `asm-differ` instead of diff.py.
Prerequisites: the README says both "Python >= 3.6" and "The targeted Python version is 3.7" - two statements on the same page; either way far below what Ubuntu ships. Needs a `diff_settings.py` in the project directory (example in the repo) and the cross objdump from binutils.
Usage: `/path/to/diff.py [flags] (function|rom addr)`; recommended flags `-mwo`. Self-check: "See --help for more details."
Note: the `--user` pip form will be refused on current Ubuntu (see section 11); install inside the project venv instead.

objdiff (encounter/objdiff). Version: v3.8.3, published 2026-10-19T20:29:18Z. Supports "MIPS (N64, PS1, PS2, PSP)".
Install (README): prebuilt binaries from the Releases page. Linux assets: objdiff-linux-x86_64 (GUI), objdiff-cli-linux-x86_64 (CLI). "For Linux and macOS, run chmod +x objdiff-* to make the binary executable." Windows asset objdiff-windows-x86_64.exe also exists (the GUI could run natively on Windows instead of through WSL; README has no WSL-specific notes, so GUI-under-WSL behaviour is UNCERTAIN). Build from source alternative: `cargo install --locked --git https://github.com/encounter/objdiff.git objdiff-gui objdiff-cli` (needs Rust; installs to ~/.cargo/bin as objdiff and objdiff-cli).
Configuration: objdiff.json in the project root (custom_make, custom_args, build_target, build_base, watch_patterns, units with name/target_path/base_path).
Self-check: CLI syntax and a help/version flag are NOT shown in the README. UNCERTAIN.

Sources:
https://github.com/simonlindholm/asm-differ
https://api.github.com/repos/simonlindholm/asm-differ/commits?per_page=1
https://github.com/encounter/objdiff
https://api.github.com/repos/encounter/objdiff/releases/latest


## 9. decomp-permuter (simonlindholm/decomp-permuter)

Version: no releases; pin by commit. Latest commit: 860b6d95b5350c2677c89b0c195c7bf3bb6bad0b, dated 2026-11-10T08:58:34Z ("Fix mypy"). For reference, sotn-decomp pins its submodule to commit b44b0622269fb4bff29e79fbbad26b9f47beda79 (an older commit; reason not stated).

Install (README, Linux): `python3 -m pip install pynacl toml Levenshtein` ("also dataclasses if on Python 3.6 or below"). pynacl is only for permuter@home; Levenshtein only for the optional Levenshtein diff algorithm. Obtained by git clone or submodule.

Usage: `./permuter.py directory/`; `-h` lists flags; `-j` for multi-threaded. `./import.py <path/to/file.c> <path/to/file.s>` imports a function when the project Makefile is set up for it. For Ninja projects add permuter_settings.toml with `build_system = "ninja"`. README says it "supports MIPS (compiled by IDO, possibly GCC), PowerPC, and ARM32 assembly" - note the "possibly GCC" wording; PS1 GCC use works in sotn/Silent Hill but is not promised upstream.

Self-check: `./permuter.py -h`.

Sources:
https://github.com/simonlindholm/decomp-permuter
https://api.github.com/repos/simonlindholm/decomp-permuter/commits?per_page=1
https://raw.githubusercontent.com/Xeeynamo/sotn-decomp/master/.gitmodules


## 10. Ghidra plus PS1 loader (lab313ru/ghidra_psx_ldr), headless mode

Ghidra version: 12.2, tag Ghidra_12.2_build, published 2026-10-22T08:31:12Z. Asset: ghidra_12.2_PUBLIC_20261016.zip. SHA-256 from the release notes: 2c2cd776db3c1f6a097ba418922378ac3649cadd5e844a6f5f088ae628a7be67. URL: https://github.com/NationalSecurityAgency/ghidra/releases/download/Ghidra_12.2_build/ghidra_12.2_PUBLIC_20261016.zip

Install (repo README "Install"): install JDK 25 64-bit (README links Adoptium Temurin); download the release file (not the "Source Code" files); extract it ("Do not extract on top of an existing installation"); launch with `./ghidraRun` (ghidraRun.bat on Windows), or PyGhidra with `./support/pyghidraRun`.

Prerequisites (GettingStarted.md): "Java 25 64-bit Runtime and Development Kit (JDK)"; Python3 3.9 to 3.15 for PyGhidra (debugger support 3.7 to 3.14); OS Windows 10 build 1809+, Linux, macOS 10.13+. On Ubuntu 26.04, the default-jdk package (2:1.25-77) depends on openjdk-25-jdk, so apt can supply JDK 25 there. On Ubuntu 24.04 I did not check whether JDK 25 is packaged; NOT CHECKED. Ghidra is a GUI Java program and can equally be installed on Windows itself rather than in WSL; that is a placement decision, not a docs question.

Extensions (GettingStarted.md): GUI: File -> Install Extensions, tick the box, restart Ghidra. Manual: "extract the desired Ghidra extension archive file(s) to the <GhidraInstallDir>/Ghidra/Extensions directory".

ghidra_psx_ldr version: release 2026.11.29, published 2026-11-29T22:24:02Z (yesterday). Assets are one zip per supported Ghidra version, named like ghidra_12.2_PUBLIC_20261129_ghidra_psx_ldr.zip; this release covers Ghidra 12.0, 12.0.1 to 12.0.4, 12.1, 12.1.2 to 12.1.4 and 12.2. Release note: identical to the previous release except that the 12.0 to 12.1.4 builds were re-added. Earlier release 2026.11.08 was the first with Ghidra 12.2 support. Ghidra 11 builds are only on the older 2026.01.04 release.
Compatibility rule: the README makes no general statement, but the per-version asset names show the extension zip must match the exact Ghidra version. So pin them as a pair: Ghidra 12.2 with ghidra_12.2_PUBLIC_20261129_ghidra_psx_ldr.zip.
Install (loader README): "Open Ghidra, go to File -> Install Extensions... and select the .zip file".
Other README notes: overlays are covered by a video tutorial (https://youtu.be/fpijiL1x3Pc); PsyQ library signatures are selected by creating an empty file named PSYQ_LIBNAME_XXX where XXX is the PSYQ version number.

Headless mode: launcher is `<GhidraInstallDir>/support/analyzeHeadless` (analyzeHeadless.bat on Windows). Full reference ships inside the install at `<GhidraInstallDir>/support/analyzeHeadlessREADME.html` (GettingStarted.md points there). Synopsis begins `analyzeHeadless [<project_location> <project_name>[/<folder_path>]] | ...` and the options include -import, -process, -preScript, -postScript, -scriptPath, -propertiesPath, -scriptlog, -log, -overwrite, -recursive, -readOnly, -deleteProject, -noanalysis, -processor, -cspec, -analysisTimeoutPerFile, -loader, -max-cpu, -librarySearchPaths. I could not get the full synopsis text verbatim (the fetch tool truncated it), and the help page has no worked example. Read the README file in the installed copy before writing headless commands. Whether the PSX loader is picked automatically in headless mode or needs `-loader <name>`, and what its loader name and options are, is NOT DOCUMENTED on the pages read; UNCERTAIN.

Self-check: no version/help command is documented for the GUI launcher; for headless, running analyzeHeadless with no arguments printing usage is conventional but UNVERIFIED.

Sources:
https://github.com/NationalSecurityAgency/ghidra (README)
https://api.github.com/repos/NationalSecurityAgency/ghidra/releases/latest
https://raw.githubusercontent.com/NationalSecurityAgency/ghidra/master/GhidraDocs/GettingStarted.md
https://raw.githubusercontent.com/NationalSecurityAgency/ghidra/master/Ghidra/Features/Base/src/main/help/help/topics/HeadlessAnalyzer/HeadlessAnalyzer.htm
https://github.com/lab313ru/ghidra_psx_ldr
https://api.github.com/repos/lab313ru/ghidra_psx_ldr/releases?per_page=5
https://packages.ubuntu.com/resolute/default-jdk


## 11. Python 3 and git on default Ubuntu

Ubuntu 26.04 LTS (resolute), the current `wsl --install` default: python3 package 3.14.3-0ubuntu2 (depends on python3.14); git 1:2.53.0-1ubuntu1.1 on amd64 (security update), in "main". Whether the WSL image has git preinstalled or only available via apt was NOT CHECKED; verify with `git --version` after install.

Ubuntu 24.04: I did not read its python3/git package pages today. sotn-decomp's wiki says to have Python at least 3.12 on 24.04. Exact 24.04 versions NOT CHECKED.

Important consequence, pip and virtual environments: Debian/Ubuntu mark the system Python as externally managed; per the Python packaging spec, pip run outside a virtual environment then exits with an error, and the recommended approach is a virtual environment (or pipx). So the upstream one-liners `python3 -m pip install -U splat64[mips]` and `pip install --user ...` will be refused on the system Python. Both reference projects use a venv: Silent Hill wiki gives `python3 -m venv .venv`, `source .venv/bin/activate`, `python3 -m pip install -r requirements.txt`, and installs the `python3-venv` apt package first. I did not confirm from an Ubuntu page that 26.04 specifically enforces this; it is the documented behaviour of the spec and both projects work this way. Treat as "expected, confirm on first pip run".

Compatibility risk with Python 3.14: all the Python tools state only minimums (>=3.9 or lower). None of the pages read states that 3.14 is tested. Packages with compiled parts (rabbitizer, crunch64, pygfxd, python-Levenshtein, pynacl) need wheels for 3.14 or a compiler to build them. UNCERTAIN; this is the main technical argument for considering Ubuntu 24.04 (Python 3.12), which is what sotn-decomp's CI uses.

Sources:
https://packages.ubuntu.com/resolute/python3
https://packages.ubuntu.com/resolute/git
https://packaging.python.org/en/latest/specifications/externally-managed-environments/
https://github.com/Vatuu/silent-hill-decomp/wiki/Setup
https://github.com/Xeeynamo/sotn-decomp/wiki/Build


## 12. Pointers: how sotn-decomp and the Silent Hill decomp set up their PS1 toolchain

sotn-decomp (Xeeynamo/sotn-decomp):
Build guide: https://github.com/Xeeynamo/sotn-decomp/wiki/Build - "These instructions assume you are running Ubuntu 24.04 LTS, which is what we are testing against in our CI." WSL lines given there: `wsl --install Ubuntu-24.04` and `wsl --set-default-version 2`.
Apt package list: https://raw.githubusercontent.com/Xeeynamo/sotn-decomp/master/tools/requirements-debian.txt (bchunk, binutils-mipsel-linux-gnu, gcc-mipsel-linux-gnu, cpp, make, ninja-build, p7zip-full, python3-pip, python3-venv, rustup, and others). Also needs Go (snap) and Rust for its own tools.
Python pins: https://raw.githubusercontent.com/Xeeynamo/sotn-decomp/master/tools/requirements-python.txt - splat64==0.34.1, spimdisasm==1.35.0, rabbitizer==1.13.0, n64img==0.3.3, pycparser<3. Note these are much older than current (0.50.1 / 1.42.5).
Compiler: bin/cc1-psx-26 = GCC 2.6.3 with PS1 patches, downloaded from the project's own release https://github.com/Xeeynamo/sotn-decomp/releases/tag/cc1-psx-26.
Pipeline and flags: https://raw.githubusercontent.com/Xeeynamo/sotn-decomp/master/tools/builds/gen.py - cpp | sotn_str | cc1-psx-26 | cmaspsx | mipsel-linux-gnu-as. cc1 flags as reported: -G0 -w -funsigned-char -fpeephole -ffunction-cse -fpcc-struct-return -fcommon -fverbose-asm -msoft-float -g -quiet -mcpu=3000 -fgnu-linker -mgas -gcoff, default -O2. The maspsx step is `bin/cmaspsx <aspsx version>` with 2.34 by default and 2.21 for files marked PSYQ=3.3 (cmaspsx appears to be their own maspsx variant, not mkst/maspsx.py; UNCERTAIN what it is exactly). as flags: -march=r3000 -mtune=r3000 -no-pad-sections -O1 -G0. Splat is run as `.venv/bin/splat split`.
Disc handling: their own Go tool sotn-disk, not mkpsxiso. Submodules: https://raw.githubusercontent.com/Xeeynamo/sotn-decomp/master/.gitmodules (asm-differ, m2c, decomp-permuter pinned, others).
Dockerfile (base ubuntu:noble): https://raw.githubusercontent.com/Xeeynamo/sotn-decomp/master/Dockerfile

Silent Hill decomp (Vatuu/silent-hill-decomp; the wiki also appears under shdecompilations/silent-hill-decomp):
Setup guide: https://github.com/Vatuu/silent-hill-decomp/wiki/Setup - Debian-based WSL2; apt line quoted in section 4; venv plus `pip install -r requirements.txt`; disc image at rom/image/SLUS-00707.bin with a stated SHA1; `make setup` then `make`; Ninja alternative via ninja_config.py.
Python pins: https://raw.githubusercontent.com/Vatuu/silent-hill-decomp/master/requirements.txt - splat64[mips]==0.50.1, spimdisasm==1.42.4 (current splat, one spimdisasm patch behind today's release).
Makefile: https://raw.githubusercontent.com/Vatuu/silent-hill-decomp/master/Makefile - as summarised by the fetch tool: main compiler tools/gcc-2.8.1-psx/cc1, tools/gcc-2.7.2-cdk/cc1 for libkpad only; maspsx run as python3 tools/maspsx/maspsx.py with --gnu-as-path mips-linux-gnu-as and --run-assembler, --aspsx-version 2.77 (2.67 for libkpad), --expand-div for two specific sources, --use-comm-section for some targets; -O2, -G8 for main and libkpad and -G0 for overlays, -mips1 -mcpu=3000; as flags -march=r3000 -mtune=r3000 -no-pad-sections; splat as `python3 -m splat split --disassemble-all`; tools/psxiso/dumpsxiso and tools/psxiso/mkpsxiso for the disc; tools/objdiff/objdiff. These are summaries, not verbatim; read the Makefile directly in phase 2/3.
Tools directory listing: https://api.github.com/repos/Vatuu/silent-hill-decomp/contents/tools - compilers, psxiso and objdiff are directories committed in the repo; asm-differ, decomp-permuter, m2c, maspsx are submodules (https://raw.githubusercontent.com/Vatuu/silent-hill-decomp/master/.gitmodules).
Dockerfile (base python:3.12-slim-bookworm, apt: make gcc binutils-mips-linux-gnu cpp-mips-linux-gnu bchunk p7zip-full): https://raw.githubusercontent.com/Vatuu/silent-hill-decomp/master/Dockerfile


## 13. Open items, disagreements and decisions for the owner

1. Ubuntu release. `wsl --install` now gives 26.04.1 LTS (Python 3.14.3, binutils 2.45.90 snapshot, JDK 25 in apt). sotn-decomp documents and CI-tests 24.04 (Python 3.12, binutils 2.42); Silent Hill's Docker image uses Debian bookworm with Python 3.12. None of the Python tools states it is tested on 3.14. Needs an owner decision before WSL setup; `wsl --install -d Ubuntu-24.04` is the documented way to choose.

2. spimdisasm 1.42.5 was published today (2026-11-30). An unpinned `splat64[mips]` install would pull it. Options: pin 1.42.5 (newest) or 1.42.4 (what Silent Hill pins with splat 0.50.1).

3. mips versus mipsel binutils package. Projects disagree (Silent Hill: binutils-mips-linux-gnu; sotn: binutils-mipsel-linux-gnu; maspsx default: mipsel-linux-gnu-as). Both work in practice for those projects; pick one and stay consistent with the maspsx --gnu-as-path setting.

4. Compiler for RE1 is unknown. Candidates are the old-gcc 0.17 "-psx" builds (2.5.7, 2.6.0, 2.6.3, 2.7.2, 2.8.0, 2.8.1, 2.91.66, 2.95.2). Which one, which ASPSX version, and which -G value are phase 2/3 questions.

5. Not documented upstream (must be verified by running, not assumed): help flags for dumpsxiso, maspsx, splat, objdiff-cli; install command for the mkpsxiso .deb; maspsx's Python version and dependencies; the PSX loader's headless loader name/options; m2c's literal `mipsel-gcc-c` target string; whether objdiff's Linux GUI runs under WSL.

6. Minor upstream inconsistency: asm-differ README says "Python >= 3.6" and also "targeted Python version is 3.7". old-gcc README lists "2.95.22" where the release asset is gcc-2.95.2 (likely a typo upstream).

7. Not checked today: current WSL release number; Ubuntu 24.04 python3/git/JDK package versions; decomp.me compiler packages; checksums for mkpsxiso/objdiff/old-gcc assets (only Ghidra publishes a SHA-256 in its release notes).

8. Fetch-tool caveat: several pages (maspsx README, Silent Hill Makefile and Dockerfile, sotn .gitmodules, Ghidra headless help) came back paraphrased, not verbatim. Flags and versions from those are reliable as pointers but must be re-read from the source before being copied into build files.
