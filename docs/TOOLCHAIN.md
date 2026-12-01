# Toolchain

Platform: Windows with WSL (Ubuntu). All build tools run inside WSL. Claude Code runs where it can reach the WSL project folder.

## Machine (recorded 2026-11-30, phase 0 step 1)

A Windows 11 PC with WSL 2 running Ubuntu 24.04. WSL was not installed at the start of phase 0.

## How tools get approved

1. A tool is used only if it is listed below as approved.
2. To add a tool: research it (see `docs/RESEARCH_FIRST.md`), explain to the owner what it does and why, and record the owner's decision in `docs/DECISIONS.md`.
3. Every approved tool has a pinned version recorded in the list below during phase 0. Upgrading a tool is a decision, recorded in `docs/DECISIONS.md`, followed by a full clean rebuild.
4. Installation commands come from each tool's own upstream documentation at the time of setup. Do not write install steps from memory.

## Approved tools

Approved by the owner on 2026-11-30. Versions are pinned during phase 0.

Each entry: the tool, what it is for, and its pinned version, recorded at setup.

- **dumpsxiso and mkpsxiso:** extract files from the disc image, and rebuild disc images. Version: record at setup.
- **splat, with spimdisasm:** split executables and overlays into assembly and data, and generate build files. Version: record at setup.
- **GNU binutils for MIPS:** assembler and linker for the round trip. Version: record at setup.
- **GCC 2.x builds matching PSY-Q era compilers:** the original-era compiler. The exact version is identified in phase 3. Version: record at setup.
- **maspsx:** reproduces the PSY-Q assembler's behavior so output matches. Version: record at setup.
- **m2c:** first-draft C from a function's assembly. Version: record at setup.
- **asm-differ and objdiff:** instruction-by-instruction comparison against the original. Version: record at setup.
- **decomp-permuter:** tries many small rewrites of a near-matching function. Version: record at setup.
- **Ghidra with a PS1 loader plugin:** exploring and naming code, run in headless mode through scripts where possible. Version: record at setup.
- **Python 3:** project scripts and tool runtimes. Version: record at setup.
- **git:** version control. Version: record at setup.

## WSL (installed 2026-11-30)

Installed with "wsl --install -d Ubuntu-24.04 --no-launch" from an elevated PowerShell, approved by the owner; exit code 0, log in research/wsl_install_20261130.log. WSL version 3.0.5.0, kernel 6.18.58.1-1, WSLg 1.0.79. Distribution Ubuntu-24.04, WSL version 2, reports Ubuntu 24.04.5 LTS (Noble Numbat). It started without a Windows reboot. No Linux user account has been created yet (--no-launch skips that step).

## Installed and pinned (2026-11-30, phase 0 steps 4 and 5)

Everything lives in WSL under ~/re1-tools. Install scripts and logs are in tools-setup/ (unpack_tools.sh, make_venv.sh, install_ghidra_ext.sh, selfcheck_tools.sh, and their logs). The self-check (tools-setup/selfcheck_tools.sh, log selfcheck_20261130.log) ran 28 checks with 0 failures.

