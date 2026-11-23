# Penguin Land — state13 vertical 8.8 source-law integration (Agent A, 2026-11-24)

**Base:** `main` `b8b6be550c2420fb64247224d16239b6472bb71a` (PR #48 merged). Parallel Agent A PR #49 (`2fffa3bc7f8749c45f76880f18a55ed05c178127`) modifies trace H23/H28; this change intentionally avoids its files.

## Evidence and scope

**Source-backed ROM facts (Agent B, Issue #3, 2026-11-23):** original ROM SHA256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`; at SMS `1613h` entering state13 `Vy integer` and `Vy fraction` are set to zero. State11 initializes acceleration `IY+24h=0x40` at `14C1h`. At `0A82h` if C297 is zero, the integrator executes `Y_fp88 += Vy_fp88`, then `Vy_fp88 += 0x0040`. Positive regime clears low-byte once integer speed reaches 7. These are **static ROM checks by B, not dynamic Gearsystem measurements**. See Issue #3 comments `7115579660`, `7115608503`, `7116835412`, `7116862421`.

**Implemented:** the current MSX2 gameplay egg state13 uses this exact positive-velocity recurrence starting from zero when the existing H28 gate enters state13, with speed held at 7.0. A `uint32_t WORLD Y 8.8` accumulator extends beyond the SMS 8-bit screen coordinate (WORLD height 880 px). The visible SAT still consumes integer `world_y`. Fractional Y starts at zero because the current preview starts at world Y80 integer; that initial fraction is **not** asserted to match the private SMS checkpoint. The ROM's pause (`C297`), negative vertical velocity branch and actor/scroll-dependent exits are **not integrated**: no corresponding states/conditions are represented in the current preview. The `x±5, y+9` collision mask remains a **provisional MSX preview approximation**, not a source-proven state13 vertical stop predicate. To prevent tunnelling due to max 7 px/service, test each crossed WORLD pixel against the same provisional mask. Preserve safe bounded WORLD Y at 871 and saturate byte-only fall telemetry at 255.

## Validation actually performed

Run: `python3 -m unittest tests/test_egg13_vertical_source.py -v` (or `python3 -m unittest discover -s tests -p test_egg13_vertical_source.py -v`). C99 GCC with `-Wall -Wextra -Werror -fsanitize=undefined`: **2/2 PASS**.

Pure recurrence checks: Y[1]=80, Y[5]=82.5, Y[10]=91.25; `Vy<=0x0700`; Y 254+6=260 in WORLD fp. Integrated egg_preview host stub: H28 transition mocked, WORLD Y grows beyond 255, stops at 871 at bottom, stops at Y87 for row12 class60, and at Y103 for row14 class20; byte telemetry saturates. The integration test *does not* prove the original SMS transition H28, original terrain predicates, or original state13 exit.

**NOT RUN:** a full z88dk build of this branch, mapper ASCII8/ASCII16 bank size checks, PR46/48 emulator tests, a live opt-in MSX trace of the new acceleration, and physical V9938. Current container contains PR48 ROM artifacts and the offline DevLab installation archives, **but no installed z88dk/openMSX binaries**; the original private SMS ROM is present and its SHA-256 must be verified before any actual build. The complete Git source graph of this branch is not yet reconstructed locally. Do not merge before these gates pass. `main` no-option code path is unchanged statically because egg_preview.c only compiles when `PL_EGG_PLAYABLE`.

## Next acceptance gates

1. Reconstruct exact branch build graph or use DevLab, compile ASCII8/ASCII16 B2+EGG with and without trace; bank4 CODE+RODATA `<0x4000`, fixed code `<0x5F00`. The previous trace margin was only 807 bytes and may be exceeded; reduce or move the state13 integrator if required, not the checks.
2. Replay Sony HB-F1 and C-BIOS action/control for both mappers; ensure original PR48 H28 and H23 PNT assertions, contact Y103 and no scheduler/VDP errors. No-option hashes must remain bit-identical to PR48 reference.
3. Confirm the first ten state13 Y8.8 and Vy8.8 values from an actual emulator trace, checking the after-gameplay time convention (not VBlank). Compare to original SMS only when B produces a real frame/service trace.
4. Ask B for actual C297 and Yfraction at the entrance, negative-velocity cases, and proven state13→12 condition. Do not implement H32.

**Confidence:** high in source recurrence (verified Z80 bytes by B), high for C host arithmetic / WORLD bounds, low-to-medium for current physical gameplay fidelity until SMS dynamic replay.