# Penguin Land Level 1 — 55-band HMMM runtime and streaming scheduler

Date: 2026-11-14

## Objective

Execute the complete Level 1 55-band HMMM stream on the generic C-BIOS_MSX2_64K
reference profile, using the actual Level 1 assets. Exercise the ring preload
and sequential scroll-step scheduler, enforce a bounded HMMM command budget per
VBlank, and verify every destination byte through the VDP CPU port.

## Inputs

The exact 3,543-byte Library archive Level1_V9938_runtime_assets_v1.zip is
preserved byte-for-byte as a base64 ZIP fixture at
games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64.

| Asset | Size | SHA-256 |
|---|---:|---|
| level01_patterns_v9938_packed_90.bin | 2,880 | 1666d737c1d2731994af1e40ee278aba90f536069558a937b459343bb85de22b |
| level01_tilemap_v9938_compact.bin | 7,040 | d2c42c1a8ca595fd1dbf66aaf72714cd61b1db9d5e721995ca0c42fa12d32c7 |

The reconstructed 6,144-byte atlas SHA-256 is
d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b.

The build-time generator and host model accept either the original ZIP or its
base64 representation. The diagnostic does not embed the original source ROM.

## Streaming module

New reusable module:
- games/PenguinLand/runtime/level01_stream.h
- games/PenguinLand/runtime/level01_stream.c

The module provides:
- penguinland_level01_stream_request_preload(): queues world bands 0..15.
- penguinland_level01_stream_request_scroll_step(n): queues world band 15+n
  for scroll steps 1..39, destined for physical slot (15+n)&15.
- penguinland_level01_stream_pump(max_commands): executes no more than the
  caller's command budget.
- Completion, busy, fault and command-count queries.

It rejects out-of-order band requests and will not accept a scroll-step request
until the previous band has completed. The caller must invoke pump() once per
frame after synchronizing to VBlank. The module selects VDP status register
S#2 itself before polling the command-execution (CE) bit.

The Z80 bootstrap detects the BIOS-selected page-3 RAM slot from RSLREG,
EXPTBL and SLTTBL, maps page 2 to it with ENASLT only when needed, and moves
SP to BFF0h before entering C. The result block and bootstrap scratch bytes are
kept at E000h and E030h/E031h, outside the C runtime data region.

## Important correction to the earlier runtime report

The earlier 2026-11-14 report claiming a complete 55-band byte-exact PASS is
superseded. Its probe's verification-side tilemap offset used
band * 2 * 32 bytes instead of band * 2 * 32 * 2 bytes. It therefore
compared bands after band 0 against the wrong tilemap rows. The scheduler
module itself uses the correct byte offset; the current probe's independent
readback verifier has now been corrected as well.

The earlier run remains useful as evidence that the command loop completed
3,520 operations, but its zero-mismatch claim must not be used as proof of
correct Level 1 band mapping.

## Frame-budget experiment

The first scheduler experiment used 8 HMMM commands per pump call. The
post-pump S#0 vertical-scan flag check detected 184 VBlank overruns in 440
calls. This establishes that eight commands are not a reliable per-frame
budget on this emulated reference profile. The byte comparison in that run
was affected by the verifier stride defect described above.

The current test uses a budget of four HMMM commands per pump call. VBlank
synchronization and overrun detection use S#0 bit 7 (vertical-scan flag); the
flag is read to clear it. The deadline check is performed immediately after
the HMMM batch and before the deliberately expensive VRAM readback, so
readback time does not contaminate the HMMM batch measurement.

## Current V9938 runtime result

**PASS — actual Level 1 assets, C-BIOS_MSX2_64K, openMSX 22.0.**

ROM Build #89: run 43632385213.
openMSX Diagnostics #90: run 43632484155.
Generic reference-profile job: 132562005485.
Sony HB-F1 OEM compatibility job: 132562005729.
Source commit for this validation: ff03b1412c9436a2496637bff21433b7456a44f4.

| Check | Result |
|---|---:|
| World bands processed | 55 / 55 |
| Initial preload | bands 0..15 |
| HMMM commands | 3,520 / 3,520 |
| Destination bytes read back and compared | 112,640 |
| Mismatches | 0 |
| Pump calls | 880 |
| Maximum commands per pump call | 4 |
| HMMM-batch VBlank overruns | 0 |
| First bad band / tile | none |

The 880 count is the number of scheduler pump invocations, not a claim that
all diagnostic readbacks completed within 880 consecutive physical frames.
Each pump invocation is VBlank-synchronized; the post-pump S#0 check confirms
that the four-command HMMM batch did not cross the next VBlank. The readback
phase may consume additional frames between pump calls.

ROM SHA-256:
9b38e5e69caeed7fb527debe986d2db3bd8383aea1673a52f42390692a35b4c5

Result-block SHA-256:
e39969b7d42d521dda614628c91beeb32733d54f00cb3196e190669c72c4a55c

Captured 14-byte result block at E000h:
A5 5A C0 0D 00 00 FF FF 10 70 03 04 00

Interpretation:
- A5: completion marker.
- 5A: PASS.
- C0 0D: 3,520 HMMM commands.
- 00 00: zero mismatches.
- FF FF: no first bad band/tile.
- 10: 16 initial preload bands.
- 70 03: 880 scheduler pump calls.
- 04: maximum commands in one pump call.
- 00: zero HMMM-batch VBlank overruns.

The same diagnostics run passed SCREEN 5/HMMM readback, VRAM bank isolation,
generic page-3 RAM discovery and the dedicated Sony HB-F1 OEM page-3 remap.
Generic evidence artifact: sms2msx-msx2-reference-profile-90 (ID 14129076365).
Sony evidence artifact: sms2msx-openmsx-diagnostic-90 (ID 14128886524).

## Evidence scope and remaining work

Established:
- Correct Level 1 tilemap-to-atlas HMMM mapping for all 55 bands.
- Correct 16-slot ring destination geometry and initial preload order.
- Sequential scroll-step band requests from world band 16 through band 54.
- Four HMMM commands per VBlank-synchronized pump call with zero observed
  batch overruns on C-BIOS_MSX2_64K / openMSX 22.0.
- Byte-exact comparison of all 112,640 destination bytes.

Not yet established:
- Integration into a complete playable Penguin Land runtime (the repository
  does not yet contain the game engine/scrolling renderer).
- Whether the game can maintain its intended scroll speed with four commands
  per frame. Four commands per frame means one 64-command band takes 16 pump
  calls; the game must request bands early enough to hide that latency.
- HMMM timing on physical MSX2 hardware.
- Sprite composition, palette integration, gameplay and physical hardware.

Next: connect the module to the actual scroll-position state machine, determine
the required prefetch distance from measured game scroll speed, and validate
the end-to-end ring-buffer handoff. Keep four commands per frame as the
currently measured safe baseline; do not reinstate eight without a new
deadline test.
