# Review of the Penguin Land SMS-to-MSX2 Porting Guide

Date: 2026-11-15  
Source reviewed: user-provided `penguin_land_sms_to_msx2_porting_guide.md` (666 lines)

## Executive assessment

**Verdict: useful as a topic checklist and an alternative rendering proposal; not usable as an implementation guide in its current form.** It does not provide a working end-to-end port, verified conversion tools, ROM asset offsets, a build, or a gameplay test. Two of the three embedded Python programs fail compilation as supplied; the ROM setup script compiles but has runtime errors. Several Z80/MSX2 hardware details are incomplete or incorrect.

The document adds little that is genuinely new to SMS2MSX's current architecture. The main useful ideas are:
- split the source ROM into physical banks and preserve a byte-identical reconstruction invariant;
- treat graphics, sprites, audio, input, banking and save storage as explicit hardware translation boundaries;
- consider V9938 Graphic 3 / BASIC SCREEN 4 as an alternative tile-oriented renderer;
- use a conversion pipeline that reports colour and sprite constraints rather than silently assuming fidelity.

The existing SMS2MSX work is materially further along in several areas: the shared Gearsystem lab is now operational in Actions, the MSX2/V9938 backend and SCREEN 5 HMMM/CPU-stream paths have measured openMSX evidence, and Penguin Land has a ROM validator and substantial static reverse-engineering notes. The guide should inform a review checklist, not replace those results.

## 1. Relationship to the existing SMS2MSX architecture

The guide's proposed hardware abstraction layer is directionally compatible with the project split:
- game-specific behavior and original-ROM semantics belong under `games/PenguinLand/`;
- reusable SMS analysis, input, scenario and evidence services belong in the shared Core;
- V9938 ports, VRAM banking, display modes, VDP commands and MSX interrupts belong in the MSX2 backend.

However, the guide assumes that the original Z80 game logic can largely be reused unchanged and that only peripheral accesses need translation. That is not established. The SMS and MSX2 share a Z80 ISA, but the original program's address map, interrupt vectors, mapper registers, RAM mirrors and timing assumptions are part of its behavior. They require explicit recovery and adaptation before code can be reused safely.

The guide's `sjasmplus` proposal is also not a reason to replace the pinned z88dk 2.5 toolchain. A separate assembler could be introduced for a well-defined reverse-engineering task, but it would need a pinned version and a tested CI role. The byte-exact split/rebuild invariant can initially be implemented in Python without adding a second assembler.

## 2. Technical audit

### 2.1 ROM preparation and disassembly

The byte-exact reconstruction idea is sound and should be retained as a quality gate for any source-level disassembly. It prevents labels, code/data classification and instruction edits from silently changing unrelated bytes.

The supplied implementation is not yet suitable. The setup script compiles, but:
- `rom_path = sys.argv` assigns the complete argument list rather than the first filename.
- `struct.unpack("<H", ...)` returns a tuple; the code formats that tuple as an integer checksum.
The two converter scripts do not compile as supplied because their pixel-array initializers are malformed; they also contain further scalar/list and CLI argument defects.
- `num_banks = len(rom_data) // 0x4000` silently ignores a partial final bank instead of rejecting an unsupported ROM size.
- the mapper-write scan is a byte-pattern scan, not instruction-aware analysis. It can match data and cannot establish the runtime logical address of a physical ROM-bank offset.
- all physical banks numbered 2 through 7 are emitted at the same logical `ORG $8000`. The generated assembly therefore does not provide eight independent, correctly addressed bank images.
- the output-path conventions in the generated `SAVEBIN` statements and the verifier need to be tested together.

More fundamentally, the script splits and re-includes raw binary data; it does not disassemble Z80 code. The proposed AI disassembly phase still needs a real code/data map, instruction boundaries, control-flow evidence, relocation policy and explicit unresolved-data ranges.

**Reusable contribution:** a generic ROM intake tool should validate exact size, header candidates, SHA-256, physical bank boundaries and copier-header handling; emit a manifest and bank files; and provide a deterministic byte-for-byte reconstruction test. Mapper writes should be identified by disassembly/control-flow analysis and then verified dynamically, not by raw byte search alone.

### 2.2 Memory map, cartridge banking and vectors

The guide correctly identifies the broad SMS three-window banked ROM model and the MSX ASCII16 windows, but its integration instructions omit essential execution constraints.

