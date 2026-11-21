# Penguin Land SMS — terrain class callsite audit, Round 01 metadata risk (2026-11-21)

## Evidence and execution

Input: private user-supplied `Penguin Land (USA, Europe).sms`, length 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310` recomputed from original bytes. All inspected addresses are in fixed bank 0: physical ROM offset = CPU address.

Run locally: `python3 tools/re/penguinland/analyze_terrain_callers.py '/private/Penguin Land (USA, Europe).sms'`.

**Observed PASS:** exactly 20 raw `CD 44 07` sequences at specified offsets, 20 exact post-CALL instruction signatures, 768 decoded initial name-table entries; rejecting deliberately modified ROM based on hash. The code performs **static byte-pattern checks only**. It does not prove reachability or live collision behavior. No GitHub Actions, emulator execution, or production runtime modifications.

## Major implementation-relevant finding: lost terrain attributes

SMS `0744h` obtains `(name_table_word >> 8) & F0h`, i.e. **bits 12..15 of a 16-bit SMS VRAM name-table entry**, following a scrolling-aware name table address calculation at `0766h` and VDP data read at `04F9h`. The special `E0h` result records `C2A6h`, and `C19Ch != 0` makes that result appear zero.

By direct source review of `tools/extract/pack_level01_screen4_g3.py`:
- Source compact level map consists of **3520 16-bit entries / 7040 bytes**.
- Conversion applies `pattern=entry&0x0FFF`, stores **3520 8-bit pattern IDs** in `screen4_g3_pnt_world.bin`.
- The report counts entries with `entry&0xF000`, but does not preserve those bits in the output WORLD.
- `tools/mapper/generate_level01_row_bank.py` independently uses `&0x0FFF` before generating the 3520-byte map.
- `games/PenguinLand/runtime/level01_playable.c` uses a wholly provisional `solid_ids[i]=(i>4)`.

**Established architectural consequence:** the MSX2 *graphical* WORLD is a lossy projection of the 16-bit compact source tile map. The bits that SMS `0744h` queries are not retained **in that one-byte output**. This does *not* prove that the source compact map's upper four bits contain original SMS gameplay classes: their provenance and actual frequency need direct inspection. It does prove that reconstructing original `B0/C0/E0` semantics **from the one-byte world alone is unjustified**.

**Recommended handoff:** preserve a separate logical 32×110 terrain class/flags plane (potentially 4 bits/cell, 1760 B packed) **only if** real original flags are verified. Keep initial mapping and update path explicit, alongside mutable tile edits. Do not change Agent A's renderer or make a 4-bit plane a firm architecture decision before asset validation.

## Direct source-derived caller grouping

20 raw occurrences of `CALL 0744h` validated at the following fixed offsets:

| Group | Calls | Verified post-call behavior |
|---|---|---|
| Paired terrain probes | `07AA,07B7,07E6,07F3` | Store individual samples in `C281h/C282h` and VRAM address `C283h` |
| Player and its state paths | `0D52,0E78,107F,10D0,10DB,11D8,1323` | `AND F0/E0`, context-sensitive branches |
| Secondary/egg actor paths | `1547,15B5,168E,1699,16DA,1755,1777,191D,1A30` | `AND F0/E0`, event/velocity/state branches |

Group labels are based on historical state-handler context and code neighborhoods, not independent execution traces for each call.

### Class-specific branches verified in bytes

- `0D52h`: `AND F0h; CP B0h; JP Z,0E9Eh` in the player pathway.
- `11D8h`: `AND F0h; CP B0h; RET Z; CP E0h`, followed by a check of `C19Ch` before changing state.
- `1547h`: `AND F0h; CP C0h`, and only on matching `C0h` writes `C2A2h=1` and a derived address to `C2A3h`. It is a **queued visual/tile event**, not proof of brick breakage.
- `16DAh`: `AND F0h; RET Z; CP 90h; RET Z` in the secondary actor path.
- `107Fh`: `AND E0h; CP 40h` in a player-related state path.
- Other callers chiefly execute `AND E0h` followed by zero/nonzero branches, velocity changes, or conditional helper calls. Those branches intentionally collapse classes: e.g. `B0 & E0 = A0`.

### Probe geometry from `078Ah-07FDh`

The helper at `078Ah` probes the two horizontal sides of the player actor at `X-5` and `X+5` using `0744h`, saving samples to `C281h` and `C282h`; it can offset probe Y by `-16` depending on the sign of actor field `IY+0Eh`. The helper `07CBh` performs a second pair of directed probes, using a subtype table at `0828h` and direction sign `IY+10h`. These are geometry-dependent terrain queries: they should not be replaced by an undifferentiated per-tile solid boolean without validating equivalence. Byte evidence is direct; exact visual/object meaning of offsets still deserves frame-trace comparison.

## Negative control: the initial *title/startup* map is not Round 01

The prior asset extractor `tools/extract/penguinland_initial_vdp.py` identifies a 0x600-byte initial VRAM name table at physical ROM offset `0x1963C`. Independent extraction here gives SHA-256 `73beb94d6feb925696894a1d4c78547b8f44124bab34a2035f4152e8c7088b22`. **All 768 words have `(word >> 8) & F0h == 00h`**.

Thus this known transfer does **not** provide B0/C0/E0 terrain examples, and using it to infer active gameplay collision behavior would be invalid. Instead recover the *active Level 01* 7040-byte compact source map or trace the SMS runtime name-table generation/loading.

## Decision / next necessary experiment

1. Verify and inspect the existing full compact level map *before* building collision artifacts: count upper-nibble classes `00..F0`, map coordinates, and check whether high flags survive in the source. Record the exact ZIP and inner-file SHA-256. Keep original ROM private.
2. Trace source/meaning of the compact map's high flags back to SMS ROM level records and decompression / map-loading logic. Do not equate native SMS hardware attributes with derived flags absent provenance.
3. Use controlled SMS frame traces for specific cells hit by player/egg and the B0, C0, 90 branches (if encountered) to establish solid/passable/destructible semantics.
4. Produce a *tested* logical collision layer mapping (x,y,actor state) to class/behavior and mutation rules. Only then propose renderer integration to Agent A.

## Confidence and limits

- **High:** all verified immediate byte sequences; actual source ROM identity; loss of bits 12..15 in existing conversion; zero upper nibble in initial startup map.
- **Medium:** exact X-5/X+5 probe semantics based on local arithmetic; actor attribution of indirect paths from historical state map.
- **Unknown:** active Round 01 flag distribution, class-to-solidity mapping, meaning of specific B0/C0/E0 cases in each state, whether compact map high flags preserve original SMS semantics.

Research branch only; no changes to shared status files or MSX2 runtime. New tools and this report are ready for a targeted pull request.
