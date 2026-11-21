# Agent A — H03/H04 probe integration (2026-11-21)

## Scope and provenance
Builds a small independent model of the **static** SMS probe geometry identified by RE agent B in H03/H04 (merged PR #7/#9); uses C99, no VDP or collision engine dependencies. Existing `level01_playable.c`, SCREEN4/G3, mutable WORLD, and physics are unchanged.

- `07A6h`: sample (X−5,Y) and (X+5,Y).
- `07CBh`: subtype offsets FA/F7/3E; when high byte of horizontal velocity is negative retain offset, otherwise negate.
- `07E5h`: sample (caller B,Y−1) and (caller B,Y−13).
- Player state 05: stop iff (C281 & E0h) nonzero.
- Secondary state 13: stop iff ((C281 | C282) & E0h) nonzero.

All coordinates use modulo-256 byte arithmetic. The callback must eventually implement 0744h and its E0/C19C side effect; this module does **not** make graphical tile IDs into solid flags.

## Actual local validation
- GCC `-std=c99 -Wall -Wextra -Werror -fsanitize=undefined,bounds -fno-sanitize-recover=all`: PASS synthetic probe tests, horizontal direction, wrapping, player-vs-secondary predicates, second-probe divergence.
- z88dk 2.5 `zcc +msx -c`: PASS compilation of `terrain_probe.c`, object produced, no warnings. Object SHA-256 for the initially tested source: `9b5eab81ae044bdcd426a1d6b017c093f7e5d42273baff0ce938198966fb577d`. The published source has comment-only differences; this hash does not certify the published build.
- Independent z88dk classic MSX / openMSX 22.0 toolchain smoke: C program compiled into ROM2 of 16384 bytes, SHA-256 `d90a0a28750c8c57c410a4c229d911d2d476b25a5e7f5f6f7a2f127f41994bbe`; C-BIOS MSX2 emulation returned RAM D800h=165 (A5h), the expected write. This tests toolchain operation, **not Penguin Land**.

## Environment and limitations
- Original ZIP DevLab PATHFIX and corrected Deploy ZIP verified earlier. Local z88dk core tools and MSX classic libraries now link a working MSX ROM; the full z88dk installer has not completed all-target library builds.
- Shell environment had `TARGET=chatgpt-prod-5p4`: it must be unset when building z88dk to avoid overriding intended MSX target. `build.sh -p msx` also falls through to all newlib targets because msx is not present in newlib target names; further targeted install policy may be useful.
- Cannot claim an exact GitHub `main` ROM rebuild yet: direct git clone in the container fails DNS resolution. No original copyrighted SMS ROM has been published.
- This module is **not** wired into playable gameplay; original-ROM dynamic contact vectors and mutable class transitions requested in Issues #3/#4 are still absent.
- H05 proves C0 target alignment to 2×2 SMS name-word blocks; it does **not** prove brick destruction.

## Next
1. Build/replay exact `main` ASCII8/ASCII16 Penguin Land ROM when full current checkout can be accessed locally, recording ROM hashes.
2. Connect verified original macrocell class data to an independent mutable logic layer only once source data is available; keep UI PNT ID separate.
3. Await B live actor traces and transition rules before changing physical collision or WORLD mutations.
4. Do not trigger GitHub Actions. No hardware verification claimed.

## H14 state-dispatch correction (2026-11-21)
Agent B H14 (merged PR #22) corrects H04 caller assignment: 1234h belongs to **player state 05h** (handler 122Ch), not state 04h. The original masked C281-only predicate is unchanged. Accordingly the API is now `pl_sms_player_state05_stop`. No source-level semantics or actor physics change; no claim of dynamic contact validation.