- An MSX cartridge normally starts through its cartridge header at `$4000`; the MSX BIOS occupies page 0 in the normal system configuration. SMS reset/IRQ/NMI vectors at `$0000`, `$0038` and `$0066` cannot simply be copied there and expected to execute as cartridge code.
- The final prompt only explicitly replaces SMS writes to `$FFFE/$FFFF`. The Sega memory-control/bank registers occupy `$FFFC-$FFFF`; all observed uses, including `$FFFD`, must be classified. On MSX, these addresses are in the system area and `$FFFF` is especially significant to slot selection.
- ASCII16 has two switchable 16 KiB windows: `$4000-$7FFF` selected through writes in `$6000-$6FFF`, and `$8000-$BFFF` selected through `$7000-$7FFF`. A routine executing in a window must not switch out the bank containing its own next instruction. The bank-switch trampoline and fixed-code placement need an explicit design.
- The guide mentions ASCII16 with battery SRAM as if it were a single generic capability. SRAM variants are mapper/hardware-specific; the SRAM-select bits and writable window depend on the cartridge implementation. The project must select and document a concrete mapper/SRAM variant before implementing level-editor saves.
- SMS work RAM is 8 KiB at `$C000-$DFFF`, with address mirroring to account for. MSX page 3 is not an unconstrained 16 KiB scratch area: the BIOS/system work area begins at `$F380`. Every original RAM reference, stack use and mirror assumption must be mapped before choosing a new layout.

**Required work:** create a game-specific memory/banking contract from actual ROM writes and runtime traces. Keep mapper models generic in the Core, but keep the selected mapper, bank map, SRAM semantics and relocation patches in the game/cartridge profile.

### 2.3 Video mode: the guide proposes a different renderer

The guide selects V9938 Graphic 3, known as BASIC SCREEN 4. The current SMS2MSX renderer is based on Graphic 4 / BASIC SCREEN 5, including HMMM and CPU-stream paths. These are not interchangeable modes.

| Property | Graphic 3 / SCREEN 4 (guide) | Graphic 4 / SCREEN 5 (current backend) |
|---|---|---|
| Representation | 8×8 pattern/name tables | Bitmap |
| Resolution | 256×192 | 256×192 or 256×212 |
| Background colour model | Two colour codes per pattern raster (per 8-pixel row) | 16-colour indexed pixels |
| VRAM per screen | 16 KiB | 32 KiB |
| VDP command engine | HMMM is not a supported/guaranteed operation in G3 | HMMM supported |
| Sprite mode | Mode 2 | Mode 2 |

Graphic 3 may be useful if the extracted Penguin Land art fits its per-raster two-colour constraint and a tile-based renderer wins on measured CPU/VRAM costs. But it is a lossy conversion for any source tile row containing more than two colours, unless the art is split or approximated. SMS tiles are 4bpp and can contain up to 16 palette indices per tile. The guide's converter chooses two frequent colours and assigns other pixels by numeric palette-index distance; that is not a perceptual colour metric and does not guarantee faithful output.

Graphic 3 also divides its 768 pattern definitions into three vertical screen regions of 256 patterns each. A real converter must allocate and deduplicate patterns per region, account for palette selection in the SMS name-table attributes, and build the complete tilemap. The guide only sketches pattern conversion. It does not convert the name table, priority/palette attributes, scrolling ring buffer, or all horizontal/vertical flip combinations. It emits horizontal-flip data but not vertical or combined flips.

The current SCREEN 5 path has already passed controlled HMMM, VRAM bank-isolation, atlas upload and CPU-stream tests in openMSX. Do not replace it with Graphic 3 based on this guide. Keep SCREEN 5 as the primary path; a Graphic 3 prototype is justified only if a representative asset audit demonstrates a material fidelity or performance benefit.

### 2.4 V9938 register and address defects in the supplied HAL

The register table contains at least three important errors:

1. Graphic 3 requires mode bit M3=1 in R#0 (bit 1) and M2=0 in R#1 (bit 3). The guide writes R#0=`$04`, which sets M4, not M3; that value does not select Graphic 3 as its comment claims.
2. R#8=`$0A` sets VR=1 but also SPD=1. The V9938 manual defines SPD=1 as disabling sprite display. To select the 64K×1/64K×4 VRAM organization while leaving sprites enabled, the relevant value is `$08`, subject to the rest of the chosen mode configuration.
3. R#1 bit 5 is IE0, the horizontal-scanline interrupt enable; the guide labels it as VBlank IE0. The VBlank hook is a BIOS interrupt integration point and must not be confused with the VDP line-interrupt enable.

