# C003 bank6 relocation — ABI and acceptance evidence

OWNER: A
STATUS: PASS scoped bank relocation, not full gameplay
SOURCE_SHA: 9561573144bdad8545db7f867eb0178402deb431
SOURCE_TREE: 1e4ffaf0c0d18868d8cdab45940e11422ad5fcf4
BASE_SHA: 890ce5f97efc36b354dbd42daa3e5eac603da7d8

Moved actor_sim to logical bank 6 only when PL_MUTABLE_BANKED and PL_EGG_PLAYABLE are both defined. Fixed free ASCII8 10 -> 907 bytes, ASCII16 41 -> 938, bank4 174 -> 170, bank6 7082 -> 6181. Six builds, two default ROM hashes identical to C003, 79 host tests, 14 openMSX replays PASS in retained evidence. WalkInput Sony ASCII8 previously emitted a Tcl file-close warning; trace criteria passed. H28 and inverse injection scope unchanged.

## Targeted ABI probe executed 2026-11-27

Instrumented the exact traced ROMs using openMSX 22.0 debug breakpoints, no ROM changes. Read z88dk 2.5 rom.asm banked_call and mapper-specific map symbols. At entry save current bank, bank-stack pointer, expected caller return address and target; at the trampoline RET check restored __current_bank, ___z88dk_banked_banksp, real return address (call descriptor address +4), and 16-byte ROM signatures at both 8000h and A000h. At callback and floor-support entry from pl_actor_step check currently mapped bank6. Synchronize at idle bank-stack pointer and wait for a fully unwound stack before finishing. Count 6->4 calls specifically from pl_actor_step separately from other bank6 callers. Keyboard-only right and jump sequence after startup, emulated seconds 11–18. All four final runs exit 0, no Tcl probe errors.

| Mapper | Machine | Depth | Collision callbacks | Floor checks | Actor-step nested calls | Restored returns | Pending |
|---|---|---:|---:|---:|---:|---:|---:|
| ASCII8 | C-BIOS_MSX2_64K | 4 | 64 | 153 | 86 | 2856 | 0 |
| ASCII16 | C-BIOS_MSX2_64K | 4 | 64 | 153 | 86 | 2856 | 0 |
| ASCII8 | Sony_HB-F1 | 4 | 60 | 152 | 86 | 2864 | 0 |
| ASCII16 | Sony_HB-F1 | 4 | 64 | 153 | 86 | 2866 | 0 |
| Total | | 4 max | 252 | 611 | 344 | 11442 | 0 |

Traced ROM SHA256 ASCII8 21f3757f4f85c8ea5158be7e91f10736278b591ce3a99b898f069aa8860ddc76; ASCII16 9bd6f0a6d9dff6f4a3f0a7bb641dbcb239802481eeb37cf2e629edd8b47743ec.
Probe construction had two failures (installation during in-flight call and unsupported Tcl max mathfunc); corrected by synchronizing at idle stack and using simple conditional max. Final results only above. ALSA sequencer warning nonfatal. Scope: exercised callbacks are fixed code, not arbitrary banked function pointers; no exhaustive interrupt-phase or bank-stack overflow proof. All mapping checks use page signatures, not a full page-by-page byte comparison. Retained scripts abi/probe.tcl and abi/run.py, result text and logs in private acceptance archive.

## Persistent artifacts verified after retrieval

Library /SMS2MSX/Archives/SMS2MSX-C003-bank6-source-9561573.zip, 70276999 bytes, SHA256 d16c79f7c9b043398468141875c7278db964e5dfd4bd1935c80739d4797ce46a. All 660 blobs and executable modes reconstruct exact source tree; ZIP CRC PASS.
Library /SMS2MSX/Archives/SMS2MSX-C003-bank6-acceptance-9561573.zip, 958184 bytes, SHA256 ee8a1311276652687f0ff7cde82192110be3ca68b597735ec44ecf60385061a6. 100 entries, manifest, maps/ROMs/replays/ABI scripts and logs, CRC PASS. Both successfully uploaded, materialized again into clean bank6-library-check directory, SHA256 and CRC reverified. Private original SMS/BIOS not included in acceptance archive. Source archive exact repo tree. No binary publication to GitHub.

NEXT_ACTION: use fixed bank headroom for source-first OnEgg state slice, preserve E0 and reverse contact guard; validate natural and injected separately; if blocked continue independent Gangow contact logic. C reviews before integration. Main c3f5bfd and source branch five workflow definitions verified manual-only before this docs-only report. No Actions.
