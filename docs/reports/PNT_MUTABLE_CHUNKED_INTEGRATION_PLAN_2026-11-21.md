# SMS2MSX — PNT mutable MegaROM integration: chunked transaction checkpoint

Date: 2026-11-21. Repository baseline: e1acd37af7b0a76640be3302532091fe222d07e8.

## Problem and validated facts

- The mutable 720-frame ASCII8/ASCII16 regression on main uses `pl_pnt_frame_prepare` and calls `pl_pnt_frame_commit` after ONE complete 32-byte ROW/RECOVERY upload, or one-byte DIRTY upload. It includes overflow-triggered 32-row recovery and tile mutations. It is the authoritative mutable scheduler, not the separate 691-frame static-world SAT experiment.
- The SAT/G3 691-frame integration previously needed 8-byte PNT chunks to avoid VBlank overruns. Transferring 32 bytes in the VBlank together with SAT and colors exceeded that synthetic benchmark's VBlank indication; copying that unmodified path into mutable mode is not validated.
- A 32-byte prepared transaction must not be committed after its first 8 bytes. Recovery must not advance to the next row before four successful chunks; the camera must freeze during 32-row ring recovery and during any period required by the existing scheduler contract.
- Mutating the WORLD or dirty queue during a chunked transaction changes the revision. This **must be reconciled before scheduler commit**; otherwise stale row bytes can be left in VRAM. The current scheduler explicitly rejects revision mismatches at commit, but the integrating caller still must decide when to restart or fully resynchronize a partially uploaded row.
- No user-facing claim of 720-frame SAT/mutable integration PASS is made here.

## Implemented and tested locally

Added pure-C `games/PenguinLand/runtime/pnt_chunk_upload.{c,h}` to snapshot a prepared PNT transaction and expose at most 8 bytes per pending frame. `pl_pnt_chunk_begin` rejects bad sizes (supports 1 and multiples of 8 up to 32), `peek` supplies the same chunk until acknowledged, `ack` returns completion only after the full payload, and `abort` discards an incomplete sequence. It does **not** access ports, change interrupts, advance camera or commit a scheduler.

`tests/test_pnt_chunk_upload.py` tests four-chunk sequencing, address offsets, no premature completion, 1-byte dirty transfers, abort, and a simulated 32-row recovery (128 chunk ACKs for 32 row ACKs).

Local checks on the restored DevLab workspace:
- `python3 -m unittest tests/test_pnt_chunk_upload.py -v`: PASS.
- `sh devlab/validate-local.sh`: 44 tests PASS.
- `zcc +msx -c -O2 games/PenguinLand/runtime/pnt_chunk_upload.c -o build/pnt_chunk_upload.o`: PASS.
- No Action triggered. No full 720-frame combined ROM built in this increment.

Source SHA-256:
- `pnt_chunk_upload.c`: `2356d8234777601d68b931e7819f3c2222b7ab0d70cc0c6d3e36f015f6b348eb`
- `pnt_chunk_upload.h`: `e3952f438152698350b1a715d6284e9d939ef1057f5cbc32e8f68461eb5085aa`
- `test_pnt_chunk_upload.py`: `96e7c96fb5d28312149eaf9385ebc0f76514286b41ed49c75f100c7476abf9f3`

## Next engineering decision tree

1. Restore EXACT main mutable scheduler and the existing 720-frame probe into DevLab (the user offline ZIP is older than main; never replace main by that snapshot).
2. Integrate slicer: prepare snapshot outside DI; at each VBlank transfer one chunk with `sms2msx_vdp_upload_fixed8_prepared` or 1-byte write; ACK chunk only after successful physical upload; call `pl_pnt_frame_commit` only at the final chunk.
3. If WORLD/dirty revision changes while chunk is in progress, explicitly abort and force a recovery/reprepare path. Control edits during staged uploads in tests, including during a partially completed recovery row. Do NOT allow silent stale data.
4. Keep camera/row-stream transition consistent with `R#23`, PNT ring residency and the existing scheduler: full-screen scroll plane, no HUD.
5. Run 720-frame benchmark with mixed row/dirty/recovery/SAT/color work in ASCII8 and ASCII16. Expect *revised frame count* if recovery now costs four frames/row; do not force old 720-frame timings by pretending a recovery completed sooner.
6. Independent Z80 and openMSX VRAM readbacks: 1024-byte PNT, 5760 G3 pattern/color, SAT and sprite color slots; count S#2.VR, CPU headroom, and hashes.
7. Commit only after tests, preserving manual-only workflows, then integrate authentic Penguin Land actor gameplay.
