# Penguin Land SMS — P0 terrain collision / brick reverse-engineering handoff (2026-11-21)

## Scope and provenance

Research branch: `research/penguinland-sms-re` (created from `main` on 2026-11-21). This is a **source audit and experimental protocol**, not a new original-ROM disassembly or a verified terrain classification.

Reference ROM documented in the repository: `Penguin Land (USA, Europe).sms`, 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. **The actual source ROM was not present in the research container; its hash was not independently recomputed here.** DNS access to GitHub from the container failed; repository documents were read through the GitHub connector. No Gearsystem run, GitHub Action, original-ROM byte validation, or new physics measurement was performed in this pass.

## Established observations from existing checked-in research

| Claim | Existing source | Confidence in the cited prior finding |
|---|---|---|
| Player record C400h, secondary/egg record C440h; positions stored as 8.8 coordinate words, integer Y at +06 and X at +08 | `games/PenguinLand/research/ORIGINAL_SMS_SCROLL_CONTROL_FLOW_2026-11-15.md`; `games/PenguinLand/reverse-engineering/ACTOR_PAIR_INTERACTION_0BEE_AND_C28C_2026-11-19.md` | High on addresses/flow; secondary actor egg identity separately supported by later dynamic probes |
| Pairwise actor overlap `0BEEh` uses `0C88h`, `0C9Dh`, `0CA9h`; success sets IX+22h=1 and IX+23h=other actor subtype | `games/PenguinLand/reverse-engineering/ACTOR_PAIR_INTERACTION_0BEE_AND_C28C_2026-11-19.md` | High (previous static byte signatures provided) |
| Separate point-in-rectangle test `0C37h` is called at `1069h` with X = IY+08 and Y = (IY+06)-16 | `games/PenguinLand/reverse-engineering/ACTOR_INTERACTION_RESPONSE_0C37_IX23_2026-11-19.md` | High (previous static byte signatures provided) |
| Tile-related path near `1550h` writes pending animation state to `C2A2h/C2A3h`; `3528h` passes it to queue `353Bh`; `3581h` services five timed entries | `tools/validate_penguinland_sms.py`; `games/PenguinLand/research/ORIGINAL_SMS_SCROLL_CONTROL_FLOW_2026-11-15.md` | High for byte-pattern/data-flow assertions; exact terrain semantics **not** established |
| Current MSX2 `level01_playable.c` marks tile IDs 0..4 non-solid and every ID >4 solid, while its horizontal/jump physics are provisional | `games/PenguinLand/runtime/level01_playable.c` and `NEXT_SESSION.md` | High (direct source inspection) |
| Existing `world_collision.c` already accepts a 256-entry solidity lookup and mutable WORLD; neither should be replaced by an unrelated renderer | `games/PenguinLand/runtime/world_collision.h`; `docs/reports/PENGUINLAND_WORLD_COLLISION_ADAPTER_2026-11-20.md` | High |

**Critical separation:** sprite/actor overlap, actor-point intersection, and collision with terrain are distinct operations. Do not derive the terrain solid-ID table from `0BEEh` or `0C37h` alone. Equally, tile appearance is not proof that player and egg share the same collision rules.

## Next experiment: isolate SMS terrain semantics

**H0 (simplest starting hypothesis):** a lookup of map-cell attributes or tile classes controls solid/breakable/passable behavior, potentially conditioned on actor/state. This is a search hypothesis, **not** a result.

1. Obtain the exact original ROM in a private, ignored local path; compute `sha256sum` and insist on the documented hash. If absent or mismatched, stop all source-byte claims.
2. Reuse `tools/validate_penguinland_sms.py` and existing reports; avoid repeating the validated 0BEEh / Cameel investigations.
3. Trace callers and callees of the previously identified tile-related instruction span around `1550h`; map the provenance of its tile index, VRAM destination and any terrain class/attribute table. Distinguish bank+physical offset from CPU-visible address, particularly in bank-switched regions.
4. Search level-data readers and their references to each 8×8/16×16 tile class, **before** assigning gameplay labels. Build a candidate table for each relevant original-map cell class: player collision, egg collision, Button 2 interaction, breakage/replacement, and flags.
5. Compare at least three discriminatory cells in Round 01: apparent empty space, ordinary supporting wall/floor, and one interactive/breakable obstacle. Record the same contact under player and egg (where possible); include pre/post terrain bytes and actor 8.8 coordinates, frame numbers, and source ROM addresses.
6. Validate independently: static xrefs + one deterministic Gearsystem/Chimera contact trace, preferably reusing existing captures; only request a new trace if current evidence cannot discriminate.
7. Deliver a machine-readable lookup or classification adapter *only for confirmed cases*, marking all others `unknown` explicitly, plus a branch-local test suite proving that known original cells are not conflated.

### Decision rules

- **Lookup found with unambiguous source and consumers:** generate ROM-hash-gated extractor, tests, decoded classes, and per-actor semantics.
- **Only rendering/metatile table found:** document its physical layout but do not label it collision data; trace gameplay accesses.
- **Collision implemented as positional/rule code without a table:** produce pseudocode and predicate test vectors rather than forcing an artificial ID lookup.
- **Static analysis ambiguous:** add a short dynamic trace/watchpoint discriminating class flags vs coordinates; cap each Gearsystem `debug_step_frame` call at 900 frames.
- **ROM unavailable:** stop before claiming new source-derived constants; publish the reproducible path and continue working from existing validated evidence.

## Agent A integration contract

Deliver separately (1) original-SMS terrain class and collision predicates, (2) original player/egg footprint and fixed-point evolution, and (3) terrain mutation semantics with dirty WORLD/PNT integration. The current `tile_id>4` policy remains temporary. Do **not** replace it globally with a partially inferred table. A first useful delivery can classify only the terrain encountered in the first short puzzle sequence, with unknown cells failing conservatively and reported.

For each verified result include: source-ROM SHA256; physical offset/bank and CPU address; disassembly/signature/xrefs; exact input/output; independent trace or test; confidence; unverified states; and a concise pseudocode implementation proposal.

## Status / limitations

- Repository and historical primary evidence reviewed: **PASS**.
- Dedicated research branch created: **PASS**.
- Source SMS ROM present and SHA rechecked locally: **BLOCKED — absent**.
- New source-ROM scan / graphics extraction / precise solidity classification: **NOT RUN**.
- Production runtime modified: **NO**.
- GitHub Actions launched: **NO**.
- Next milestone: ROM-verified collision predicate and three independently checked Round 01 terrain test vectors.
