# Penguin Land Level 1 V9938 streaming module

This module is the game-specific bridge between the verified Level 1 compact
tilemap/atlas assets and the shared MSX2 V9938 backend.

## Contract

- Target mode: SCREEN 5, 128 KiB VRAM, atlas in page 1, ring buffer in page 0.
- One world band is 16 pixels high: two rows of 32 8×8 tiles.
- Each band requires 64 HMMM commands.
- The physical ring has 16 slots, each 16 pixels high (256 pixels total).

## API sequence

1. Call penguinland_level01_stream_init(tilemap).
2. Call penguinland_level01_stream_request_preload(). This queues world
   bands 0..15 in order.
3. At each VBlank, call penguinland_level01_stream_pump(budget). The current
   measured safe baseline is budget=4.
4. Consume penguinland_level01_stream_take_completed_band() events.
5. Do not begin scrolling until penguinland_level01_stream_preload_complete()
   returns nonzero.
6. At scroll step n (16*n pixels from the initial position), call
   penguinland_level01_stream_request_scroll_step(n) after the previous
   requested band has completed. Valid n is 1..39.

The scroll-step request loads world band 15+n into slot (15+n)&15. Requests
must be sequential; the module rejects an out-of-order step or a request while
another band is queued or active.

The pump does not wait for VBlank itself. The game loop owns VBlank
synchronization and calls the pump once per frame. The pump selects VDP status
register S#2, submits up to the requested number of HMMM operations, and polls
CE after each command. A fault is latched if the tilemap references a pattern
outside the 90-pattern atlas or if CE does not clear before timeout.

## Measured budget

On C-BIOS_MSX2_64K / openMSX 22.0 with the actual Level 1 assets:
- Four commands per VBlank-synchronized pump call: 3,520 commands, 112,640
  bytes compared, zero mismatches and zero HMMM-batch VBlank overruns.
- Eight commands per pump call: 184 HMMM-batch VBlank overruns in 440 calls.

Use four commands per frame as the current measured baseline. This does not
yet establish the maximum safe budget on physical MSX2 hardware. A band takes
16 pump calls at this budget, so the game must prefetch sufficiently early for
its actual scroll speed.

## Independent vertical-scroll benchmark

`tests/vdp/penguinland_scroll_bench.c` exercises this scheduler without a
game engine. It scrolls the actual 32×110 Level 1 map through V9938 R#23 at
0.5, 1.0, 1.25, 1.5 and 2.0 pixels per frame. Every frame it checks that all
world bands intersecting the 212-line viewport have the correct generation in
their physical ring slot. It also records ready-slot count, deferred requests,
completion-to-visibility slack and VBlank overruns.

The benchmark is run against both `C-BIOS_MSX2_64K` and `Sony_HB-F1` in CI.
The scheduler source remains unchanged; this is an external consumer test.

Timing model for the 256-pixel ring and 212-line viewport:
- A band becomes recyclable when its 16-pixel range has left the top of the
  viewport.
- Its replacement first enters the bottom of the viewport 29 pixels later:
  for world band 16, the old band 0 leaves at scroll Y=16 and band 16 first
  appears at Y=45.
- A band takes 16 VBlank pump calls at four HMMM commands per frame.
- The sustained producer/consumer limit is therefore 1 pixel per frame.
  The initial 29-pixel visibility lead can absorb transient latency, but it
  cannot compensate for a producer that is slower than the long-term
  consumption rate.

The benchmark treats 0.5 and 1.0 px/frame as sustainable controls and expects
higher rates to expose at least one not-yet-loaded band over the complete
880-pixel map. A benchmark PASS means these expected classifications are
observed, all 55 bands are still processed (3,520 HMMM commands), and no
VBlank batch overrun or scheduler fault occurs. This is an emulator
characterization, not a physical-hardware timing guarantee.

## CPU-stream scanline renderer

A second Level 1 rendering path is now extracted as a runtime module:

- `level01_cpu_stream.h`
- `level01_cpu_stream.c`

It builds a 128-byte SCREEN 5 scanline from the compact 32x110 tilemap and packed 90-pattern atlas, then writes it to the page-0 256-line ring with OTIR. The initial 256-line ring is prefilled with the display blanked. Each scroll step is synchronized to a fresh VBlank, updates R#23, then waits for active display and uploads only off-screen rows that will be needed by the next step.

Basic API:

1. Configure SCREEN 5 and the VRAM layout.
2. Call `penguinland_level01_cpu_stream_init(tilemap, patterns, level_height)`.
3. Call `penguinland_level01_cpu_stream_preload()`.
4. Call `penguinland_level01_cpu_stream_step(speed)` once per frame, with a step from 1 to 4 pixels.
5. Keep the same speed for the complete scroll run; the first step latches the cadence. Reinitialize before changing it.
6. Read the scroll/fault/deadline accessors; call `penguinland_level01_cpu_stream_stop()` when leaving this renderer.