The selected R#9 value `$00` requests 192-line NTSC timing. R#9.NT selects PAL/NTSC timing for RGB output, so this cannot be treated as a universal MSX2 initialization value without a machine/video-standard policy.

The VDP palette byte order in the guide is correct: first byte contains RRR and BBB nibbles, second byte contains GGG. The SMS CRAM extraction `--BBGGRR` is also correct. A simple 2-bit-to-3-bit channel expansion can use the values 0, 2, 5, 7, but that lookup is absent from the supplied script and should be validated against actual target output.

There is also an unresolved palette-capacity mismatch: SMS CRAM contains 32 entries (16 background plus 16 sprite colours), while the V9938 exposes 16 palette registers. The guide converter loops over 32 source entries and therefore emits 64 bytes, but `VDP_Load_Palette` writes only 32 bytes (16 V9938 colours). No 32-to-16 remapping, palette sharing, palette swapping or frame-specific policy is specified. This is a real fidelity issue in both SCREEN 4 and SCREEN 5, not just a bug in the Python script.

The address helper always writes R#14=0. It can therefore address only the first 16 KiB bank. The V9938 uses R#14 bits A16-A14 to select the VRAM bank; a 128 KiB backend needs an explicit bank/high-address input. A 16-bit HL value alone cannot represent the full 17-bit VRAM address space.

The helpers also execute unconditional DI/EI pairs. They can unexpectedly re-enable interrupts when called from a context that entered with interrupts disabled. The shared backend should use an explicit interrupt-state contract and serialize VDP control-port sequences so an interrupt cannot split the two-byte register/address latch protocol.

### 2.5 Sprite conversion

The high-level proposal to use Sprite Mode 2's per-scanline colour table and CC overlay capability is worth retaining as an experiment. The implementation is incomplete:
- the sprite decoder contains a syntax error and the colour-ranking variables are lists where scalar palette indices are required;
- it emits pattern and colour data but no complete SAT/runtime upload path;
- rows with more than two non-transparent colours are approximated, with no quality metric;
- the CC bit enables OR composition where sprite pixels overlap. The generated base and overlay masks are mutually exclusive, so they do not use CC to synthesize an OR-combined colour;
- the V9938 has 32 active Mode 2 sprites, with at most 8 on one scanline. SMS has 64 sprite entries, also with a per-line limit of 8. Doubling sprites for overlays can therefore exhaust the MSX total-sprite budget even when the per-line limit is respected.

The converter must report per-frame sprite count, per-scanline occupancy, overlay expansion and colour error. A game-specific sprite scheduler may need to use background tiles or software composition for selected actors.

### 2.6 Input, interrupts and audio

**Input:** The PSG port addresses and general approach are plausible: MSX PSG register 14 is input port A, register 15 is port B, and the keyboard matrix rows can be read from the BIOS NEWKEY buffer. The cursor-key positions in row 8 and F1 in row 6 match the MSX2 Technical Handbook. The M-key position is keyboard-layout dependent and should be verified for the target machine. The input routine must preserve the register contract of the original `IN A,(n)` call; the supplied routine clobbers B and unconditionally enables interrupts.

**H.TIMI / pause:** H.TIMI is the five-byte BIOS VBlank hook at `$FD9F`. Existing hook contents should be saved and restored, and a prior hook should be chained when required. The hook receives A containing VDP status register 0; the handler must preserve A for the BIOS. The supplied handler changes A without saving it and does not show a hook backup/chain. The SMS pause button is an NMI source; mapping F1 to a pause state is reasonable, but calling the original NMI handler as a normal subroutine is safe only after its entry/exit contract has been inspected.

**PSG audio:** The SN76489-to-AY conversion is not implemented. The data-byte path returns immediately, so tone periods are never updated. The latch/data protocol, all three tone channels, noise, mixer and volume behavior need a stateful adapter. There is one useful mathematical simplification: on NTSC SMS, SN76489 tone frequency is (3.579545\,MHz/(32N)); on MSX AY, it is (1.7897725\,MHz/(16N)). The divisor N is therefore directly reusable for tone channels when clocks match; no lookup-table conversion is needed for the tone period itself. Noise generation and volume response are not identical and still require deliberate approximation or emulation. PAL SMS uses a 3.546893 MHz system clock, so timing/pitch must be measured separately.

