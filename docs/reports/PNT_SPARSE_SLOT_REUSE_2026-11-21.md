# SMS2MSX — PNT physical-slot reuse / concurrent WORLD edits (2026-11-21)

Baseline: `main` at `7bf1692bbf1bdba2cfb468614fa48c27e959aa67`.
Scope: **new host regression** exercising existing `PL_PNT_SPARSE_RECOVERY` logic over an entire 86-tile-row camera trajectory. No production runtime behavior was modified. All tests use the existing offline DevLab; no GitHub Actions.

## Question

A SCREEN4 32×32 VRAM PNT ring maps world row `y` to physical slot `y & 31`. When the camera advances by one tile row, the streaming writer replaces the outgoing top slot with incoming world row `top+32`. Is a partially overwritten slot recoverable if WORLD is edited before all four 8-byte chunks are committed? What happens to an edit intended for the incoming but not-yet-resident row?

## Discriminating test

Added `tests/test_pnt_sparse_slot_reuse.py`, built against the **actual** `world_collision`, `pnt_dirty_queue`, `pnt_ring_recovery`, `pnt_frame_scheduler`, and `pnt_chunk_upload` C sources with GCC (`-std=c99 -Wall -Wextra -Werror -fsanitize=undefined -DPL_PNT_SPARSE_RECOVERY`).

- Initialize a 110-row authoritative WORLD and the complete 1024-byte physical ring.
- Stream 86 successive camera tile steps (0→86). After **every** committed row, check all 1024 bytes of the ring against the current authoritative WORLD (padding world rows ≥110 with zero).
- Edit the upcoming, presently **nonresident** row before streaming it: the prepared streamed row must incorporate that modification.
- Every seventh step, mutate a resident row and commit its single-cell dirty update at the existing camera position; check the full physical ring again.
- At camera rows **30, 31 and 62** (including the `31→0` ring-slot wrap), start streaming the incoming row, write only the first 8/32 bytes, then mutate a second still-resident row. Abort the partial chunk and scheduler transaction, require a resync mask for the torn physical slot, and recover with whole-row 32-byte transfers.
- Two **distinct physical slots** must be reconstructed per interruption, not three: the outgoing edited row and the torn incoming row refer to **the same physical slot** while the camera is frozen. This is precisely the deduplication the sparse bitmap must perform. The other resident edit requires one more slot.
- Verify the camera has not advanced during recovery, the outgoing row is restored, and the restarted streamed row uses the previously nonresident WORLD modification. Repeat through the end of Level01. The dirty queue must clear without pending transactions.

The first test draft incorrectly expected three separate recovery slots for those events and failed with return code 11; correcting the expectation to two, without modifying runtime code, passed. An early draft also attempted to edit world row 110, beyond the 110-row level; the test now bounds nonresident edits to valid WORLD coordinates. No engine defect was established from those test-harness mistakes.

## Evidence

- `python3 -m unittest discover -s tests -p test_pnt_sparse_slot_reuse.py -v`: PASS.
- `sh devlab/validate-local.sh`: **50 host tests PASS**, previous 49 plus this regression; no runtime modules modified.
- Independent existing MegaROM baseline rerun with `SMS2MSX_MUTABLE_SAT_SPARSE=1`, `SMS2MSX_MUTABLE_SAT_RECOVERY32=1`, `SMS2MSX_MUTABLE_SAT_DISTRIBUTED=1`, `SMS2MSX_MUTABLE_SAT_POLICIES=g3default`, `SMS2MSX_MUTABLE_SAT_REPEAT=1`, `SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK=1`: both ASCII8 and ASCII16 **694/694 S#2.VR positive**, PNT 0/1024, G3 0/5760, SAT and sprite colors exact. This is a **non-regression baseline**: it does not inject the new host test's scroll/slot races into the emulator ROM.
- SHA256 new test: `6c56f28e515c7ff1adef8fb96f628b40b3ef5e5f44c78bfe5cf1d1dfb2c71e27`.
- SHA256 emulator run log: `c0a2fbe817a04c306e2fdc82bab04a84b384e8d0278abd9969c4bf43cfc29c0b`.
- SHA256 host validation log: `24f94642d2d9dd57cb66c34c6e4c0279ecc12cb5c931d32a1f539ec0e3764f81`.
- Identical 48-byte emulator result SHA256 for both mappers: `d8d34bc2f76ff36b58595ef80306250341e825da5182ffcdb60f33bf585d20cf`.

## Decision

The **source-level invariant** is supported with high confidence under this deterministic host model: recovery of torn/reused slots preserves the visible old ring until the stream commits and accepts future nonresident edits. The existing integration emulator baseline remains unchanged and green. Physical V9938 timing, actual frame-level visual coherence under those exact boundary races, PSG/audio, enemies and collision CPU budgets remain unvalidated.

Next: add a targeted openMSX **intermediate capture at a camera-slot rollover with a torn ROW** (before and after resync) to promote host evidence to machine-level VRAM evidence. Then quantify actual gameplay subsystems' CPU costs and integrate authentic Penguin Land actor behavior. No HUD and no automatic GitHub Actions.