The call is synchronous and owns the VDP timing window. Do not call it concurrently with other VDP operations or an interrupt handler that changes the VDP status-register selection. The scroll cadence is fixed for a run: the one-frame prefetch is sized for the selected constant step, so increasing speed mid-run could expose rows before they have been uploaded. The runtime rejects a cadence change. The current map contract is 32×110 tiles (880 pixels high); larger heights are rejected to prevent tilemap over-read.

### CPU-stream measurements

The standalone implementation passed in openMSX 22.0 on both `C-BIOS_MSX2_64K` and `Sony_HB-F1` during Diagnostics #110:
- 2 px/frame: 334 frames, 256 bytes/frame, zero deadline misses, zero overruns and zero final-ring byte mismatches.
- 4 px/frame: 167 frames, 512 bytes/frame, zero deadline misses, zero overruns and zero final-ring byte mismatches.

**Post-extraction regression: PASS** — ROM Build #123 (`43702747030`) and openMSX Diagnostics #124 (`43702828951`), source commit `45e64120943d2b61013ae9e3333f6a1f4a632cf0`. Both `C-BIOS_MSX2_64K` and `Sony_HB-F1` passed at 2 and 4 px/frame. Both profiles produced ROM SHA-256 `dc1cf91e1a8b555886c135c2ea5eaa60dd3bac8d0123bf5ea32dcf3f840ad869` and identical result-block SHA-256 `b7f9333f62dce8b6816ca9cade6cb51138eef7af2286c0d3d6432316a2289867`. Each scenario had zero deadline misses, overruns and pixel-byte mismatches. Full evidence: [CPU-stream validation report](../research/CPU_STREAM_SCROLLING_VALIDATION_2026-11-15.md).

The CPU-stream path is an alternative to the HMMM band scheduler, not a replacement at this stage. It has not yet been connected to a complete playable game loop and has not been validated on physical MSX2 hardware.

## Tilemap addressing

The compact tilemap contains 32×110 16-bit entries. Each band has two rows,
and each entry occupies two bytes. For band b, row r and column x, the byte
offset is:

    (((b * 2 + r) * 32) + x) * 2

The HMMM source pattern ID is entry & 0x0fff; bit 12 is map metadata.
Source coordinates are SX=(id&15)*8, SY=256+(id>>4)*8. Destination
coordinates are DX=x*8, DY=(b&15)*16+r*8.

## Current limitation

The repository still has no complete playable Penguin Land game engine. The
HMMM band scheduler and CPU-stream scanline renderer are standalone rendering
components; neither is yet connected to the player/camera state machine,
collision, sprites, PSG/audio or gameplay loop. The CPU-stream runtime extraction passed post-extraction CI on both reference
profiles. Neither path has been validated on physical MSX2 hardware.

## Pattern payload layouts: HMMM versus CPU stream

The HMMM renderer and CPU-stream renderer consume the same 90 pattern pixels
in two different memory layouts. These files are **not interchangeable**:

| Consumer | File layout | Size | Access |
|---|---|---:|---|
| HMMM page-1 source atlas | SCREEN 5 scanline-linear slab, 128 bytes per scanline | 6,144 bytes | SX/SY coordinates address tile columns/rows in VRAM |
| CPU-stream renderer | Tile-major, 32 bytes per 8×8 pattern | 2,880 bytes | `pattern*32 + pixel_row*4` |

### Exact HMMM atlas layout

The HMMM atlas occupies a 256×48-pixel SCREEN 5 region at logical Y=256
(VRAM page 1, base address 8000h). Its storage is 48 scanlines ×128 bytes.
The 90 patterns occupy a 16-column ×6-row grid in the left 128 pixels:

- `tile_x = pattern_id % 16`
- `tile_y = pattern_id // 16`
- source byte offset for row `r`:
  `((tile_y*8 + r)*128) + tile_x*4`

The right half (x=128..255) is zero-filled. Slots 90..95 in the final
six-tile row are also zero-filled. This accounts for the 3,264-byte difference
between the 6,144-byte atlas and the 2,880-byte compact pack:
- 3,072 bytes: right half of the 48 full-width scanlines;
- 192 bytes: six unused 8×8 pattern slots.

This relationship has been verified byte-for-byte: extracting the 90 tiles
from the 128-byte-stride atlas reproduces the compact 2,880-byte pack exactly.
The reverse operation is implemented by
`tools/extract/pack_level01_hmmm_atlas.py`. The pinned hashes and offsets are
in `../assets/level01_hmmm_atlas_layout_manifest.json`.

