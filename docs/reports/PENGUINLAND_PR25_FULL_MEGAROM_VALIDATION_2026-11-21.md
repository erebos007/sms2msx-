# SMS2MSX PR #25 — Local end-to-end acceptance evidence (2026-11-21)

Script executed: `sh tests/openmsx/validate_penguinland_pr25.sh` — EXIT_CODE=0.

Original source ROM SHA-256 verified separately: 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310. Private ROM not included.

Tools: z88dk 2.5 (bundled DevLab, corrected -O0 for generated parser), openMSX 22.0, custom C-BIOS_MSX2_64K 64KiB RAM/128KiB V9938 profile.

Status: both ASCII8 and ASCII16 MegaROM variants (131072 bytes) built and emulated, with and without C0 synthetic diagnostics. Source and mapper branches compiled with no overflow. ASCII8/ASCII16 RAM telemetry is identical per run except expected PC/presentation timing.

BANK CAPACITY (from actual final linked map):
- With diagnostic: bank3 CODE_3=0x01A2 / RODATA_3=0x1643 -> 6117/8192 B, margin 2075 B; bank4 CODE_4=0x16D0 -> 5840/16384 B, margin 10544 B; CODE_END_head ASCII8=0x5EB6, ASCII16=0x5E97, both under required 0x5F00.
- Without diagnostic: bank3 same 6117 B; bank4 3449 B; CODE_END_head ASCII8=0x5D67, ASCII16=0x5D48.
- With original assets fully disabled: standalone default path builds both ROMs; fixed CODE_END_head ASCII8=0x5D45, ASCII16=0x5D26. Compiler/toolchain version prevents byte-for-byte attribution against historic main builds.

OPENMSX 30s synthetic acceptance (C-BIOS MSX2 64KiB):
- Diagnostic: D800=C7h, D80C=27 (MSX2 top tile row), R#23=216 pixels, D814=A5h success, D815=5 phases, D816=00h final class, D818=20 world revisions, D819=3 queued status, D81A=0 pending tag, D80D=0 scheduler failures and D80A/B=0 VBlank overruns.
- Physical PNT VRAM at WORLD(2,50): 82 83 84 85 at 0x8242/0x8243/0x8262/0x8263. Both mappers agree, and WORLD tile matches PNT top-left.
- No diagnostic: camera row0, no synthetic C0 phases, physical PNT quartet 9 10 11 12, zero scheduler failures and VBlank overruns.
- Historical pre-PR Level01 ROMs boot on same emulator; actor coordinates (176,96), grounded=1, screen row0, no scheduler failures or VBlank overrun match new no-diagnostic builds. No byte-for-byte binary equivalence claimed.
- Screenshots captured after briefly enabling throttle and speed100 so render actually refreshes; raw screenshot at throttle-off was a black buffer, excluded from evidence. No pixel-exact screenshots assertion.

FIXES: (1) put terrain_c0_event and terrain_c0_coordinates into bank4 with PL_RUNTIME_ABI; (2) move synthetic C0 orchestration to isolated bank4 terrain_c0_diagnostic; (3) copy redistributable C-BIOS ROMs into openMSX user systemroms; (4) accelerate virtual time (throttle off/speed500) then restore renderer speed for visible screenshot; (5) assert correct phase IDs, row50 scroll, VDP R23 and scheduler.

Boundaries: this proves the opt-in synthetic C0 mutation pipeline and baseline rendering/scroll scheduling, not original SMS dynamic Button 2/egg behavior or complete game fidelity. No GitHub Actions invoked.