- GNU binutils for MIPS: Ubuntu package binutils-mipsel-linux-gnu 2.42-2ubuntu1cross5 (as, ld, objdump report 2.42). The little-endian mipsel package was chosen because maspsx calls mipsel-linux-gnu-as by default and sotn-decomp uses it. Also cpp-mipsel-linux-gnu (cpp 12.4.0) for preprocessing.
- Python: 3.12.3 (Ubuntu). Project venv at ~/re1-tools/venv. Exact package versions are in tools-setup/venv-freeze.txt: splat64 0.50.1 and spimdisasm 1.42.5 (from the verified wheels), rabbitizer 1.16.2, crunch64 0.6.2, pygfxd 1.0.5, n64img 0.3.3, PyYAML 6.0.3, pylibyaml 0.1.0, tqdm 4.67.1, intervaltree 3.1.0, colorama 0.4.6, cxxfilt 0.3.0, Levenshtein 0.27.5, RapidFuzz 3.14.6, toml 0.10.2, sortedcontainers 2.4.0, pypng 0.20220715.0, and watchdog 6.0.0. watchdog was first resolved to 7.1.1 and then pinned back to 6.0.0 because asm-differ declares watchdog ^6.0.0. pynacl was deliberately not installed: it only serves permuter@home, which sends code to outside servers and is not approved.
- git 2.43.0 (Ubuntu 1:2.43.0-1ubuntu7.4). make 4.3. build-essential 12.10ubuntu1.
- Java: openjdk-25-jdk 25.0.5.1+2-1~24.04.1, for Ghidra.
- mkpsxiso and dumpsxiso 2.30 (prebuilt Linux zip). Both answer -h with their 2.30 banner.
- splat 0.50.1 and spimdisasm 1.42.5: both answer --help.
- maspsx commit 2ef6e9cd, m2c commit c632946b, asm-differ commit 0dd09af8, decomp-permuter commit 860b6d95, unpacked in re1-tools/src; each answers its help flag.
- objdiff-cli 3.8.3 reports its version. The Linux GUI is installed but not yet tried under WSL.
- Compilers: all ten compile a one-line test function to the expected MIPS instruction. Their own version banners say: GCC 2.5.7, 2.6.0, 2.6.3, 2.7.2 and 2.7.2-cdk ("cygnus-2.7.2-970404 SN32.3.7.0004 (SonyPSX)"), 2.8.0, 2.8.1, egcs 2.91.66, 2.95.2, and sotn's cc1-psx-26 (2.6.3). Note: the old cc1 programs have no --version flag; the correct check is -version plus an actual compile.
- Ghidra 12.2 at re1-tools/ghidra/ghidra_12.2_PUBLIC; analyzeHeadless prints its usage banner. ghidra_psx_ldr (extension.properties version 12.2) copied into Ghidra/Extensions by the documented manual method. Whether Ghidra loads it is confirmed at first real use.

## Downloaded 2026-11-30 (not installed yet; waiting for WSL)

All files are in a downloads folder on the Windows side. The download list is tools-setup/downloads_20261130.tsv and the full log with every SHA-256 is tools-setup/downloads_20261130.log.tsv. Every release file was checked against the SHA-256 that GitHub publishes for it, and all 17 matched. The Ghidra checksum also matches the one in its own release notes.

- mkpsxiso and dumpsxiso: version 2.30, Linux .deb and .zip, verified.
- Candidate compilers from decompals/old-gcc release 0.17: PSX builds of GCC 2.5.7, 2.6.0, 2.6.3, 2.7.2, 2.8.0, 2.8.1, 2.91.66 and 2.95.2, plus 2.7.2-cdk, all verified. Also sotn-decomp's cc1-psx-26 (GCC 2.6.3), verified. Which one RE1 used is found in phase 3.
- objdiff: version 3.8.3, Linux command-line and GUI builds and the Windows GUI, verified.
- Ghidra: version 12.2 (ghidra_12.2_PUBLIC_20261016.zip), verified. PS1 loader ghidra_psx_ldr release 2026.11.29, the build for Ghidra 12.2, verified. The two are pinned as a pair.
- Source pinned by commit, no upstream checksum exists, so these are recorded as unverified but fixed by commit: maspsx commit 2ef6e9cd (2026-11-27), m2c commit c632946b (2026-10-22), asm-differ commit 0dd09af8 (2026-09-06), decomp-permuter commit 860b6d95 (2026-11-10).
- Still to install through Ubuntu 24.04 once WSL works: MIPS binutils, Python 3 with a venv, git, and a Java 25 JDK for Ghidra. splat64 0.50.1 and spimdisasm 1.42.5 wheels are downloaded and verified against PyPI's SHA-256 (splat64-0.50.1-py3-none-any.whl and spimdisasm-1.42.5-py3-none-any.whl); their own dependencies are installed with pip into the project venv in WSL, then their versions recorded here.

Notes:
- Ghidra's main interface is very visual. Prefer its headless mode driven by scripts, with results summarized in plain text for the owner.
- The exact GCC version is not known until phase 3. Install candidates as needed, and record which ones were tried.

## Not approved

Anything not in the list above, including AI decompilation services, closed-source tools, or tools that upload game code to outside servers. The one approved exception is decomp.me: stubborn functions may be uploaded there after the research steps in `docs/RESEARCH_FIRST.md`.

## Still to choose

- Phone notifications: chosen 2026-11-30. Claude Code's built-in push notification to the Claude app; no extra tool. Test sent 2026-11-30.
