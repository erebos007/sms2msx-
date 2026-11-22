> **Mise à jour H28 — 2026-11-22 (preuve originale de B).** Le contrefactuel de la frame2859 est désormais **réalisé et concluant** : le code SMS normal lit classe00, suit `1532h→15EEh` et l'œuf passe en état13 ; en conservant deux attributs classe60 juste avant les sondes, le saut n'est pas pris et l'œuf reste12. La causalité de ce *gate* pour ce contact est **prouvée**, mais ne remplace pas les vérifications du préfiltre H08 et des trois acteurs `0BEEh`. L'ancien texte ci-dessous décrivant cette preuve comme en attente constitue l'état historique de la première version. Voir `PENGUINLAND_H28_CAUSAL_EGG_STATE12_2026-11-22.md` et `egg_state12_step.c` pour la nouvelle implémentation conditionnelle. Aucune exécution MegaROM de ce code n'a encore été effectuée.

# Agent A — H25: egg state12 terrain and actor-pool guard (2026-11-22)

## Scope and source

Independent **unactivated** runtime building block for the Penguin Land MSX2 port. It models the exact source-supported decision **after** the original egg state12 handler reaches `1525h`; it must not be invoked merely because a Button2 mutation was committed. Source: Agent B H03/H08/H25, original private ROM SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.

Source-verified original Z80 spans:

- `1525h`: integer egg X/Y, `CALL 07A6h` querying `X−5,Y` and `X+5,Y` with original `0744h`, `AND E0h`.
- `1532h`: `JP Z,15EEh` only if the combined terrain query result has no E0-mask bits.
- `15EEh..1605h`: 3 actor slots C4C0/C500/C540. An active slot invokes original `0BEEh` overlap test; a carry blocks the transition and returns to `155Eh`.
- `1613h`: writes state13, conditional on traversing the preceding gates; original also sets C28C beforehand.
- Prior state12 actor-C580 prefilter H08 at `14F0h..1524h` may bypass the entire probe. This **has not been implemented** in this module.

## Components

`egg_state12.h/.c`: `pl_egg12_probe` returns **NONZERO**, **OVERLAP**, **UNKNOWN**, **ELIGIBLE**, or **INVALID**. Samples use byte-wrapping X±5 and high-nibble classes. No generic class-to-solid predicate. Three actor slots are needed; absent or not-yet-verified overlap is **UNKNOWN**, never assumed clear. `pl_egg12_commit_state13` is a guarded helper deliberately **not called** by the Button2 or terrain mutation pipeline; it requires an explicit additional source FSM gate and state12 input.

`egg_state12_world.h/.c`: calls the same gate against the mutable 32×110 **SMS class plane**, using screen-relative pixel Y and explicitly supplied corresponding scroll epoch. Original `0744h` semantics: Y>=192 returns class0 without memory read; E0h is still recorded as an event and suppressed to0 when C19C !=0; out-of-bounds WORLD reads fail closed as UNKNOWN. This is **not** a replacement for the SMS name-table address and scroll validation elsewhere in the runtime, nor a global collision policy.

## Executed tests, not inferred

1. `cc -std=c99 -Wall -Wextra -Werror -fsanitize=undefined,bounds -fno-sanitize-recover=all ... tests/test_egg_state12.c` => **PASS**: H25 frame2858 class60/nonzero, candidate frame2859 class00/eligible, unknown actor, overlapping actor, source gate refusal, X-byte wrap.
2. Same strict GCC/UBSan flags, `tests/test_egg_h25_h23_bridge.c` with the **existing** source-verified `button2_terrain.c` => **PASS**: H23 six phases at service counts 3/15/27/39/51/63; H25 paired probes remain nonzero through service50 and become eligible from service51; the test intentionally retains egg state12 and never infers causality.
3. Same strict GCC/UBSan flags, `tests/test_egg_state12_world.c` => **PASS**: byte-level logical class queries, scroll +64px row epoch, E0/C19C suppression, fail-closed off-WORLD reads, original 0744 Y>=192 behavior.
4. `python3 tests/verify_h25_source.py private_original.sms` => **PASS**: original ROM 128KiB hash, exact opcode spans at 1525h, 15EEh, 1600h, source 440-byte Level01 record hash, macrocell (6,5) code1/20h.

Four strict host tests and ROM verification pass. **Post-report validation (2026-11-22)**: after restoring the pinned offline DevLab toolchain, all three new modules compile successfully with `zcc +msx -c -DPL_MUTABLE_BANKED`. The unbanked `egg_state12.c` plus `egg_state12_prefilter.c` also link into a 16,384-byte ROM2 test, SHA256 `6fca8b343e7f1c8b4683167c80fadcc6af73bf3089effc74b92f7139e4df1ae5`. Under openMSX 22.0 built-in `C-BIOS_MSX2` at 8 simulated seconds, RAM `D800..D805 = A5 00 03 00 00 12`: valid prefilter, H25 route eligible, class samples00, **egg state still12**. This is an actual Z80 execution test, but NOT a playable Penguin Land MegaROM or bank4 linking test.

## Evidence and hard boundary

H23 natural SMS frame2859 captures `6128/6129` → `012C/012D` and egg C441 state12→13 at the same frame. H25 source code shows a **plausible conditional route**: zero-class probe followed by three overlap checks then writing state13. **Causality remains unproven** pending B's true no-mutation counterfactual from frame2858; MSX2 code must not automatically set egg state13 upon any terrain write. The test's `other_source_gates_passed` parameter must not be hardcoded to true in production gameplay. The external actor C580 prefilter, true `0BEE` geometry, actual C28C value and full actor state13 behavior need separate implementation and testing.

## Next safe integration

- Compose the new H08 actor C580 prefilter before invoking the H25 predicate in an authentic egg-state12 update; retain UNKNOWN for unimplemented rectangle geometry.
- Port exact `0BEE` geometry and actor state storage; leave UNKNOWN while the actual actor pool is unimplemented.
- Have the egg's own state12 update request these probes once per source-qualified service tick; never dispatch them from Button2 or H23.
- Obtain B's counterfactual and verify state12/13 trajectories and collision observations against original SMS, then build and execute ASCII8/ASCII16 MegaROM tests with regression and VDP checks.

No private ROM committed, no GitHub Action triggered, no producer gameplay file modified.

## H08 source prefilter appended

The original 14F0h state12 prefix checks actor record C580h (state32h). If its rectangle does not contain the egg, the handler proceeds to the H25 terrain checks. If its rectangle contains the egg and `IX+33h!=0`, the handler bypasses terrain probes without movement. If `IX+33h==0`, it adds actor X velocity (`IX+0F/10`) to the egg X 8.8 coordinate (`IY+07/08`) modulo 65536 and bypasses H25 entirely. `egg_state12_prefilter.h/.c` implements that branch selection; geometry result must be explicitly supplied or returns UNKNOWN.

A fourth strict C99 GCC/UBSan test checks actor state, rectangle unknown/inside/outside, the flag branch, the 8.8 displacement and 16-bit wrap. Source verifier additionally checks ROM signatures at 14F0h, 1502h and 150Fh. **No original SMS actor rectangle is invented, nor is a C580 instance created in the MSX2 game.** Gate composition is intended for the future egg FSM.

Reproduction: `sh tests/validate_egg_h25_rom2.sh` with `ZCCCFG`, `OPENMSX_SYSTEM_DATA`, `OPENMSX_BIN` and z88dk `bin` in PATH. This performs an exact six-byte RAM assertion. Original 8-second wait avoids falsely measuring zeroed RAM before C-BIOS ROM startup.