**FM audio:** YM2413 writes can use MSX-MUSIC ports `$7C/$7D`, but MSX-MUSIC is optional on MSX2 and cannot be assumed present. The guide's `Has_MSX_Music` byte is never populated or consulted. The backend needs a capability-detection policy and an AY-only fallback.

## 3. What should be capitalized in SMS2MSX

Do not copy the supplied scripts. Extract the following specifications and build tested, game-independent tools only where the second use case is clear:

1. **ROM intake / bank inspector:** header and size validation, hashes, bank extraction, bank-map manifest, mapper-write candidates and exact byte reconstruction.
2. **Graphics asset pipeline:** generic SMS 4bpp tile/sprite decoders; target-specific encoders; explicit palette mapping; tile flip variants; tilemap conversion; colour-loss metrics; sprite/scanline budget reports; deterministic output hashes.
3. **Hardware capability model:** target display mode, VRAM size, sprite mode/budget, PSG and optional FM presence, cartridge mapper/SRAM type, video standard and input device mapping.
4. **HAL contract:** specify register preservation, flags, interrupt state, timing, memory side effects and hardware capability requirements for every translated operation. The adapter must replace/redirect original hardware accesses; it is not enough to provide routines that the original code never calls.
5. **Conformance scenarios:** use Gearsystem for the original SMS behavior and openMSX for the MSX2 target. Each transition must be observed and verified (screen, RAM, CPU/VDP evidence), not inferred from a sent button or fixed delay.

Keep the ROM-specific offsets, symbols, RAM map, mapper behavior, sprite meanings and scenario predicates in `games/PenguinLand/`. Promote only tested decoders, encoders, input services, trace formats and backend primitives to the shared Core.

## 4. Recommended Penguin Land porting sequence

1. Finish the ROM memory/banking/interrupt map from static analysis and Gearsystem traces. Identify every access to `$FFFC-$FFFF`, all RAM references and all code that depends on vectors at `$0000/$0038/$0066`.
2. Extract real graphics/palette/tilemap/sprite regions and produce a source-asset inventory. Quantify tile-row colour counts, background palette use, flip variants, sprite totals and per-line occupancy.
3. Keep the current SCREEN 5 renderer as the reference implementation. Only then make a small Graphic 3 prototype using representative assets and compare visual error, VRAM footprint, CPU time and update cost. Do not change the primary mode until the experiment shows a clear win.
4. Define input, pause, audio and SRAM contracts independently. Implement the simplest faithful baseline first; document optional MSX-MUSIC and mapper-specific SRAM as capabilities, not assumptions.
5. Obtain a playable functional baseline with deterministic Gearsystem/openMSX scenarios. Record frame timing, CPU cost, VDP command counts, bytes transferred, missed VBlank deadlines and visual/state mismatches.
6. Optimize only measured hot paths. Candidate techniques include offline asset conversion, pattern/tile deduplication, precomputed flip variants, lookup tables for expensive transforms, dirty-region updates, batching VDP writes and choosing HMMM versus CPU-stream by workload. Each optimization must preserve the scenario corpus and be compared against the baseline.

The guide itself does not contain a novel, undocumented Z80 optimization or a measured performance technique. Its main value is as a list of subsystems to investigate. The project's existing HMMM/CPU-stream work is already a more concrete performance foundation.

### Additional optimization leads found during the cross-check

These techniques are not in the supplied guide. They are documented by long-time MSX/Z80 developers and should be treated as candidates for measurement, not blindly applied:

