# SMS2MSX — Mutable 820-frame MegaROM + SAT/G3, chunked recovery and OUTI8

**Date:** 2026-11-21. **Starting `main`:** `ea14ead6e7a0b05ad6e596f4fcfd4e3f32fa10d4`. Source validated **locally**, z88dk 2.5 and openMSX 22.0, C-BIOS MSX2 / V9938 / 128 KiB VRAM; **zero GitHub Actions**.

## Engineering objective

Integrate the previously distinct (a) 720-frame real Level01 **mutable world** (dirty queue, 32-row resynchronization), and (b) 691-frame 3-actor synthetic SAT/color and G3 banked display, without the 32-byte PNT transfers that previously exceeded the VBlank check. The source G3/PNT assets are from the project's pinned original Level01 extraction. Synthetic tile mutations and actors **do not establish authentic SMS terrain or gameplay behavior**.

## Integration architecture

- `games/PenguinLand/runtime/pnt_chunk_upload.{h,c}` (introduced in previous commit) snapshots each prepared scheduler transaction. One-byte DIRTY commits in one frame. ROW/RECOVERY uploads span **four successive 8-byte VBlank transactions**. Call `pl_pnt_frame_commit` only after the fourth successful upload. During recovery, the camera is frozen; never acknowledge a partially reconstructed ring.
- `PL_MUTABLE_BANKED` opt-in, declared in `runtime_bank_policy.h`, moves the mutable `pnt_dirty_queue`, `pnt_frame_scheduler` and `pnt_chunk_upload` modules to **ROM bank 4** (z88dk `__banked` ABI). The default unbanked ABI remains for host/ROM2. Every mapper call occurs **outside the VBlank DI region**. With bank 4 the cartridge's fixed code ends below `6000h` (`5Cxxh` in tested builds), avoiding collisions with the banked mapping window.
- The captured prototype moves three synthetic SAT actors in world coordinates, using R#23 directly (no double camera compensation). Compacts SAT, terminates with raw `D8h`, and updates only changed sprite color slots.
- After BIOS SCREEN 4 initialization and register setup, `DI; read S#0; restore R#15=0; EI` precedes the **first G3 upload**. Without this startup control-port synchronization the first 16-byte graphics block was incorrect (value `04h`), and the error followed whichever sector was uploaded first. The RAM source was correct. This demonstrates the initialization fix in this environment; it does **not** prove the exact interrupt/latch mechanism.
- Prepared VRAM transfers remain atomic under the caller's DI; `sms2msx_vdp_upload_fixed8_prepared` selects OTIR (default) or opt-in 8×OUTI at compile time. Do not claim that OUTI's 16-T spacing has been proven physically on a V9938.

## Reproducible validation

Command: `sh tools/mapper/run_level01_banked_mutable_sat_chunk.sh`. Defaults: ASCII8 + ASCII16, both OTIR/OUTI8, two independent repetitions each (eight runs). Runner prepares pinned Level01 assets, checks ROM code placement and exact ROM size, builds using the existing DevLab toolchain, boots openMSX, waits for the RAM completion marker at `D81Fh`, and captures raw RAM/VRAM.

`tools/mapper/verify_mutable_sat_chunk.py` independently checks:
- completed 48-byte signature and **688-pixel scroll** in **820 physical frames**;
- **86** streamed 32-byte rows, **32** recovered rows, **3** single-cell dirty writes and **21** scripted tile edits (including deliberate dirty-queue overflow);
- **9** forbidden D8h sprite positions handled; **16** changed-color uploads;
- 1024-byte final PNT ring equals the mutated 32×110 world, with **zero mismatches**;
- **four 720-byte pattern sectors + four 720-byte color sectors**: **0/5760 G3 VRAM discrepancies**, checked independently through openMSX debugger;
- 128-byte SAT image (first 12 actor bytes and D8h sentinel), 48-byte separate Sprite Mode 2 colors: **exact**;
- first 16 G3 pattern bytes after load: identical in both Z80 and independent emulator readback.

