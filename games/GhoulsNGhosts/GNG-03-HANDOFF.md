# GNG-03 handoff — 2026-12-14

Target: Ghouls'n Ghosts SMS v1.2, MSX2 SCREEN 5, ASCII8 only. Preserve original Z80 gameplay, collisions, animation, timing semantics. Branch codex/local-continuation. User approved autonomous local development, no Actions unless separately justified and authorized.

## Baselines and provenance
- SMS headerless SHA256: 19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb.
- GNG-02B local ROM GNG-02-fidelity-3layers.rom, SHA256 541f3a8830215a2c96393a4ac5c0c0e9fd02db0413573ded69c0c69754c237d1, user visually approved. Not integrated remotely; obtain binary and generator scripts from previous session. Do not assume GitHub build reproduces it.
- Earlier session reported 600-tick trace equivalence and improved Arthur fidelity. Raw evidence must be recovered before independent qualification.
- Local assets: DevEnv.zip, GNG-v1.2-final.zip, SMS ROM, GNG-Wide-VRAM.rom, GNG-01-outline-test.rom, GNG-02-fidelity-2layers.rom, GNG-02-fidelity-3layers.rom, arthur_sprites_msx2.zip, ghouls_n_ghosts_sms_enemies_study.zip, sms_to_msx5.py. Local scripts under /mnt/data/work (audit.py, fix_player.py, gng02.py, compare.tcl, gng02-metrics.tcl, gng03-pal.tcl). Availability in new session not guaranteed.
- openMSX 22.0 C-BIOS_MSX2 ASCII8; use OPENMSX_SYSTEM_DATA pointing at unpacked share and SDL_AUDIODRIVER=dummy, xvfb-run -a. z88dk sources present previously, executable assembler not built. Local build first.

## Observations from reviewed repository source
- sprites16.asm cell reads 16 bytes of live SMS mask via INIR, writes 16 bytes plus 16 zero bytes to hardware pattern table, then writes 16 line colours. Repeats per fallback cell, 64 data-port bytes plus control overhead. Arthur uses pose directory and cached uploads. Hardware pattern and SAT slots are currently coupled.
- wide.py reserves 0x8400–0x85ff for sprites16 code, 0x8600 for ink maps, 0x8800 directory. Engine expansion requires explicit bank-layout audit. Atlas bank 33 at 0x8000 and 0x9200, 4096 bytes each plus HUD; painter at 0xA400. Do not overlap.
- paint.asm sends R32–46 using 15 unrolled OUTI via R17 and waits for CE before next command. Each bitmap cell uses background backup HMMM, transparent LMMM, previous restore HMMM. Width of backup 10, draw width 8. Max 16 bitmap cells. SAT compacted in place; keep order and terminator.
- wide.asm and bitmap.asm already implement scrolling overlap copy, incoming strips, double buffering, some unrolled transfers. Wide overlap still waits synchronously. layers.asm already updates palette flash colour 15 independently. pacing.asm already skips late presentations and samples audio/input at VBlank.
- User confirms guillotine supports fixed. Prior reconstruction indicated supports already in terrain. Earlier session reported blade tile IDs B2/B4 (16 px), AC/AE/B0 (24 px), not necessarily adjacent SAT records; treat IDs and grouping as provisional until reproduced with logs. Four small blades would cost 24 commands per presentation if all eight cells use painter. Earlier reported local route rates 60.4/42.3/30.4 Hz (ticks 300–480/1140–1260/1380–1500), evidence not committed; rerun before claiming verified.
- Sprite hardware mode 2: 32 SAT entries, 8 per scanline, 64 distinct 16x16 patterns in 2 KiB. Line colours indexed by SAT entry. Preserve Arthur priority, clipping and fallback, count even transparent scanlines conservatively.
- Source atlas mapping is crude; palette index 15 dynamic, opaque black must not become transparent. Zone0/1 palette sampled previously; do not alter global palette without regression tests. Bird study overrides may differ from original artwork; document targets.
- User proposals: unrolled OUTI useful selectively, but example incorrectly preserves address in B (OUTI decrements B); HMMM not transparent; HBlank palette timing claims unverified; AABB replacement rejected (8-bit wrap and original mechanics). No reduction of visible area.

## Approved implementation sequence
1. GNG-03A: precompute hardware 16x16 blade layers from original pixels. Group by verified tile IDs and coordinates, not SAT adjacency. Use resident patterns, route eligible groups around painter; preserve full fallback for scanline/SAT overflow, clipping, incomplete groups, and wide blades if necessary. Do not modify gameplay. Test actual scene.
2. GNG-03B: separate pattern allocation from SAT entries; reserve Arthur patterns, deduplicate resident patterns, cache by resource identity and generation, invalidate at zone/mode/resource reload. Avoid repeated VRAM reads. Audit full VRAM map and code/bank/RAM allocations.
3. GNG-03C: compose adjacent bitmap cells offline where feasible, batch save/draw/restore, preserve overlap ordering and transparency. Optimize scheduling by profiling CE waits and command counts, not speculative rewrite.
4. GNG-03D: improve enemy RGB333 fidelity using live fixed palette, preserve opacity and internal contrast, compare original/old/new, avoid dynamic palette entry 15.
5. GNG-03E: compile local ROM, compare deterministic 600 tick and 1800 tick routes, verify zone transition, actual scene SAT/VRAM, frame rates, VDP commands, audio, SHA256. One ROM per coherent validated lot. Record limitations and integrate source changes only after testing.

## Current status
No GNG-03 implementation, build, ROM or source commit was completed in prior session. This handoff is documentation, not an implementation. Do not repeat preliminary brainstorming. Recover GNG-02B source/binary and build tooling; then implement and test. No GitHub Actions deliberately dispatched. Prior local artifacts are not included here. Do not commit proprietary ROMs or BIOS images; keep private authorized inputs separate from reproducible source/tool manifests.
