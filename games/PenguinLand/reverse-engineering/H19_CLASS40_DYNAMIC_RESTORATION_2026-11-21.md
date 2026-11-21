# H19 — Dynamic correction to H12: class40 is transient 40→60→00→40 in tested context

Date 2026-11-21 | Agent B | Issue #4 (and #3) | **Original SMS Z80 execution; VRAM-instrumented initial contact, not natural Level01 route.** Agent C handles review/merge.

## Original source / controlled intervention

- Original private SMS ROM verified SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`; 128 KiB. Gearsystem 3.9.25 headless MCP with user-provided SDL3/sndio local extraction; no Actions, no MSX2 code changes.
- Canonical START01 boot to frame1497, source player state02 and egg state12, unchanged RAM/positions.
- To isolate the branch, rewrite the **high attribute nibble** of 2×2 existing SMS name-table words at VRAM address `3A9Ch` and second row `3ADCh` to class40h. This replaces the original class20 in that local name table; original ROM itself and actor RAM remain unmodified.
- Press Button 2 exactly once and release. The **real SMS code** executes, without altering its actor dispatch or timer. No natural input route to source macro (9,9) is established by this intervention.

## Actual Gearsystem observations

| Frame boundary | RAM actor slot C4C0 state | C4E7 timer | Four name words at targeted 2×2 | Terrain class |
|---|---|---:|---|---|
| 1497 (injection before input) | 00 | 00 | 4104 4105 4106 4107 | 40 |
| **1498** (Button2) | **24** | **40h=64** | 4104 4105 4106 4107 | 40 |
| **1499** | 24 | 3Fh=63 | **6100 6100 6100 6100** | **60** |
| 1561 | 24 | 01h | 6100 6100 6100 6100 | 60 |
| **1562** | **25** | **00** | **0130 0131 0132 0133** | **00** |
| **1563** | **00 (slot freed)** | 00 | **4108 4109 410A 410B** | **40 restored** |

C15A remained zero throughout recorded samples (no scroll delay). From frame1498 timer64 to frame1562 timer0, the state24 timer is serviced for **64 frames**, as H12 statically anticipated. However H12's description of that tile clear as permanent is contradicted by the subsequent **state25 restoration one frame later**, on frame1563. The 00h phase is a **one-displayed-frame** transient in this instrumented run. State 23 is allocated internally at 0F57h and handled into state24 within the first observed frame; it did not appear in the frame-boundary snapshots.

**Critical correction:** The source-faithful behavior for this path is **40→60→00→40**, *not* class40→00 permanent. The intermediate 60 stage matters for terrain collision and graphics semantics; do not remove 40 from the WORLD persistently based on H12 alone. This is a path-specific observed outcome; other mutations or collisions in the real level could change it.

## Z80 static corroboration

- Branch `0F57h` allocates actor state23 at C4C0/C500/C540; handler `196Ah` initializes state24 (timer `(IY+27h)=40h`) and its sprite/motion.
- Handler `19DBh` decrements timer; on zero at `19FDh`, state becomes25 and descriptor 00h is written through `237Dh`.
- Handler **`1A1Fh`** for state25 continues with geometry checks and, on the exercised path near `1A68h`, uses `LD A,02h; CALL 237Dh` then clears `(IY+01h)=0` (slot freed). Descriptor02h pointer table `242Fh` yields `2457h` with words `4108 4109 410A 410B` (class40). This is the missing restoration path in H12. The test did not prove every branch of 1A1Fh always restores class40; the conditional path should be traced at other coordinates.
- The class60 intermediate is directly observed at frame1499, though its writer PC remains to be instrumented with a write breakpoint. Treat its code attribution as outstanding, not inferred.

## Validation

Local capture `h19_class40_actor.json` SHA-256 `eecf1883da4057ec74ae30948a96beadd2b02c0e3ba44f12a39cda4654446fdb`; frame-indexed emulator VRAM and RAM observations. `python3 tools/re/penguinland/verify_h19_class40_cycle.py capture.json` independently checks trigger+state24, class60, timer count, class00, state25, subsequent class40 restoration and freed actor record. **PASS** against original live capture. Source ROM and mutable memory snapshot not published.

## Agent A / C integration warning and outstanding priorities

- **Agent C: H19 supersedes H12 (PR #19)** specifically on the *permanent* clearing claim. Preserve H12's correct 23→24→25 state chain, 64 tick count and code00 write, but require **follow-on state25 code02 restoration** for fidelity.
- **Agent A:** do not implement irreversible class40 deletion on the sole strength of H12. Model class40→60→00→40 conditional lifecycle, actor slot and 64 tick clock, with hooks for future overlapping actors/geometry conditions. Visual and logical WORLD updates must remain synchronized and mutable.
- **Priority 1 unfinished**: naturally reach original source macro (11,36) and (9,36), or equivalent without modification. Both are unique 80/A0 occurrences in initial Level01; no route yet found.
- **Priority 2 achieved in instrumented scenarios**: 32 service invocations for 90/B0 (B0 restored after32 displayed frames; 90 after41 with nine C15A frames), and 64 class40 timer invocations in no-scroll scenario.
- **Priority 3 dynamic partial completed**: 23→24→25, real tile clears/restores with an injected class40; natural class40 contact still pending.
- **Priority 4 active**: C0→60→00 event, actor collision predicate, E0/C19C dynamic effects not validated in this local session.

**Confidence HIGH** on logged original emulator output and ROM code attribution for state25 restoration; UNKNOWN on natural reachability, intermediate class60 writer and generality of other state25 paths. No actions, merges or published ROM.
