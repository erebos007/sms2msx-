# H27 — Natural Level01 descent to Y144; special-macro Button2 eligibility screening

2026-11-22 | Agent B | Issue #4 | Original SMS ROM (131072 bytes), SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. **No RAM/VRAM/ROM patches and no special-class dynamic branch hit.**

## Source ROM facts

Level01 source packed macros: ROM physical 10000h, 16 columns ×55 rows, two 4-bit codes per byte, high nibble first; record SHA-256 `7b0a0e0323f1ff81e612e87e988dceb85b3bb96c93473377ebfdb6d22659b99f`.

On ROM source **(9,9) = class40**, but its immediate horizontal macro-neighbors **(8,9) and (10,9) are both class00**; the macro above (9,8) is class20. Since H24 rejects a zero-class **first sample** before selecting an adjacent target macro, (9,9) **is not a straightforward natural Button2 class40 trigger in the unmodified initial terrain** (subject to H24's exact player alignment/VRAM rolling and subsequent mutations). Source class40 at (6,22), (5,33), (7,33) **each has class20 macro-neighbors on both sides**, making them more relevant candidates, but upper neighbor also has class20, triggering the H24 overhead gate unless that upper tile becomes empty or geometry bypasses the overhead check. At (1,29), (2,29), (13,29), (14,29), (5,38), (2,43), (3,43), (6,47), (7,47), at least one lateral neighbor is nonempty.

Unique source **A0 at (9,36)** and **80 at (11,36)** have class20 neighbors on both sides; both upper neighbors are class00 in the original source. Thus in contrast to isolated 40 at (9,9), the rare 80/A0 blocks have promising static preconditions once row36 is reached. **These are necessary initial-map conditions, not proof that actor positioning or original Z80 gates are satisfied.**

Static macro-level screen only: the H24 first sample is read at player position aligned to 16 px and actual SMS scroll-relative VRAM; the initial level macro-neighbor screening does not cover dynamic edits, exceptional B0/A0 first-probe branches or VDP ring-buffer wraps. Do not equate map adjacency with universal reachability or collision.

## New input-only Gearsystem navigation, reproducible from original START01 1497-frame boot

Boot input sequence (original older START01, **not** the separate 3020-frame Chimera movie):
- wait686, hold Button1 12/release+wait111; hold Button1 12/release+wait344; hold Button1 8/release+wait324: boundary1497, player state02, X=8800h=136, Y=5000h=80, C15B=00, C421=0.
- hold Right **3 frames**, release: player **X≈136.38,Y80, C421=1**, confirms direction field switched without synthetic edits.
- hold Button2 **1 frame**, release: player state04, **C292=1**, **C290=3AA4h** (new target to the right, distinct from earlier C290=3A9Ch left-facing baseline).
- wait **68 frames**: player state02, C292=0, target destruction completed.
- hold Right **45 frames**, release: player state03, **X154.5,Y111.62**.
- wait **65 frames**: player state02, **X154.5,Y128**, C15B=0.
- from same natural Y128 checkpoint (verified `save_state/load_state` in same Gearsystem instance):
  - hold Button2 1 frame while still facing right: **no C292 activation**; wait75 no mutation, player remains at X154.5/Y128.
  - then hold Right **50 frames**: player state02, **X196,Y144**, no special class timer; wait50 → X203.5/Y144. This establishes **natural player descent through source map to Y144**. No 0F57/0F8E/0F6D trap or new class40 mutation claimed.
  - alternative restored checkpoint: hold Left **2 frames** to X154.31, direction C421=0; hold Button2 **1 frame**: **C292=1, C290=3C20h, player state04, X152,Y128**. This is a second ordinary class20 target and supports H24's direction-dependent action path; **not** a class40 trigger. The longer follow-up was interrupted by the runtime deadline, so no final per-frame phase claim for this second target.

**Experiments that do not progress:** after the earlier left-oriented row10 opening, player reaches X117.6875/Y96 but Left100 or Right100 remains constrained; a second Button2 from Y96 leaves C292=0 (tested for 85 further displayed frames). This is a local input dead end, not a general statement about the level.

The initial source (9,9) class40 block is at screen X144..159/Y144..159, with four name words at **3CA4h,3CA6h,3CE4h,3CE6h** and was present in the no-patch initial VRAM. Current Y144 natural position is X196–203.5 (not touching that block). No PC=0F57 witnessed.

## Local verification and trace custody

Original-ROM audit of 15 special macro positions and natural log assertions: **PASS**. `tools/re/penguinland/verify_h27_special_macro_candidates.py` verifies exact original ROM and map SHA, counts and neighbors; optional logs verify direction-right C290=3AA4, natural Y128 and Y144 and leftward C290=3C20.

Private input-only run logs:
- `probe_p1_direction_right.log` SHA-256 `cef01e0073d7834106417be4e4f522271cd16e5790688c3db462111e65ced8fc`
- `probe_p1_y128_actions.log` SHA-256 `24acf55fe255b77b7599faf2d9c83f73f6973113b3f07093fd6306b2839f3d5b`
- `probe_p1_second_opening.log` SHA-256 `76670287aa4de4dabcb01f46c881157df9182ae0c971e86fc162d1c86dc70230` (this run reached deadline during last variant; partial outputs only).
These remain local, not published with private ROM or state bytes. Source-only test script and report committed.

## Agent A P1 / coordination

- **P1 exact C15B/IY+21** from H26 has been directly measured at 0EB2 (both 00) for the genuine original frame1497 Button2 contact. Here C421 additionally switches **0→1 by a natural Right input**, and subsequent right-facing Button2 changes mutation target **3A9C→3AA4**. This is independent natural behavioral corroboration of H24's side gate.
- **P1 natural 40/80/A0** remains **UNRESOLVED**. Prioritizing isolated macro40 (9,9) for an actual `0F57` interaction was counterproductive: it lacks a nonempty first sample on either horizontal macro-neighbor in the original source layout. Prefer (6,22) or (5,33)/(7,33) after clearing overhead terrain. Unique (9,36) A0 and (11,36) 80 still require authentic descent to source row36.
- Record actor X/Y in 8.8, direction C421, scroll C15B, C19C, first+second name attr and overhead attr on every future special breakpoint. Save the exact Gearsystem state before final Button2 press, but note MCP save slots exist in-process only until proven otherwise.
- The source macro-screen is not a physical collision specification: retain actor-specific rules, H19 conditional state25 class40 restoration, H23 class20 animation and H25 egg collision hypotheses.

**Confidence HIGH**: original ROM map and name-table coordinates, direct Gearsystem no-patch inputs and RAM states. **Inference MEDIUM**: practical button2 viability of candidate macrocells inferred from H24; **UNKNOWN** actual no-patch special trigger. No Actions, merges or Agent A runtime edits.

## H27 continuation: second class20 opening on the rightward route, reaches Y160

An additional fresh original-SMS, input-only Gearsystem sequence from the **same canonical 1497-frame state** extends the right-directed route:

```
RIGHT 3 frames; Button2 1 frame; WAIT 68;
RIGHT 45; WAIT 65; RIGHT 50
# boundary at Y144: state02 X196.0, Y144.0, C15B=00, C421=1
Button2 1 frame
# player state04 X200,Y144; C292=1, C290=3CB4h, C29C=C29D=0
WAIT 70
# player state02 X200,Y144; C292=0
RIGHT 60
# player state02 X218.5,Y160; C15B=00, C292=0
WAIT 70
# player unchanged at X218.5,Y160
```

This is **the second genuinely input-triggered class20 mutation on this rightward descending route** (the earlier leftward branch gives another independently observed target), at name word base `3CB4h`; no 0F57/0F6D/0F8E hit is asserted. The last 70-frame idle result was recorded, even though the external command wrapper reported a wall-time limit afterward: rely on actual log lines, not the wrapper status. The source macro corresponding to target `3CB4h` is at SMS name row 18, column 26, which is in a solid class20 platform to the right of source macro class40 (9,9).

Local trace `probe_p1_y144_deeper.log` SHA-256 `b5ff4ee36eaec81b0b49c01fc6f0763b068491e830189978926c137fac6397fe`. No continuous frame-by-frame VRAM trace at this third mutation, and no 40/80/A0 natural trigger. The next step is to decode the **overhead class20** at the Y160 right-neighbor geometry and find a different entry orientation or dig path; do not keep pressing Button2 at a geometrically blocked cell.
