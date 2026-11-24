# Agent A — A002 H32 opt-in ROM demonstrator, staged but NOT yet linked

**Date:** 2026-11-24  
**TASK_ID:** A002-H32-ROM-STAGING  
**OWNER:** Agent A (MSX2)  
**STATUS:** PARTIAL — implementation and test harness committed, **no successful new ROM build/replay**  
**BASE_SHA:** `fb0a3fddc248a3255dcc47fc128c52ee3cc23463`  
**HEAD_SHA (source before this report):** `4ca665ace808cb1df0f10c679f20ba5674e5e70d`  
**DEPENDENCIES:** original SMS H32 PR45, private hash-gated ROM input, existing B2/C0 WORLD+PNT scheduler, z88dk 2.5 toolchain, openMSX 22.0  
**TESTS_EXECUTED:** two native GCC UBSan tests PASS; original SMS art extraction and SHA assertions PASS; synthetic 110→114 G3 atlas proof PASS; `zcc +msx -S` produces CODE_5 assembly for both H32 modules PASS; shell test script parses under `bash -n` PASS  
**EVIDENCE:** source SHA/procedures below  
**NEXT_ACTION:** complete full pinned z88dk local install; compile *actual committed* PR54 HEAD in two mappers; inspect CODE, bank3/4/5 map sizes; run positive/negative openMSX Tcl readback; resolve failures before claiming acceptance  
**LAST_UPDATE_UTC:** 2026-11-24 (precise local execution timestamp not preserved)

## Scope

This work extends the previous H32 state kernel and WORLD/PNT callback without touching Codex's egg runtime or PR53:

1. `SMS2MSX_H32_TEST=1` (+ `SMS2MSX_B2_LIVE=1` and private ROM) enables a **synthetic diagnostic** on the *real* Level01 WORLD, rather than the final SMS physical-push predicate. A disabled/negative variant `SMS2MSX_H32_NEGATIVE=1` rejects the same source terrain case.
2. At gameplay service frame 50, attempt source macrocell (9,9), WORLD tiles (18,18)-(19,19), original class 40h. The positive variant spawns actor22 at (151,160); starting the next service, transition four original logical classes to 00h and stage all four replacement PNT cells. When the edit is accepted, advance 1 pixel per actor service toward X136 and enter state25, **without inventing its falling law**.
3. A direct bank5 `pl_h32_clear_rock_world` caller avoids passing a banked function pointer across ROM banks. `pl_terrain_world_set2x2` remains authoritative for logical WORLD and dirty PNT; physical VRAM is updated later by the existing scheduler. Calls are prohibited while scheduler.pending.
4. `tools/mapper/derive_h32_rock40_art.py` extracts the H32 source words `033C–033F`, honors Mode4 horizontal flip, hash-gates original SMS ROM/background and computes 32-byte bitmap/color G3 assets. `augment_h32_rock40_atlas.py` adds four patterns to the **existing 110-pattern atlas only in H32 builds**, allocating IDs 110–113 and raising per-bank G3 section upload from 880 to 912 bytes. Default 110/880 asset pipeline unchanged.
5. `playable_sat.c` uses the third existing SAT actor for a **provisional** 16×16 rock silhouette, not commercial artwork. The H32 branch appends 32 provisional sprite bytes; with egg enabled, its pattern index is 12 rather than 8. No Gangow actor, crush, delayed cleanup, packed BCD score, authentic pushed-rock fall or original Button1+Left trigger is yet implemented.
6. `tests/openmsx/validate_penguinland_h32_rock_demo.sh` proposes 4 builds/replays: ASCII8/16 positive/negative, checks fixed CODE <5F00h, bank4 and bank5 CODE+RODATA <4000h, D800 telemetry, source PNT IDs (positive 110–113; negative 5–8), and SAT actor count (2 vs 1). **This script has not yet been executed against an H32 ROM.**

## Executed independent checks

- GCC `-std=c99 -Wall -Wextra -Werror -fsanitize=undefined -fno-sanitize-recover=all`: H32 state machine host test PASS.
- GCC with *production* `terrain_mutation_world.c` and a single test double for `pl_pnt_dirty_edit`: H32 bridge negative-scheduler and four-cell update PASS. Host tests do not prove V9938 VRAM transfer.
- Local original SMS ROM: 131072 B, SHA256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. Source `033C–033F` are HFLIP namewords. Generated bitmap `f1b28b95f332bc172c9eb2c97088f8ee10c7a26e5f35d10e59d6178d195ea657`, color `9c2cc1284b770fc36fe8d388e3008d3227b52fa12cf120cde18f8a4ab31c1e74`; 11 lossy source pixels out of 256 under G3 approximation. No derived graphics committed.
- Native synthetic three-section atlas fixture, 110→114 tiles, 912 bytes/section: PASS. This does **not** itself test an actual bank3 C ROM.
- Z88DK 2.5 offline bundled archives / Bison+Flex parser preflight: PASS. Two H32 C files translated using partially compiled `zcc +msx -S -DPL_MUTABLE_BANKED` into `SECTION CODE_5`: PASS. **No assembled or linked H32 object/ROM**.
- Three bounded attempts to build full Z88DK compiler/assembler from provided offline source reached additional tools (sccz80, zcc, appmake, ticks) but hit execution timeouts before `z88dk-z80asm` existed. Stop/continue with persistent build dir; never claim full DevLab installation.
- `bash -n` validation on local proposed H32 shell acceptance: PASS.

## Replay contract, if toolchain becomes usable

```sh
export SMS2MSX_ORIGINAL_SMS_ROM=/private/Penguin-Land.sms
export Z88DK_HOME=/opt/z88dk-2.5
export OPENMSX_SYSTEM_DATA=/opt/openmsx-22.0/share
export OPENMSX_BIN=/opt/openmsx-22.0/bin/openmsx
sh tests/openmsx/validate_penguinland_h32_rock_demo.sh
```

**Important caveats:** H32 is a test-instrumented stage, not an input-only natural game interaction. First run must inspect the actual Z80 map and bank5 cross-call ABI, not assume safe from frontend assembly alone. Ground/integer WORLD positions and audio are not yet SMS-fidelity validated. H19 Button2 class40 40→60→00→40 is a different mechanic and must never be used as H32 terrain restoration. No Actions, merge, private BIOS/ROM publication or modification of codex/* performed.
