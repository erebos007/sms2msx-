# Agent A — H28 original-emulator counterfactual accepted: conditional state12→13

Date: 2026-11-22 | Source: Agent B `games/PenguinLand/reverse-engineering/H28_P0_CHECKPOINT_COUNTERFACTUAL_EGG_2859_2026-11-22.md`, merged into `main` | Scope: PR #42 H08/H25 egg runtime.

## Original SMS evidence, from B (not repeated by A)

At original frame boundary 2858, secondary actor state12 at X=0x6740 (103.25 pixels), Y=80, class60 name words at SMS 3A98/3A9A. Saved Gearsystem original state. At frame2859, the natural player mutation changes those words to class00 and egg becomes state13. **Discriminating intervention after original VDP write but before 1525**: B retained high class bytes `61` at 3A99/3A9B only. Original Z80 `1532h JP Z,15EEh` normally sees `AF=0054` / Z=1 and jumps to 15EE; the counterfactual sees `AF=6034` / Z=0, falls through 1535 and egg remains state12. This demonstrates a direct causal input to the frame2859 transition in the tested original contact, not universal collision semantics. Original actor-state source has further active-overlap gate at 15EE..1605, then `C28C=eggX-8px` and `C441=13` at 1613. B's original private captures have documented SHA256; this A report does **not** claim to have replayed them.

## Agent A implementation

New `egg_state12_step.h/.c` composes existing source-aligned H08 C580 prefilter, H25 `0744/07A6` paired `(X-5,Y)/(X+5,Y)` WORLD queries including `E0/C19C`, and H25 actor-pool overlap witnesses. The caller must additionally supply `actor_pool_verified=1`: an all-zero array of uninitialized actors is **not** sufficient. If all three active actor slots are known non-overlapping, returns `PL_EGG12_STEP_ENTER13`, atomically writes actor state13 and source C28C = eggX-0x800 modulo16bit. C580 bypass may move egg X without any state change, and unknown rectangle/overlap/WORLD data returns UNRESOLVED, never promotes to state13.

This is an **opt-in caller-owned gameplay step**, not an event callback from Button2. The state12 actor must be advanced with the same world/scroll epoch following relevant mutators; the caller must provide actual source-equivalent `0BEE` overlap witnesses and C580 rectangle. No placeholders are supplied for these values, and this module is not yet wired into `level01_playable.c`. State13 movement/exit, egg SAT sprite, original camera follow, win/lose and Cameel are not included.

## Tests actually run by Agent A

Local original private SMS ROM 131072 B SHA256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. `SMS2MSX_ORIGINAL_SMS_ROM=... sh tests/validate_egg_h28_local.sh` PASS:

1. Strict GCC C99 `-Wall -Wextra -Werror -fsanitize=undefined,bounds -fno-sanitize-recover=all`, source-only H28: X0x6740/Y80 two class60 → remain state12, same exact positions with two class00 → state13, source C28C=0x5F40; positive overlap → remain12; unverified actor pool, unknown overlap or C580 rectangle → UNRESOLVED; C580 motion is X-only; E0/C19C gate and WORLD out-of-bound fail closed.
2. Integrated host H23 time machine: class20→60×4→00×2 at service ticks 3,15,27,39,51,63; at service51 branch becomes eligible and transitions egg12→13 **only when no actor overlaps**; a separate otherwise-identical case with an overlapping actor keeps state12 throughout. This is a host model, NOT original movie/replay timing proof.
3. Private original ROM SHA and byte-exact spans at 1525, 15EE, 1600 including 1532 branch, three overlapping actor-slot checks and state13 writer: PASS.
4. Previous `tests/validate_egg_h25_local.sh` re-executed after retrieving missing original `button2_terrain.c/h` from Agent A bundle: 4/4 GCC/UBSan tests plus original ROM signatures PASS.

## Limitations and next step

- **Not tested**: new code with z88dk, actual MegaROM ASCII8/ASCII16 or openMSX. The *old* H08/H25 modules did compile and run a ROM2 smoke, but those results must not be inherited by `egg_state12_step.c`.
- Full original Gearsystem H28 causal counterfactual was executed by B, not A. The host scenarios are derived from the published report and original byte checks, not a second independent original-emulator replay.
- Live `level01_playable.c` still has no original egg actor and original C580/0BEE geometry witnesses. A safe implementation cannot make up empty actor slots; keep the real game on its existing path until those inputs exist.
- Never use static terrain class as a global solid flag. Use state-specific queries and use the existing WORLD/PNT/VDP machinery.
- No GitHub Actions and no upload of ROM or original save-state files.

**Next:** integrate bounded egg actor state12/13 with properly measured actor overlap and 0C37 geometry, add sprite SAT and optional openMSX diagnostics; then reproduce the original game contact on both mapper variants.

## Toolchain portability note

The previously uploaded full-checkout ZIP contains a historical DevLab package whose concatenated archive is 68,693,168 bytes / SHA256 `f5521f0d277cc5f5dad456d6143d23d6b9aae97a6d7372a2c5d005e6a841c75b`, which **differs** from the currently documented DevLab multipart size/hash (69,616,072 bytes / `78712aba01e884202a22fe63e8b4ca75cdfdb0ceb433a3365be6472f6de65565`). Therefore Agent A did **not** treat that older package as the authoritative toolchain nor claim new z88dk/openMSX validation. Use the current verified multipart package for the next full MSX2 build.