# H21 — Actual Z80 early returns for class 90h in egg state13 and B0h in player state03

2026-11-21 | Agent B | Issue #3 | Actual original-ROM Gearsystem CPU stepping. **Injected class contacts**, not natural first-level encounters. Agent C owns review/merge.

## Starting state and event dependencies

Canonical START01 replay to frame1497 using original 131072-byte SMS ROM SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. Gearsystem 3.9.25 executes original Z80/VDP through MCP. No emulator executable ROM patch, no GitHub Actions.

H18's instrumented class80 + egg X=120 setup produces temporary class90 2×2 name words at 3A9C and causes egg state12→13 at frame1498. H18's classA0 setup at 3AA0 produces classB0 2×2 name words and player state02→03 at frame1499. Unlike H18's frame-only observations, H21 places execution breakpoints at the **actual** class-reader calls and single-steps the original Z80 comparison/return.

## Egg state13, class90

1. Gearsystem stops at `PC=16DAh` in egg state13; `IY=C440h`, egg integer X=120/Y=80, and target name entry at `3A9Eh` has high-byte class90h.
2. `debug_step_over` executes original `CALL 0744h`: **A=90h**, PC=16DDh, `DE=3A9Fh` (VDP name attribute byte address), `HL=3A9Eh` (name word).
3. Single-step `AND F0h`: **A remains 90h**, PC=16DFh; `RET Z` on zero is not taken; execution reaches `CP 90h`.
4. After `CP 90h`: **Z=true**, PC=16E2h; the ensuing `RET Z` actually transfers to dispatcher `PC=0B55h`. The expected early-return path is **dynamically proven** for this specific egg state and contact.

This is stronger than the static 16DAh predicate reported in H13: it confirms an original-code VDP class90 read and the actual conditional return. It does **not** establish the egg crosses the block or prove all 90h pixels are physically passable.

## Player state03, classB0

1. Gearsystem stops at `PC=11D8h` (the CALL 0744h) with player `IY=C400h`, `B=8Dh` (X+5), `C=50h` (Y80); B0 name attribute at `3AA3h`.
2. `debug_step_over` produces **A=B0h**, PC=11DBh, `DE=3AA3h`, `HL=3AA2h`.
3. `AND F0h`: **A=B0h**, PC=11DDh.
4. `CP B0h`: **Z=true**, PC=11DFh; `RET Z` actually transfers to `PC=0B55h` (the actor-state dispatch return). This demonstrates that the special B0 class is **actively preventing the remainder of the state03 handler from executing on that frame**, not merely present in unused code.

This does not prove universal solidity or the full physical consequences of the early return; state02 contact behavior is separately in H13/H18.

## Verification

`python3 tools/re/penguinland/verify_h21_actor_returns.py private_90_cpu.log private_b0_cpu.log --output summary.json`: source Gearsystem PC/A/Z and branch-step assertions; executed locally **PASS**. Original private Z80 trace SHA-256 values: egg 90h `ac0bc365afbbde2aa2656d3e261d758bc42b5c98757f8c0223bcc70d95f2b963`; player B0h `b61b0f6f03e5b76e644c7793bed0935de9b082e3f9cd12f692a80adb1d4baa40`. Derived summary `ba23e13001a49105be6fe2eca5a51b8248183767efc31e7652d526309c64d264`. No user ROM or private memory snapshots committed.

## Implications for Agent A, remaining priorities

**CONFIRMED, state-specific:** `egg_state13 && center_class==90h` causes return from this portion of egg handler; `player_state03 && right_probe_class==B0h` causes return from this portion of player handler. Their effect differs from assigning a single global 'solid' boolean to either class. H18 timed tile mutation and H19 conditional class40 restoration apply independently.

**Unresolved:** naturally travel to source unique 80h/A0h macros (11,36)/(9,36), check actual unmodified scene animation, actor motion/overlap changes, fresh contact vectors without VRAM/RAM injection, E0/C19C, and original C0 contact without injecting C0. All remain P0 and should not be reported as validated.

Confidence **HIGH** on observed original-ROM Z80 CALL/CP/RET and name table byte, **UNKNOWN** on natural reachability and universal physical collision interpretation. No runtime MSX2 edits, Actions, original ROM commits or merges.