The HMMM test v2 assembly uploads the 6,144-byte atlas as one contiguous
block to VRAM address 8000h. Its static manifest confirms the embedded atlas
matches the standalone atlas file. The test README also records a correction
to R#17: AII must be zero (`R#17=20h`) for OTIR to auto-increment from R#32
through R#46. That ROM passed static checks, but the archive explicitly says
it was **not runtime-tested**. This byte-layout proof does not change that
runtime-validation status.

## Export title and MegaROM layout

The SCREEN 5 blit profile uses the SMS export title tile patterns, name table
and CRAM from the verified source ROM. The extractor preserves tile orientation
and composites the original cursor at its SMS coordinates. Generate boot art
at build time and transfer it while the VDP is blank. Keep the gameplay banks
stable and place new assets in separate 16 KiB logical banks. The title bitmap
and waiting backdrops use bank 8, the title PSG stream and waiting sprite
atlas use bank 10, and the introduction uses bank 11.

The build checks both the total ROM size and each populated bank. During
emulator verification, qualify a breakpoint on a banked entry by the mapped
instruction bytes. The MSX firmware can run at the same address before the
cartridge starts.

## Cold-start round presentation

The SCREEN 5 blit start sequence follows SMS bank 0's RoundIntro_Run and
RoundWait_Run. The first scene uses source tiles, metatiles, palettes and
the step-2 message. The waiting scene advances the penguin and egg with
the source 8.8 velocities. It stages the sprite frames in VRAM page 1,
restores each previous actor rectangle with HMMM, then draws transparent
poses with LMMM. The waiting backdrop shares the SCREEN 5 palette with
the actors and uses the closest colors when their combined palette exceeds
the available entries. The presentation uses dedicated space in banks 8–11.

The waiting scene updates four tiles at the top of the screen from SMS bank
5's BgAnim_Upload table and applies the BgAnim_Tick ping-pong cadence.
The tested SMS export leaves this backdrop static during RoundWait_Run,
so enabling that source animation during the wait is a port-specific choice.
On MSX2 the simulation consumes BIOS VBlank ticks independently of drawing.
If a VDP command crosses a VBlank, the loop advances the missed tick before
presenting again. Scene duration follows the original 8.8 movement and end
coordinates even when some intermediate poses are skipped.

The title maps SMS backdrop entry 0 to V9938 R7 and enables opaque bitmap
color zero. The waiting scene composes pages 0 and 2 alternately. It restores
and draws into the hidden page, waits for VDP completion and then changes R2
at a VBlank. Keep one set of previous actor coordinates per page.

The attract demo starts after 1088 idle title ticks. It uses the original
512-byte input stream from SMS bank 7, sampled every two VBlanks, with an
explicit physical input path for interruption. Demo state is discarded when
the title returns.

## Campaign data

SCREEN 5 blit contains all 50 source rounds. A new game exposes rounds
01–30. Down from 01 wraps to the current saved limit. The original pointer
table at SMS 20E9h resolves rounds 1–37 in bank 4 and rounds 38–50 in the
fixed area. The campaign build checks the source hash and imports maps
through that table.

Banks 12 and 13 store 24 rounds each. Each record contains 440 packed map
bytes and its source-derived palette, enemy and bonus placements and animated
tile positions. Bank 3 expands each map nibble into four atlas tiles and
four collision classes at round entry. The expansion uses a shared template
table and a single scratch buffer. The loader reuses the same live map
buffers across rounds.

## Campaign finale

After the last round, the score presentation hands off to SMS bank 1's
Ending_Sequence. Its two tableaux, two tile-map patches and flying sprite
come from SMS bank 3. The extractor decodes the four SMS RLE streams,
reconstructs the name table, then packs the composited SCREEN 5 bitmap
with literal and repeated-byte runs. Both scenes and their player fit in
bank 9 alongside the alternate round presentation assets.

Verify the composed VRAM after loading each tableau and after each patch.
Check the sprite table independently while the sprite moves. Set V9938 R8
for the machine's VRAM configuration when changing its transparency or
sprite settings. Clearing bit 3 in these scenes mirrored sprite writes
above 8000h into the visible bitmap on the test MSX2.

## ROM budget

The full campaign builds to 256 KiB on both mappers. Bank 14 contains the editor and bank 15 holds the hidden sound test. Measure the linked size of each bank and the packed cartridge
size separately. The highest occupied bank determines the cartridge size
after power-of-two padding. Compress sequential bitmap uploads and expand
tilemap templates at scene entry. Keep decompression out of per-frame
rendering. Verify each expanded map, collision plane and metadata record
against the previous build before accepting the smaller layout.

## PSG requests

