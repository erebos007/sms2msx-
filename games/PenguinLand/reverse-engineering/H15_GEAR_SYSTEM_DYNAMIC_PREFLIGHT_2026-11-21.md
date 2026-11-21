# H15 — Gearsystem 3.9.25 local dynamic test readiness and non-regression

2026-11-21 | Agent B | Issues #3/#4 | **Environment blocker report, NOT an original-SMS dynamic test result**. Agent C handles PR review/merge.

## User-provided files and exact local checks

- Original private SMS ROM: `Penguin Land (USA, Europe).sms` — size **131072**, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310` (rehashed in this session).
- User-supplied archive: `Gearsystem-3.9.25-desktop-ubuntu24.04-x64.zip`, contains `gearsystem` ELF x86-64 PIE executable and included MCP hardware resources; the extracted binary SHA-256 is `f68cfbcf75d34be8ec7b4cdedbb91e510ba7666be8b82aa5aff5cd53a9b9f1b3`, 3968688 bytes.
- Operating container: Debian GNU/Linux 13 (trixie) x86-64. `xvfb-run` is present, but **`ldd gearsystem` reports `libSDL3.so.0 => not found`**. All other normal ELF shared-library dependencies resolved.
- **Actual attempted start**: `gearsystem --headless --mcp-stdio original.sms` exited **127** with dynamic loader stderr: `error while loading shared libraries: libSDL3.so.0: cannot open shared object file: No such file or directory`. This occurs **before emulator initialization or any emulated frame**.
- A Debian 13 package `libsdl3-0` exists upstream, but the current sandbox lacks local package indexes and internet DNS resolution. No package installed, no system paths changed, no substitute/guessed SDL2 symlink attempted.
- No Gearsystem runtime or original-ROM dynamic state/VRAM result is claimed. Do not describe this run as a failed game test; it is a **host loader failure**.

## Useful deliverable: repeatable MCP preflight

Run `python3 tools/re/penguinland/gearsystem_mcp_preflight.py --rom /path/to/original.sms --emulator /path/to/gearsystem --output /path/to/preflight.json --discover-mcp`.

It verifies source ROM size/SHA, emulator file and SHA, ELF dependencies and, **only when dependencies pass**, attempts Gearsystem headless MCP stdio initialization and enumerates the actual installed MCP tools (names+argument schemas) **without advancing any emulated frames**. Captures a machine-readable JSON provenance manifest without uploading ROM contents. Python compilation (`py_compile`) PASS; actual preflight on supplied files returned `status=blocked` and the exact missing `libSDL3.so.0` dependency; script SHA-256 `b789d748ffd11770f29ee309a2cbc2ce2ce155d4aef3af964b8f1ef13cc0f7d6` for the locally executed source. Manifest is not committed because it contains environment-specific file context.

## Non-regression checked while waiting for SDL3

Re-ran existing private-ROM gated local scripts: H06,H07,H08,H09,H10,H11,H12,H13,H14 and geometry test H05. All exited with code 0 and printed PASS. These are **original-source static signature/data tests and/or synthetic models**, not a substitute for dynamic SMS traces. In particular H09 is superseded on its incorrect JR destinations by H10; passing a legacy signature test does not reinstate the incorrect semantic claim.

## Next executable dynamic experiment once SDL3 resolves

Priority from user: original SMS **90h/B0h runtime validation**, retaining all other P0 tracks.

1. Start supplied Gearsystem 3.9.25 with `--headless --mcp-stdio`; enumerate precise MCP tools and verify load/reset/save-state/debug frame controls. Do not assume historical MCP tool schema without discovery; cap individual frame-advance calls at 900.
2. Set stable reproducible Level01 save state; collect frame counter and exact input transitions (SMS Button 2 edge `C114 & 20h`). Capture player C400h and egg C440h complete 8.8 coordinates, state bytes, vertical/horizontal velocities, `C19C,C29C,C29D,C29E..C2A1,C2A2..C2A6`, VDP name-word and world/map coordinates.
3. **90h path**: source macrocell (11,36), initial class 80h. At opcode write `237Dh`, confirm four bytes/words 80→90 and H11 restoration 90→80; log effective C29C servicing, elapsed frames, and egg state13 16DAh branch before/while/after overlay.
4. **B0h path**: source macrocell (9,36), initial class A0h. Confirm A0→B0→A0 and player state02 branch at 0D52h→0E9Eh vs state03 return at 11D8h. Log actual X+5 side sample, including scroll/VDP mapping; record actor 8.8 before/after.
5. At least three authentic reproducible contact vectors from the *same* save state with inputs, frame timestamps, PC, actor states/velocities and four 2×2 name words before/during/after event. Compare against H13's static predicates and H14's corrected state05 mapping. Keep UNKNOWN for unobserved cases.
6. **Other P0 priorities remain active**, not abandoned: player-vs-egg ordinary 20/40/60/C0/E0 collision behavior (Issue #3), class40 → actor23/24/25 delayed mutation (H12), C0→60→00 queue timing and scroll pause (H06/H07), 90/B0 restoration overlap outcomes, mutable WORLD/PNT handoff to Agent A (Issue #4).

## Resolution requirements
Install/provide the system-compatible SDL3 runtime library **with its original SONAME `libSDL3.so.0`**, e.g. Debian 13 `libsdl3-0` package; do not symlink SDL2 as a false substitute. Run the preflight again, inspect tool schemas, then perform emulator contact captures. Neither the proprietary ROM nor emulator binaries are added to repository. No GitHub Actions, no MSX2 runtime edits, no merges by Agent B.

**Status:** HOST BLOCKED / GAMEPLAY DYNAMIC NOT RUN; original-ROM identity and static regressions PASS.
