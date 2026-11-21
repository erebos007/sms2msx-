# H18 — Gearsystem: dynamic 80→90→80 and A0→B0→A0 with exact frame accounting

Date: 2026-11-21 | Agent B | Issues #3/#4 | **Actual original-SMS code execution in instrumented conditions. Not a natural Level01 route.** Agent C owns PR validation/merge.

## Chain of custody and conditions

Private user-provided ROM `Penguin Land (USA, Europe).sms`, size 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310` (rechecked). Gearsystem 3.9.25 in headless MCP with local user-provided SDL3 and sndio runtime, no system installation or GitHub Action. The canonical START01 movie reproduces frame boundary **1497**, player C400 state02 at (136,80), egg C440 state12 at (184,80).

First, actual gameplay VRAM read through Gearsystem MCP `read_memory(area=8,offset=3800,size=1792)` resolves the correct SMS name table with classes 00,20,40,60,70,E0; it is not all zeros. The original Level01 compact 16×55 source map (440B at physical 10000h) contains **only one** 80 macrocell at **(11,36)** and one A0 at **(9,36)**. At boundary 1497 the 28-row visible name table does not contain either class (their source row36 is beyond this initial window). Natural descent to row36 is therefore *still pending*. Do not represent injected tests as naturally reached source macrocells.

### Deliberate emulator interventions (localized, reversible by fresh boot)

**A0 experiment**: stop at baseline frame 1497; patch the high attributes of four name words in the upper-left 2×2 region beginning VRAM **3AA0h** (3AA0/3AA2/3AE0/3AE2) to A0h, leaving each lower pattern byte and other attribute bits unchanged. The source instruction breakpoint `PC=0EC1h` independently establishes the **first sample high-byte address DE=3AA1h** (first name word at 3AA0h). Press Button2 for one input edge, then release. Do not modify original ROM, Z80 program, timer, or player state.

**80 experiment**: fresh baseline; patch four candidate name words starting at 3A9Ch *and adjacent words to the right* on both name-table rows (3A9C..3AA3,3ADC..3AE3) to class80h, preserving patterns/low attribute bits. `PC=0F2Ch` established the second probe's name word high-byte address DE=3A9Dh. Additionally inject egg X position `C447:C448=7800h` (120 px) into RAM, to satisfy the existing `0C1Ch` actor-overlap geometry check against the egg. Original egg Y=80 remains unchanged. This is a **two-variable intervention**, not an unmodified input replay. Button2 edge then invokes the original CPU routines, VDP writes, actor updates, timers and ISR.

The intervention is a debugging tool to isolate code branches. It **does not** establish how an unmodified player reaches the original classes 80/A0, and the injected 80 actor location is not an original macrotile cell.

## Actual per-frame measurements / four-word VRAM readbacks

### A0→B0→A0

| Frame boundary | VRAM four little-endian words | C29D | Player state C401 | Egg state C441 |
|---:|---|---:|---|---|
| 1497 | A104 A105 A106 A107 (injected class A0) | 00 | 02 | 12 |
| **1498** | **B114 B115 B116 B117** (original code wrote B0) | **20h =32** | 02 | 12 |
| 1499 | B114 B115 B116 B117 | 1Fh=31 | **03** | 12 |
| 1528 | B114 B115 B116 B117 | 02h=2 | **02** | 12 |
| 1529 | B114 B115 B116 B117 | 01h=1 | 02 | 12 |
| **1530** | **A114 A115 A116 A117** (original code restored A0) | **00** | 02 | 12 |

Between 1498 and 1530, countdown progressed exactly once per displayed frame, with no scroll pause; **32 elapsed frames, 32 service invocations**. The transient high nibble in name words really is B0h, and restoration is not merely a timer-byte change. Exact player transition state02→03 occurs at boundary1499; transition back to state02 at 1528. Source telemetry SHA-256: `8352389b55693c930af629f95b609ad4c0c7563e4d1b673ceb7dbced340deb28`.

### 80→90→80

| Frame boundary | VRAM four little-endian words | C29C | Player state | Egg state |
|---:|---|---:|---|---|
| 1497 | 8104 8105 8106 8107 (injected class80) | 00 | 02 | 12 |
| **1498** | **9110 9111 9112 9113** (original code wrote 90) | **20h=32** | **04** | **13** |
| 1499 | 9110 9111 9112 9113 | 1Fh=31 | 04 | 13 |
| 1510–1518 | 9110 9111 9112 9113 | **14h=20 unchanged** | 04 | 13→12 at 1510 |
| 1538 | 9110 9111 9112 9113 | 01h=1 | 04 | 12 |
| **1539** | **8110 8111 8112 8113** (original code restored 80) | **00** | 04 | 12 |

Nine frame transitions (1510→1511 through 1518→1519) left C29C unchanged and correspond to **C15A=1** on frames 1510–1518. When C15A deactivates, service resumes. Hence restoration occurred after **41 displayed frames** = **32 serviced invocations + nine scroll-paused frames**. Original static H11 asserted 32 service invocations; the dynamic test now confirms this counting model and isolates scroll-dependent wall-time extension. The initial class90 name words and the subsequent class80 name words are byte-verified from emulator VRAM. Source telemetry SHA-256: `1b17d39d7cb7735bea5c42aa66106456c74ce0ff2102967ea288033bc574eb02`.

The exact physical nature of the egg state13 response (traversal, bounce, or special passage) is not yet established; the **state transition itself is observed**. Likewise no claim of a universal solid/non-solid meaning is made.

## Automated integrity check

`python3 tools/re/penguinland/verify_h18_dynamic_overlays.py h18_a0_live.json h18_80_live.json --output analysis.json`

The analyzer checks original ROM hash tags and instrumented provenance, contiguous frame indexing, four-word name-table class phases, tick count, restoration frames, no timer jumps, and exactly nine C15A-associated blocked timer decrements. Executed locally on recorded captures: **PASS**. Manifest analysis SHA-256 `4b0e889f4edef82bb60ebd0f009ebbd0e9e276987223a1ad427a3e057e38e78d`. No user ROM, full RAM dumps or emulator binary committed.

## Next steps, retaining user order and other P0 investigations

1. **Natural reachability (unfinished priority 1):** produce deterministic unmodified-input route from Level01 spawn through scrolling to original source macro row36, ideally with save state before cells (11,36),(9,36). Verify VRAM source-to-screen mapping and capture same 2×2 words and actor-state changes without memory injection. This remains necessary for a faithful gameplay acceptance.
2. **Timing priority 2 (this isolated case achieved):** service ticks vs actual frames with and without C15A; test whether the same nine-frame pause occurs naturally and measure input-to-event latency at actual terrain contact.
3. **Class40 priority 3:** initial visible VRAM has class40 at 8×8 cells (18–19,18–19), matching source macro (9,9). Trace 0F57h→actor23/24/25→name block00 with real inputs, and measure its timer in displayed frames.
4. **C0 / collisions priority 4:** monitor 1547h,3528h,3581h,238Dh and player/egg 0744h readbacks, matching C19C and scroll state. Do not convert class nibble directly to universal solid bool.
5. Share partial actor- and state-specific rules with Agent A, preserving WORLD/PNT dirty synchronization; no runtime edits from B.

**Confidence HIGH** for actual emulator original-code writes, timers, scroll pause and observed state transitions in instrumented context. **UNKNOWN** for natural reachability and all unobserved collision consequences. Agent C reviews/merges; B does not merge or trigger Actions.