Trace the source write to the sound-request byte before connecting a
converted effect. The source labels Penguin_StartJump, the two accepted
dig branches, loc_10AA for upward impact and loc_3896 for the score panel
yield requests 86h, 87h/89h, 88h and 92h respectively. Use the same event
edge and leave ordinary landing silent.

The SMS Sound_ReadRequest routine and the table at 5214h define priority.
The MSX VBlank handler processes the mailbox independently of gameplay
ticks. A lower priority stays pending until the current effect finishes,
an equal priority can retrigger, and bit 7 permits immediate interruption.
The AY adaptation shares channel C between effects and music and restores
the music registers when the effect ends. To verify an overlapping pair,
record both the request tick and the accepted tick while music is playing.

## Editor and custom rounds

The second title item opens the SMS editor adapted to SCREEN 5 blit. The
48 editable rows are shown in two panes, with the original toolbar and
five-use erase counter. Directions move the cursor, button 1 paints,
and button 2 switches to or confirms a toolbar item. On the MSX keyboard,
use the arrows, Space for button 1 and N for button 2. While SAVE or LOAD
is highlighted, Up and Down choose a slot from 01 to 15. SAVE stores the
map and immediately plays it. LOAD restores the saved map and its erase
counter. QUIT returns to the title. Escape leaves a playtest.

The 15 slots stay available across stock rounds while the machine runs.
They are volatile on plain ASCII8. Each slot reserves 448 VRAM bytes at
85C0h–9FFFh, above the initial 1 KiB gameplay ring and below the sprite
patterns. The waiting tableau uses page 3 for its pose atlas and
background backup so it leaves the slots intact. Verify the ranges during
a complete scene transition, including BIOS screen changes. The editor
borrows the tail of the world buffer for its draft. The stock loader borrows the tail of the
collision plane for packed map input and consumes the last source row
before the last duplicated row can overwrite it. Playtest expands the
saved record with the same templates as the campaign. The current blitter
animates the first 21 animated cells of a custom map.

## Hidden sound test

From the title, press Left, Left, Right, Right, Down, Up, Left, Right,
and then confirm with Space or a joystick button. Up and Down browse
the entries. Button 2 or N plays the selected request. Confirm EXIT
with the same button to return to the title.

The sequence comes from SMS 4BA8h. The asset generator reads the labels
and request bytes in bank 1 at 49FAh and maps source direction bits to
MSX direction values. Qualify the banked input-loop breakpoint when
testing, then replay actual key transitions. Verify every label and
request ID, including the silent EXIT action.

## Viewport at BIOS mode changes

On the test MSX2, CHGMOD selected a 212-line SCREEN 5 viewport even
though the title and round tableaux upload only 192 lines. The extra rows
showed old VRAM contents. Explicitly clear the V9938 R9 LN bit after
CHGMOD while the display is blank, using the BIOS RG9SAV value to
preserve the PAL/NTSC selection. Recheck the register on cold start and
after a round clear, as both paths invoke the BIOS.

## Falling below the viewport

Follow the source Penguin_Air and Object_Gravity path. Floor probes stop
at screen Y C0h. Downward motion wraps at 100h relative to the camera,
while horizontal input remains active. Continue testing landing once the
player is back on-screen. Keep world coordinates wide for the MSX2
camera and clip before narrowing to the bitmap ring address.

Do not change gameplay rules to hide a porting defect. Check the original
assembly and observed play. Get explicit confirmation before implementing
a behavior that differs from the original.

## Gangow sprite groups

Count the SCREEN 5 blit sprite budget after the egg and marker have
been packed. TIME and the normal player pose use the bitmap pipeline.
An off-screen band consumes no sprite entry. If the remaining SAT
budget cannot fit a Gangow, discard the entire group instead of
publishing only its first bands. A round 50 probe with two separated
Gangows reproduced eight entries for the first and four for the second
in the old ROM. Both received eight after the fix.

## Persistent campaign access

SMS SRAM_Load uses OK at 9C10h as its validity marker and 9C20h as
the selected round limit. It initializes the limit to 30. SRAM_SaveUnlocked
writes the round just reached if it is at least 31, including when a
previously cleared round is replayed. The port follows that write rule.
To reset just the SMS access limit, write 1Eh at 9C20h of mapped SRAM.
Resetting the console with a valid signature reloads the same save.

On MSX2 launch the 256 KiB cartridge with ASCII8SRAM8 for persistent
progression. The SRAM gate uses the next bit after the 32 ROM pages.
Progress code is linked into the lower half of ROM bank 15 and temporarily
replaces only the upper window at A000h. It restores the mapped ROM bank
before enabling interrupts. The save marker and limit live at offsets
1C10h and 1C20h. A plain ASCII8 mapper supports session progress only.
The editor's VRAM slots are independent of this record.