| Mapper | Transfer | VBlank status checks positive | Negative | PNT/G3/SAT/color |
|---|---|---:|---:|---|
| ASCII8 | OTIR | 818/820 | 2 | all exact |
| ASCII8 | OUTI×8 | **820/820** | 0 | all exact |
| ASCII16 | OTIR | 820/820 | 0 | all exact |
| ASCII16 | OUTI×8 | **820/820** | 0 | all exact |

All four cases reproduced **twice** with identical RAM and VRAM results for each case. Negative S#2.VR samples are not necessarily dropped video frames. No audio/AI CPU load is included.

**OUTI×8 final 48-byte result SHA256 (both mappers, twice):** `674e1a3a59fcab98c3bb69a1f81b79b593124a7e3cea75d2dccd0490955746be`.

**Independent VRAM SHA256 (both mappers, both runs):**
- PNT 1024B: `06e9ab9514aced1dc25989b750f73f314e2a6bdf9a0ebbe471760e6cf8f15c92`
- Patterns 8192B: `bb274b503ac935ef491e7f0473ea164a73d022ca0c267635c4a9d956c273819b`
- G3 colors 8192B: `fc3b5cab4ac842c2c66fed2b026f144ebfdeae8684cbc65b311bc9620594dc75`
- SAT 128B: `1ee86ab7ccb160396af977ec788d2c8d47c08d6971e4d6816e5689d412516b06`
- Sprite Mode 2 colors 48B: `800767bf91ca1604b3534a8bf3ae3922da69a203df8635b6d4effb84af64657c`

**ROM SHA256:** ASCII8 OTIR `cf02167e044508cca0e02b364d5d9637fc2ba2015071e9480ae0089e7a31273b`; ASCII8 OUTI8 `6bd162c99fb1a278e2aecf776623edb4f7b71d3b741e266499989bd9b8f3b2fc`; ASCII16 OTIR `89b96b108d4d8400227bddd59daec3c98a7c3b0d9e0f8c31e12c37ad5d21ea7f`; ASCII16 OUTI8 `3c8e24ed67cbb6861928fb5c74297a1e3edf3527c9b47925575bf7423555b443`.

Other local checks: `sh devlab/validate-local.sh` **44 PASS**, `sh tools/validate-toolchain.sh` **PASS**, no Actions.

## Critical limitations and next decision tree

1. **Frame cost:** previously 720-frame baseline had 688 pixel advances and 32 single-frame recovery rows. Four 8-byte chunks per recovery row now consume **128 recovery frames**, and the SAT fixture runs 820 frames overall, i.e. **100 additional frames**. Freezing the game for roughly two seconds at 60 Hz is unacceptable for production gameplay. Before game integration, measure alternative recovery pacing or a non-blocking resynchronization method without hiding corrupt partial state.
2. **Concurrent edits NOT tested:** the script defers synthetic WORLD edits until the current PNT chunk finishes. The probe **fails closed** on a revision change while a partially transferred row remains pending, rather than silently committing stale VRAM. A production retry/rollback/resynchronization policy is still necessary; design a targeted mid-transfer mutation test before allowing arbitrary block destruction.
3. **CPU budget incomplete:** no PSG audio, Cameel AI, collision detection, dynamic animation, or compound multicolor actors. VBlank check is coarse, not instruction-exact CPU margin.
4. **No physical V9938 validation** of OUTI8 timing or bank4 call overhead. The existing physical A1-WSX test covers earlier functionality only.
5. **No HUD** in Penguin Land; keep optional R#19 split separate from this full-screen backend.

**Next:** discriminate recovery strategies to reduce the 128-frame freeze; inject world mutation mid-transfer and verify safe restart; then integrate authentic player/egg/Cameel logic from SMS traces, retaining headroom for sound/AI. Keep the proven main 720-frame standalone baseline intact. CI is `workflow_dispatch` only; **commits to main are normal and expected**.