- **Fast 16-bit counters:** the MSX Assembly Page demonstrates a 16-bit loop built from an inner `DJNZ` and an outer 8-bit counter. Its steady-state inner loop costs 14 T-states, versus 28 T-states for a conventional `DEC DE / LD A,D / OR E / JP NZ` loop. It is useful for long fixed-count loops but consumes registers and makes iteration counts less obvious.
- **Unroll VDP command parameter writes:** a 15-byte command block sent with `OTIR` can be emitted as 15 `OUTI` instructions. The cited analysis estimates about 21% less transfer time (5 T-states saved per byte except the last). The VDP's indirect register mechanism via R#17 and port $9B also avoids repeatedly sending register-number/value pairs.
- **Partially unroll `LDIR`:** a 16-`LDI` sequence plus `JP PE` can be about 19% faster for large transfers, with a break-even around 21 bytes. The generic version uses a self-modifying jump offset; it must be copied to writable RAM or adapted if the source code resides in ROM. It only applies safely when the count/tail is handled correctly.
- **Batch HMMM geometry:** measured V9938 results show that many small copies cost more than a single larger copy. In the cited 60 Hz, sprites-off example, one large HMMM moved 3616 bytes per interrupt, compared with 2080 bytes for 8×8 copies and 2944 bytes for 16×16 copies. The article attributes much of the penalty to X size. Prefer merging adjacent rectangles when the visual dependency and source layout permit it.
- **Use HMMV for solid fills:** a single-colour clear/fill should use HMMV rather than HMMM; the cited measurements show HMMV can be around four times as fast as LMMV and twice as fast as HMMM in the tested conditions. This is a potential win for blank/solid tiles and cleared regions.
- **Exploit command/CPU parallelism carefully:** the VDP command engine is asynchronous. The CPU can do useful work while a command runs, but should not read/write the same VRAM region concurrently. Wait for S#2.CE before reusing the command engine or accessing an overlapping region.
- **Respect VRAM access timing:** measured V9938 safe intervals are around 15 Z80 T-states in SCREEN 4/5 with display and sprites enabled. VATT measurements also show that timing depends on mode, display and sprite enable state. openMSX can be 1–2 T-states more optimistic than real hardware in default conditions; a test that barely passes in openMSX is not sufficient proof for a physical MSX2.
- **Benchmark both 50 and 60 Hz:** the VDP command engine has a different per-interrupt budget at 50 and 60 Hz, and the 60 Hz VBlank interval is shorter. The cited command-speed measurements also show fewer bytes per interrupt at 60 Hz. A runtime budget should be expressed in both frames and elapsed time, with explicit PAL/NTSC profiles.

These findings are relevant to the current SCREEN 5 path, not a reason to adopt Graphic 3. The immediate candidates for our existing code are command-block unrolling, HMMM rectangle coalescing, HMMV for solid regions, and VDP/CPU access ownership. Each must be benchmarked against the current validated scheduler and checked on a real V9938 where timing margins are small.

## 5. Open questions before implementation

- Which ROM offsets contain the actual background tiles, sprite patterns, palettes, tilemap and level editor data?
- Does the game use both SMS background palettes, and how many distinct colours occur per tile raster?
- What is the peak active sprite count and maximum sprite occupancy per scanline during gameplay?
- Which SMS mapper registers are written, from which call sites, and in which bank contexts?
- Which code/data ranges assume page 0 or SMS RAM mirror addresses?
- What exact SRAM hardware/mapper is intended for the MSX cartridge?
- Does the target HB-F1 have MSX-MUSIC, and what is the fallback audio fidelity requirement?
- Is the original runtime cadence NTSC or PAL for the chosen ROM/scenario, and what frame-rate policy should the MSX2 port follow?

## References used for the technical cross-check

- Yamaha/ASCII, *V9938 MSX-VIDEO User's Manual*: https://map.grauw.nl/resources/video/v9938/v9938.pdf
- Konamiman, *MSX2 Technical Handbook*, Chapter 4 (VDP), Chapter 5 (PSG/keyboard/joystick), Appendix 4 (work area): https://konamiman.github.io/MSX2-Technical-Handbook/
- MSX Wiki, *ROM mappers* (ASCII16 and SRAM variants): https://www.msx.org/wiki/ROM_mappers
- MSX Wiki, *MSX-MUSIC programming* (YM2413 detection and optional hardware): https://www.msx.org/wiki/MSX-MUSIC_programming
- SMS Power, *Palette* and *Tiles*: https://www.smspower.org/Development/Palette and https://www.smspower.org/Development/Tiles
- SMS Power, *Clock Rate*: https://www.smspower.org/Development/ClockRate
- MSX Assembly Page, *VDP programming tutorial*: https://map.grauw.nl/articles/vdp_tut.php
- MSX Assembly Page, *Z80 programming techniques — Loops*: https://map.grauw.nl/articles/fast_loops.php
- MSX Assembly Page, *VDP commands — speed measurements*: https://map.grauw.nl/articles/vdp_commands_speed.php
- MSX Game Library, *VRAM access timing / VATT results*: https://aoineko.org/msxgl/index.php?title=VRAM_access_timing
- MSX Wiki, *System hooks*: https://www.msx.org/wiki/System_hooks

