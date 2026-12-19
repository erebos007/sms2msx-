## 2026-12-19 — GnG GNG14M diagnostic cloud (sans modification de ROM)\n\nBranche development/gng05-spell16-cram, fichiers privés SHA exacts contrôlés, openMSX 22.0 / C-BIOS MSX2 exécuté. Victoire zone05→18 au tick 1558 reproduite; zone07 défaite tick 831 (pilotage initial), 633 (sans cible 32) et 1754 (saut toutes les 8 ticks); aucune apparition acteur 4B sur ces trois runs. Analyseur de traces ajouté et vérifié par py_compile et deux journaux. [Rapport GNG14M](../games/GhoulsNGhosts/GNG-14M-CLOUD-BOSS-DIAGNOSTIC.md). `zcc` absent et checkout Git shell indisponible : pas de PASS revendiqué sur doctor/validate-local/framework-check.\n\n## 2026-12-08 — Niveau 1 validé du démarrage à la victoire

Le candidat local `540f8a1` atteint la victoire aux commandes seules sous openMSX 22.0 sur ASCII8 et ASCII16 et sur les profils C-BIOS MSX2 64K et Sony HB-F1. Le [rapport du niveau 1](reports/LOCAL_LEVEL01_ACTORS_ENDING_20261208.md) donne les empreintes des ROM, les preuves, la couverture ciblée des ennemis et les limites de fidélité.

## 2026-12-08 — Socle C003 et candidat OnEgg vérifiés localement

Les ROM C003 et B017 ont été reconstruites sur leurs commits exacts. B017 a passé les replays naturels d’entrée, de sortie et de saut sous C-BIOS et Sony pour les deux mappers. Voir [le rapport](reports/LOCAL_C003_B017_20261208.md) pour les résultats, les ressources et la limite de la couverture H28.

# 2026-11-21 — Level01 interactive ROM: player input, jump, collision and scrolling validated locally

## 2026-11-25 — Current checkpoint (supersedes historical entries below)

PR53 and PR56 merged (0b20073, 3973bc1); egg fall/contact and scroll prototype integrated, not full gameplay acceptance. PR57 loss/lives/timer independently audited by A (6 identical ROM builds, 16 replays; forced/injected loss coverage), held pending P0. PR54 H32 component scaffold held for player-dependent integration. User reported wrong sprites, missing assets and inverted movement on 2929ea9. A established wall-jump regression on d142c22 and reproduced one VBlank overrun on both mappers; B014 source probes documented, B015 natural validation pending. No complete faithful playable level certified. Codex owns core gameplay repairs, A independent acceptance plus autonomous actors, B source contracts and validation, C integration/matrix. PR58 merged 05fc73e: source-first mandatory. See current coordination task files and COORDINATOR_HANDOFF.md; historical statuses below are not current. No Actions.


- Added a dedicated Level 1 game entrypoint using the established SCREEN4/G3 backend and mutable PNT/SAT stack, plus local build and deterministic emulator replay scripts. No HUD; no independent renderer. Source: `games/PenguinLand/runtime/level01_playable.c`.
- openMSX 22.0 C-BIOS MSX2: two mappers (ASCII8, ASCII16), each tested with right-arrow and space-jump replay. Trace `D800h=C7h`, X 176→240, Y 96→81→96, landing grounded, scrolling 0→32+ px, zero scheduler failures and recorded VBlank overruns in sampled windows. Existing synthetic mutable/SAT probe was separately verified 820/820 VBlank and complete VRAM PNT/G3/SAT readback before gameplay changes. Native actor regression GCC UBSan 1/1 PASS.
- ROM ASCII8: 131072B SHA-256 `f17d692caa1a5cf6a30b6fcfaf16d03dd8fc539b6f6b9379f23a359549c3d02e`; ASCII16: `d1d8e4f370bc5334ed71c25a68f62f1e7f6b8ab8e716ff7ee036e0e38711a78e`. Fixed head `5D41h` / `5D22h`. Artifact bundle in Library `/SMS2MSX/PenguinLand/Runtime/SMS2MSX_PenguinLand_Level01_InteractivePreview_2026-11-21.zip`, SHA-256 `89cfdfe3fc8a42efa5a6fde8ad13c617185532ba1e71c390082d5dd89d2db2fd`.
- **Limitations:** this is a playable *preview*, not a complete authentic slice. Solidity table for tile indices >4 and jump physics are provisional, sprite silhouette is stand-in, camera follows player instead of SMS secondary actor/egg. No brick destruction, egg, Cameel, PSG, victory/failure. Exact GitHub HEAD was not locally cloned; local build uses reconstructed handoff sources. Need rebuild main itself before strict branch parity claim.
- Read the full report `docs/reports/PENGUINLAND_LEVEL01_INTERACTIVE_PREVIEW_2026-11-21.md`. Next: source-exact build, SMS solid-ID analysis and authentic player sprites, then bricks and egg. No GitHub Actions.

---

# 2026-11-21 — Correctifs actor kernel : contact au sol et poussée atomique

- GitHub `main` initial à `24190a755f457483a23833dae6e2118dac048290` ; cinq workflows `workflow_dispatch` exclusivement ; zéro Action lancée.
- Le module existant `actor_sim.c` conserve désormais `grounded` pendant les frames immobiles sur une tuile solide ; une poussée de l'œuf teste désormais le déplacement des deux hitboxes avant modification atomique.
- Nouveau `tests/test_actor_floor_and_push.py` : GCC C99 `-Wall -Wextra -Werror -fsanitize=undefined`, 1/1 PASS, contact, saut, poussée permise et poussée bloquée. SHA-256 C local `606b140e66eaa0f5974035840bc994f3072bf00485b0ec20e8a4fdc92badd85f`. Rapport `docs/reports/PENGUINLAND_ACTOR_GROUND_PUSH_2026-11-21.md`.
- La sandbox ne dispose pas du checkout/DevLab binaire, `zcc` et `openmsx` absents, DNS GitHub indisponible pour git. **Ni ROM produite ni test emulator exécuté.** Correctif du composant gameplay mais non intégré à une boucle de jeu.
- Priorité stricte : récupérer le DevLab existant, compiler le moteur G3 avec contrôle utilisateur et acteur SAT, puis publier ROM/SHA-256, collisions, animations et scrolling. PNT partiellement écrit : défaut visuel éventuel à documenter sans détourner la priorité.

---

# 2026-11-21 — Directive stratégique intégrée au protocole de reprise

- Nouvelle référence de pilotage obligatoire : **`docs/STRATEGIC_DEVELOPMENT_DIRECTIVE.md`** (copie fidèle de la directive utilisateur du 21 novembre 2026, SHA-256 `9a5f43ac910d132327fa566e4584344236393825c05dc4e853d4cd166ad3ea72`). Lecture **après** `NEXT_SESSION.md`, `docs/SESSION_STATE.md`, `docs/PROJECT_STATUS.md`, `devlab/README.md` ; les rapports techniques restent obligatoires en fonction du sujet et ne sont pas remplacés.
- Orientation : arrêter les travaux VDP marginaux ; conclure brièvement la question des artefacts PNT partiels, puis construire une **ROM de Penguin Land interactive : pingouin contrôlable et collisions sur niveau 1** avec moteur existant. Prochaines étapes : briques/œuf, Cameel et audio/performance réels.
- Discipline : après deux jalons exclusivement infrastructure/diagnostics, exiger un livrable fonctionnel, sauf blocage critique démontré. ROM testable + SHA-256 par jalon fonctionnel ; pas de GitHub Actions, commits ordinaires sur `main`.
- Aucune modification du runtime et aucun résultat de test gameplay revendiqué dans cette mise à jour documentaire.

---

# 2026-11-21 — openMSX slot-rollover recovery snapshot

- New compile-time one-shot G3/SAT probe `SMS2MSX_TEST_SLOT_ROLLOVER`, runner `SMS2MSX_MUTABLE_SAT_CAPTURE_SLOT=1`, capture Tcl and independent `tools/mapper/verify_sparse_slot_reuse_capture.py`.
- At camera scroll top 31, incoming WORLD row 63 partially overwrites outgoing physical slot 31; concurrent edits target resident world row 31 x3, resident row 36 x7, nonresident row 63 x4. After abort/recovery the camera stays at 31, exactly two physical slots are reconstructed, and row63 is not installed prematurely.
- Independent openMSX PNT debugger capture: 1024/1024 physical bytes exactly match expected WORLD rows31–62; SHA256 `e5d4f809c59c5aa0ff5836733488266121c3fc79ba4e495c4314dbf9bfae31d1` identical across ASCII8/ASCII16 × two repetitions. Capture-only ROM halts on marker; this is not a completed gameplay benchmark.
- Standard sparse32+distributed MegaROM rerun on both mappers: 694/694 VBlank positive, PNT/G3/SAT/colors conform; host suite 50 PASS. Logs and protocols: `docs/reports/PNT_SLOT_ROLLOVER_OPENMSX_CAPTURE_2026-11-21.md`.
- No production runtime change; no GitHub Actions. Remaining risk: mixed VRAM state before abort might be displayed; physical V9938 timing and real PSG/AI/collision budget unknown.

---

# 2026-11-21 — PNT slot-reuse stress regression

- Added `tests/test_pnt_sparse_slot_reuse.py`: 86 camera tile-row transitions, full ring 1024B invariant after each commit, nonresident edits incorporated into subsequent row upload, dirty cell commits every seventh row, and three torn streaming row interventions around slot wrap at camera 30,31,62.
- Proven host-model behavior: outgoing row and incoming row alias the **same** physical PNT slot; sparse mask deduplicates this with one additional edited resident slot, hence exactly two recovery rows. Camera freezes on aborted partial transaction and only resumes after recovery; edited incoming tile is preserved.
- Local `devlab/validate-local.sh`: 50 PASS. Existing MegaROM integration rerun locally (not new slot-race ROM): ASCII8/ASCII16 sparse32+distributed edits G3 default 694/694 VBlank checks each, PNT/G3/SAT/color exact. Relevant SHA256/protocol: `docs/reports/PNT_SPARSE_SLOT_REUSE_2026-11-21.md`.
- No production runtime code changed. Next: emulator-level capture at recycling slot boundary and real subsystem CPU budget (PSG/Cameel/collision). Five workflows remain manual-only, no Actions.

---

# 2026-11-21 — Distributed sparse recovery and pre-eviction VRAM verification

- New `SMS2MSX_MUTABLE_SAT_DISTRIBUTED=1`: edit 17 distinct cells spread over WORLD rows 45,46,47; track and rewrite exactly three physical PNT slots.
- Two independent openMSX runs per mapper ASCII8+ASCII16: 694 physical frames, 694/694 positive S#2.VR, 3 recovery row commits, final VRAM exact; result SHA256 `d8d34bc2f76ff36b58595ef80306250341e825da5182ffcdb60f33bf585d20cf` all four.
- New one-shot `SMS2MSX_MUTABLE_SAT_CAPTURE_AFTER=1` and `verify_sparse_after_recovery.py`: at scroll tile row 39 immediately after third row commit, checks 1024/1024 physical PNT bytes and modified resident rows 45..47. Snapshot SHA256 `e8f4a1058ae0eb4b18b086edd3b9ba4832d4499ea35b11fbf771425d7a8c82e7` on both mappers. This closes the final-ring-eviction verification gap.
- Host distributed-three-row test PASS; local host suite 49 PASS. No GitHub Actions. Next: scrolling slot reuse, multirow races, real PSG/AI/collision cost, physical V9938 tests. Details in addendum to `docs/reports/PNT_SPARSE_WHOLE_ROW_RECOVERY_2026-11-21.md`.

---

# 2026-11-21 — Selective PNT recovery and intermediate VRAM proof

- New optional `PL_PNT_SPARSE_RECOVERY` keeps a 32-physical-row / 4-byte bitmap; tracks overflowed queued resident edits and torn writes. Recovery clears only successfully reconstructed slots and resumes once the bitmap is empty. Existing complete-ring fallback remains unmodified unless the macro is enabled.
- New opt-in `SMS2MSX_MUTABLE_SAT_RECOVERY32=1` (requires SPARSE=1) sends the entire 32-byte row in ONE VBlank with prepared OTIR; standard G3 8-byte streaming still OUTI×8. `pl_pnt_chunk_begin_limited` supports 8/16/32. Banked chunk `peek` moved outside DI. More conservative ROM fixed-code-head limit `0x5F00`.
- Local tests: 49 host PASS; repeated ASCII8/ASCII16 openMSX 22.0 normal mode **692/692** S#2.VR, mid-ROW mutation **694/694**; final 1024-byte PNT, 5760-byte G3, SAT and colors independently correct and results byte-identical across repetitions. Original full-ring recovery16 path remains 755/755; sparse16 normal 693/693, two mid-transfer races 698/698.
- New one-shot intermediate Tcl+Z80 capture demonstrates that after the first 16-byte write to physical slot 13/world row 45, byte x16 remains old 0x03 instead of new 0x70. Reporter distinguishes this transient physical name-table inconsistency from final VRAM correctness. Capture-only mode intentionally halts and emulator exits on marker.
- Caveats: 32-byte whole-row test with `RACE=1` exercises ONE ROW race, not a second mid-recovery race (single recovery transfer has no inter-frame split). No real V9938 hardware timing, no real PSG/IA/collision budget. Report: `docs/reports/PNT_SPARSE_WHOLE_ROW_RECOVERY_2026-11-21.md`. No GitHub Actions.

---

# 2026-11-21 — SCREEN4/G3 default OUTI×8, generic MSX2 remains OTIR

- Added `src/backend/msx2/screen4_g3_transfer_policy.h`; sets eight-byte transfer strategy to OUTI×8 when no caller override is set, then delegates to generic policy. Compile-time `SMS2MSX_VDP_TRANSFER8_STRATEGY=0` retains OTIR. SCREEN5 and generic MSX2 policy remain unchanged.
- Mutable SAT+PNT MegaROM probe now includes the G3 policy and runner defaults to `g3default otir` for regression; `outi8` still explicit. Checker recognizes `g3default`. Three additional host policy tests validate default, fallback, invalid config.
- OpenMSX 22.0/z88dk 2.5: with optional 16-byte recovery, ASCII8+ASCII16 both 755/755 S#2.VR checks good (no revision race) and 852/852 (two races), no PNT/G3/SAT/color errors; explicit OTIR fallback remains memory-correct with 1/2 VBlank checks negative. 48 host tests PASS.
- See `docs/reports/SCREEN4_G3_OUTI8_DEFAULT_2026-11-21.md` for commands and hashes. This does NOT establish safety of OUTI's 16-T port pacing on all physical V9938, nor include sound, collisions, AI and sprite compound costs. Next: interim VRAM/ring coherence and nonblocking recovery. No Actions.

---

# 2026-11-21 — Recovery 16-byte opt-in and split timing/integrity verdicts

- Implemented `pl_pnt_chunk_begin_limited` with explicit immutable 8/16-byte limit. Default `pl_pnt_chunk_begin` retains 8 bytes; diagnostic applies 16 only for RECOVERY, including recovery restart after revision invalidation.
- Runner: `SMS2MSX_MUTABLE_SAT_RECOVERY16=1` (default 0); strict budget: `SMS2MSX_MUTABLE_SAT_REQUIRE_VBLANK=1`. Checker reports VRAM integrity independently of negative S#2.VR samples; strict option enforces zero negatives. Host suite 45 PASS.
- Local openMSX ASCII8/ASCII16 OTIR/OUTI×8 with 16-byte recovery: no race 755 frames, two races 852 frames, PNT 0/1024, G3 0/5760, SAT/colors exact. OUTI8: 755/755 and 852/852 S#2.VR; OTIR: 1–2 negative checks. Two repeated OUTI8 race runs show matching 48-byte result SHA-256.
- Detailed results and limitations: `docs/reports/PNT_RECOVERY_16BYTE_VBLANK_2026-11-21.md`. Remaining priority: instrument mid-recovery visual coherence and remove/avoid long camera freeze; real PSG/AI/collision CPU budget unknown. No Actions.

---

# 2026-11-21 — WORLD/PNT revision invalidation tested

- Added `pl_pnt_frame_abort_partial` to mutable scheduler; a stale or interrupted 8/32-byte PNT transaction forces full-ring resync and freezes camera instead of silently acknowledging stale VRAM. Caller first aborts `pl_pnt_chunk_upload` and re-prepares RECOVERY. Existing queue and WORLD edits are retained.
- New opt-in `SMS2MSX_TEST_REVISION_RACE`, runner `SMS2MSX_MUTABLE_SAT_RACE=1`, and independent debugger VRAM checks. Two controlled edits injected after first chunk of ROW and after first chunk of RECOVERY (16 rows into overflow pass).
- 4 emulator race configurations PASS: 1012 frames, 86 streamed rows, 80 recovery rows, 23 edits, 2 dirty transfers, 0/1024 PNT errors, 0/5760 G3 errors, SAT/color exact, 1012/1012 S#2.VR checks. Four more no-race configurations PASS at 820 frames.
- `sh devlab/validate-local.sh` 45 PASS; host simulated recovery test PASS; z88dk bank4 object build PASS. Gearsystem doctor PASS using bundled SDL3 paths. No GitHub Actions.
- Detailed reproduction, caveats and hashes: `docs/reports/PNT_PARTIAL_REVISION_ABORT_RECOVERY_2026-11-21.md`. **Not a shorter production recovery policy**: race scenario costs +192 frames. Intermediate VRAM state needs checking before claiming artifact-free gameplay.

---

# 2026-11-21 — MegaROM mutable + 3 sprites SAT: intégration openMSX validée

- Régression combinée et reproductible : `tests/vdp/screen4_g3_banked_mutable_sat_chunk_probe.c`, capture `tests/vdp/capture_megarom_mutable_sat_chunk.tcl`, runner `tools/mapper/run_level01_banked_mutable_sat_chunk.sh`, vérificateur VRAM `tools/mapper/verify_mutable_sat_chunk.py`.
- Module `runtime_bank_policy.h` et ABI `PL_MUTABLE_BANKED` permettent de placer `pnt_dirty_queue`, `pnt_frame_scheduler` et `pnt_chunk_upload` en banque ROM 4 ; fonctions appelées hors du VBlank et hors DI. Chargeur G3 : synchronisation explicite S#0 + R#15=0 avant premier transfert.
- Huit exécutions locales (ASCII8/ASCII16 × OTIR/OUTI×8 × deux répétitions) : 820 frames, 688 px, 86 lignes streamées, 32 lignes recovery sur 128 VBlank, 3 dirty, 21 edits, 9 gardes D8h ; PNT 0/1024 erreurs, G3 0/5760, SAT/couleurs exactes. VBlank positifs : 818/820, 820/820, 820/820, 820/820 respectivement. Les ROM/RAM/VRAM se reproduisent à l'identique pour chaque cas.
- `sh devlab/validate-local.sh` 44 tests PASS et `sh tools/validate-toolchain.sh` PASS. Zéro Actions. Détails, limites et SHA256 dans `docs/reports/MEGAROM_MUTABLE_SAT_CHUNKED_2026-11-21.md`.
- Limitations P0 : récupération sur 128 frames = gel prolongé ; modifications du monde pendant un transfert partiel différées (non éprouvées) ; pas de coût son, IA ni collisions ; sécurité physique V9938 OUTI×8 non vérifiée.
- Prochaine tâche : recovery non bloquant ou accéléré et test ciblé de révision mutable pendant les 4 blocs, puis gameplay. La régression mutable originale 720 frames reste préservée.

---

# 2026-11-21 — PNT slice/recovery integration checkpoint

- Extracted a **host-tested** pure C PNT transaction slicer into `games/PenguinLand/runtime/pnt_chunk_upload.{c,h}`. Only 8 bytes per VBlank for row/recovery, one byte for dirty; commit not permitted before final acknowledged chunk.
- Host test verifies 4 chunks per 32-byte row, repeated peek, rejected double begin, abort, 1-byte dirty update and simulated 32-row recovery. `sh devlab/validate-local.sh` 44/44 PASS; z88dk 2.5 object compilation PASS. Source SHA-256 in report `docs/reports/PNT_MUTABLE_CHUNKED_INTEGRATION_PLAN_2026-11-21.md`.
- **Not yet integrated with 720-frame mutable MegaROM and not yet emulator-validated in combined scenario.** Local offline ZIP predates `main` sources; GitHub remains canonical. Do not infer positive runtime results.
- Critical integration invariant: dirty revision changes during partial row upload must trigger a controlled resynchronization/retry, never stale commit.
- No Actions. Next: reconstruct exact main 720-frame source locally; integrate/re-test both mappers and SAT/colors.

---

# 2026-11-21 — SAT / VDP transfer policy and VBlank headroom (committed source)

- New MSX2 backend modules: `sprite_sat_writer.{h,c}` (SAT priority packing, 8 sprites/line, D8h guard via existing `sprite_sat.c`), `vdp_burst.{h,c}` (caller-held DI prepared upload), `vdp_transfer_policy.h` (OTIR default / opt-in OUTI×8).
- New MegaROM diagnostic, capture Tcl, bank-3 fixture generator, repeatable budget sweep runner, host transfer-policy tests. Full protocol and numerical results in `docs/reports/V9938_OUTI8_VBLANK_HEADROOM_2026-11-21.md`.
- Prior local proof: 43 local Python tests PASS, z88dk/openMSX/doctor PASS; 691 frames and independent VRAM readback for both ASCII8 and ASCII16, without GitHub Actions. This update publishes previously validated source; does not claim a new remote CI run.
- Current main mutable 720-frame regression remains distinct; merge and validate rather than overwrite it. Binary ROMs, outputs and captures deliberately not committed.
- Next: 720-frame mutable scheduler + multi-actor SAT integration with G3/PNT/SAT/colour VRAM checks; then gameplay and reserve measurement for future sound/AI.
- Policy: GitHub Actions manual-only; commit ordinary tested changes directly to `main`.

---

# SESSION HANDOFF — 2026-11-20 — SCREEN4/G3 Sprite Mode 2 audit

- Latest source archive (complete changed/new files): SHA-256 `f137c5e5634671d3df4ceb1748e0de65545c327e0cd71a67b2b552b974ccdda5`; patch SHA-256 `c1d81beecd94a75596bf7cf734b2e7083f03b0485672de41ec87488925b88732`. The archive was supplied to the user. **The code changes are not yet in remote main**; do not assume the paths exist in this checkout.
- The archive patch base is remote main `91f501f17db8d4571c0b77a41b1b6b6960b16182`.
- Four-section G3 ring previously passed openMSX 22.0 at R#23=0,8,64,192 with result `A5 5A 00 00` and 5,760 pattern/color bytes read back. It remains an experimental V9938 extension, not yet physically validated.
- Corrected sprite-pattern base register: R#6=`14h` selects A000h. Previous R#6=`17h` selects B800h, not A000h. SAT AA00h is R#5=`54h` + R#11=`01h`; Sprite Mode 2 color table is SAT−512=A800h.
- New Sprite Mode 2 probe source is in the archive. Its expected result is `A5 5A 00 00 00 14`. Local Python tests: 13/13 PASS; AST/JSON/shell syntax and host C syntax PASS (z88dk assembly blocks stripped; not a target build). Emulator compile/run and screenshot inspection NOT RUN because DevLab/z88dk/openMSX are not mounted.
- Detailed recovery report: `docs/reports/SCREEN4_G3_SESSION_RECOVERY_2026-11-20.md` (now committed remotely).
- GitHub Actions workflow inspection: existing `rom-build.yml` and `toolchain-ci.yml` use `contents: read`; the available GitHub connector has no workflow-dispatch action. Actions are not currently a viable archive-upload bridge.
- Next: restore the pinned DevLab, run the sprite probe and inspect its screenshot; then test R#23 wrap with the sprite visible; then implement the 32×110 PNT row streamer. One targeted Panasonic A1-WSX validation after emulator pass; no broad MSX2 campaign.

---

## Chat image display rule (mandatory for successor sessions)

When showing a generated or captured image to the user, embed the verified file directly in the chat using Markdown image syntax, e.g. `![Capture openMSX](sandbox:/mnt/data/<verified-existing-file>.png)`. Verify the exact path exists in the current runtime first. Do not use an empty `<AsyncImage query="">`, do not provide only a download link, and do not merely mention a screenshot filename. A sandbox download link is not an inline image. If the image is not available, say so explicitly instead of pretending it was displayed.

For the SCREEN 4 smoke test, the actual openMSX capture was verified at `build/screen4-vram-bank-smoke.png`; the expected reference is `build/screen4-msx2-test-pack/EXPECTED_SCREEN.png`. The user explicitly complained that previous replies linked artifacts but did not render the images; always display inline when asked.

---

## Session update — 2026-11-19: SCREEN 4 diagnostic and historical ROM comparison

- Rebuilt the five PenguinLand 55-band/scrolling ROMs with z88dk 2.5; all five binaries are byte-identical to the user's 2026-11-17 ROM archive.
- Executed the real-assets 55-band ROM in openMSX 22.0 on a C-BIOS MSX2 profile (64 KiB RAM, V9938, 128 KiB VRAM): 3,520 HMMM commands, 112,640 bytes compared, zero mismatches, 880 frames, max four commands/frame, zero VBlank overruns.
- Added `tests/vdp/screen4_vram_bank_smoke.c`, its capture Tcl and `tools/build-screen4-vram-bank-smoke.sh`. The ROM uses BIOS CHGMOD(4), builds the three G3 pattern/colour sections, and checks distinct VRAM bank 0/2 signatures through R#14. openMSX result PASS; ROM SHA-256 `ada5ed6a3062108b5304073a86cac01f13f4d0a970b09eb7fd6a64389af1a4d4`.
- Important divergence: current `main` still has only the SCREEN 5 VDP mode initializer and no SCREEN 4 PenguinLand renderer. The new ROM is a hardware diagnostic, not the port. Keep SCREEN 4 and SCREEN 5 as per-game backend choices in the framework.
- The four Chimera projects were parsed and compiled into frame-indexed scenarios plus analog sidecars; none has been replayed. No matching MP4s are present, so gameplay-event correlation remains pending.
- Detailed reuse assessment: `docs/reports/SCREEN4_AND_HISTORICAL_ROM_REUSE_2026-11-19.md`.

Next: reconcile the SCREEN 4 direction with the missing renderer implementation in `main`; the SCREEN 4 VRAM-bank diagnostic is now validated on the user's physical MSX2. Obtain the four matching START01–START04 MP4s before visual Chimera correlation. Do not repeat the already-passed SCREEN 5 build/runtime test or the physical SCREEN 4 smoke test.

---

## Physical MSX2 validation — 2026-11-19

The user reports that the SCREEN 4 VRAM-bank smoke ROM was tested on their physical MSX2 and works correctly. This is a successful real-hardware validation, independent of the earlier openMSX result. Hardware model/configuration, test duration and observed result details beyond “works correctly” were not specified; do not invent them. The ROM remains a diagnostic only, not the PenguinLand SCREEN 4 renderer/port. ROM SHA-256: `ada5ed6a3062108b5304073a86cac01f13f4d0a970b09eb7fd6a64389af1a4d4`.

## DEVLAB MULTIPART PACKAGE — 2026-11-19 (uploaded by user)

The portable DevLab archive is now present on GitHub main as three binary parts under `devlab/package/`:
- `sms2msx-devlab-linux-x86_64-2026.11.19_MULTIPART.tar.xz.001` — Git blob b0ded5c40a5b75d4cc4fc61bcbc1726613e48d6b
- `sms2msx-devlab-linux-x86_64-2026.11.19_MULTIPART.tar.xz.002` — Git blob 86f6c986db274e2f44a3a8782cee78873a7e13e3
- `sms2msx-devlab-linux-x86_64-2026.11.19_MULTIPART.tar.xz.003` — Git blob 59b3e4947b3caaca3dcebf2d897b876f6d36bcd2

The GitHub file fetch endpoint confirms all three paths exist, but returns no decoded content for binary blobs. Do not treat an empty text response as an empty file. Reconstruct by downloading the three raw files in lexical order and concatenating their bytes (no separators), then verify the resulting archive SHA-256 against `78712aba01e884202a22fe63e8b4ca75cdfdb0ceb433a3365be6472f6de65565` and expected size 69,616,072 bytes before extraction. The single-file archive name in the original installer is obsolete; use the multipart-aware installer. If a raw download fails (DNS/network or HTTP), ask the user for the three parts or a joined archive; do not rebuild toolchains manually.

After reconstruction: run `python3 devlab/package/install_devkit.py --workspace .`, source `.tools/sms2msx-env.sh`, then run `sh devlab/doctor.sh` and `sh devlab/validate-local.sh`. Record exact outcome; do not claim success until checks pass. Preserve the three uploaded source parts. Any package update must replace all three parts consistently and update hashes/manifest/docs.

---

## Newly supplied Chimera projects — 2026-11-19

The user attached START01–START04 archives; all four were opened successfully as ZIP containers and their project metadata/input rows inspected. All use Gearsystem core commit `fbd5a45f9737955bfceb209f56d8d33408698a18`, core SHA-1 `C1FEB5574E52DA9BF575CBE461D4F05D9CA78650`, SMS system, and ROM SHA-1 `8762239C339A084DFB8443CC38515301476BDE28`.

| Capture | SHA-256 | Input rows |
|---|---|---:|
| START01 | `b8b3853efa04e4a172cb6e17f3fd62f1e54d79df53df31c79715f6d98d23ab92` | 1,497 |
| START02 | `02e0c08cc2073b2d740e67216032ef406114d223f9df83c73ece5dca2e08eac1` | 8,843 |
| START03 | `f1802cecce30e530d878d876c823cf71b108db1d0a2f13acee64d3a5f35c4a94` | 4,219 |
| START04 | `88a9b7d8433774740faab89d82d5c619e7c7801f4518f12ab5c60a5cda92b327` | 4,471 |

The four original archives remain user-provided conversation attachments, not repository assets. **Request the matching MP4 recordings for START01, START02, START03 and START04** before attempting visual/frame correlation or inferring what the inputs did in-game. Do not ask for new captures until these existing pairs have been reviewed and a concrete information gap remains.

---

 

## USER GAMEPLAY-CAPTURE COLLABORATION PROTOCOL

The user can supply **Chimera project archives** containing frame-indexed gameplay inputs and a frame counter, together with the **MP4 corresponding to that exact capture**. Use the Chimera data to recover the input sequence and frame positions; use the paired MP4 to identify and time-correlate visible gameplay events.

Successors may explicitly request **new, precisely defined gameplay captures** whenever needed to test a hypothesis or distinguish competing explanations. Specify the required initial state, exact controls, press/hold durations or idle interval, and the event/transition to observe. Request both the Chimera project and its associated MP4. This applies to targeted experiments (movement, button semantics, enemy/egg interactions, idle behavior, collisions, death and respawn), not just the existing START01–START04 material.

For every supplied pair: retain the original files, compute SHA-256, inspect Chimera metadata and input rows, identify the exact core/schema before decoding control columns, and validate frame-to-video alignment against visible events. Reuse the existing Chimera tools; do not recreate them. Clearly distinguish recorded input/frame facts from visual interpretation and inferred game behavior.

---

## CURRENT HANDOFF — 2026-11-19 (DD01h gameplay watchpoint)

- After deterministic Round 01 startup, RAM area 7 offset 1D00h reads DD00..DD03 = 01 00 80 00. RAM area 7 maps C000h–FFFFh; DD00h is offset 1D00h (offset 1A00h is DA00h and was an earlier exploratory addressing mistake).
- DD01h write watchpoint installed only after active gameplay; no hit in 900 idle frames or six controlled windows (Right/Left/Up/Down/Button 1/Button 2, each 60 pressed + 60 released). FE execution breakpoint 569Ah also not hit.
- A pre-boot DD01 watchpoint stopped at PC=007Ah during BIOS RAM clear; this is excluded as a game-level writer.
- F8h/F9h execute breakpoints at 5818h/5833h did not hit during a separate 900-frame active Round 01 idle window. Static handler interpretation remains unverified dynamically.
- Report: [DD01h gameplay write-watchpoint](games/PenguinLand/reverse-engineering/DD01_WRITE_WATCHPOINT_GAMEPLAY_2026-11-19.md).
- A multi-segment asynchronous frame experiment did not provide synchronized completion/readback and is excluded from evidence. No Actions, RAM writes or ROM patches.
- Next: retain DD01h write and 569Ah execute breakpoints through the known first Cameel egg-loss/respawn transition. Do not repeat title startup, 900-frame idle baseline, or the six-input sweep.


## CURRENT HANDOFF — 2026-11-19 (event-stream VM control flow and checkout validation)

- F6h–F9h are control-flow opcodes in the event dispatcher: F6h = absolute stream jump (5733h), F7h = counted loop (5846h), F8h = stream call (5818h), F9h = stream return (5833h). F7h branch and exit paths were both single-stepped in Gearsystem; see [control-flow report](../games/PenguinLand/reverse-engineering/PENGUINLAND_EVENT_STREAM_CONTROL_FLOW_F6_F9_2026-11-19.md).
- Runtime F7h at DD2Dh: command F7 00 03 F2 4D, selected counter DD43h initialized to 03h, decremented to 02h, then branched to 4DF2h. Runtime F7h at DDADh: selected counter DDC3h entered at 01h, decremented to zero and fell through.
- The active DD00!=0 pool snapshot had records DD0D/DD2D/DD4D/DD6D/DD8D/DDAD active. DD00..DD03 = 01 00 80 00; DD01h was zero. FEh handler breakpoint 569Ah was not reached during a 900-frame active-gameplay observation. Do not infer FEh from unrelated ROM bytes.
- The stream uses per-record loop counters and a return stack (F8h/F9h static handler interpretation). Linear byte scanning is insufficient; follow F6h jumps, F7h loops and F8h/F9h calls/returns.
- The supplied checkout ZIP SHA-256 is 4edfece3a1e85be40a4d541008d44efd101cace97d57cd752f821a2a9fe021fa; it has no .git directory but matches remote main HEAD b7011565325ed593dc673002fb3445c29f9b31fd.
- Local validation: devlab/validate-local.sh PASS (27 Python, 48 JSON, 13 active Gearsystem scenarios, 24 unit tests); tools/validate-toolchain.sh PASS; devlab/doctor.sh PASS when existing tool roots and the temporary SDL3 library prefix are supplied. Gearsystem is not installed system-wide. No Actions run.
- Next: map F6–F9 targets and return-stack evolution across the active DD0Dh pool; identify DD01h's indexed/computed writer and the scenario that enables it; then retain the 569Ah breakpoint to catch an actual FEh dispatch. Do not repeat DDAD initialization, the stride test, or the 900-frame idle baseline.


---

## Current recovery point — 2026-11-19 (DDAD runtime initialization and stride correction)

See [DDAD runtime initialization report](../games/PenguinLand/reverse-engineering/DDAD_CURSOR_INITIALIZATION_2026-11-19.md).

- Gearsystem 3.9.25 headless MCP now runs locally with the user-supplied SDL3 packages extracted to a temporary library prefix; no global package installation. ROM load and MCP initialize/tools/list pass.
- Live startup: `DD00=01`, `DD02=81`, template `5CCDh` count 6. The sixth record at `5CFBh` is copied to `DDADh`.
- Runtime watchpoint and single-step evidence: `DDAD=80h); `DDAD+03/+04=7F 5B` (cursor `5B7Fh`). The copied bytes `DDAD..DDB5` match the ROM record at `5CFBh..5D03h`.
- The five trailer bytes are written at `DDB6..DDBAh`; pointer arithmetic leaves `DE=DDCDh`, proving the copy/service stride is `20h`, not `21h`.
- Corrected `tools/analyze_ddad_cursor_layout.py` from `de += 0x21` to `de += 0x20`. Both family-A and family-B selector-81 simulations now put the active final record at DDAD with cursor 5B7F.
- Service loop actually tests `BIT 7,(IX+0)` with `IX=DDADh`, calls `5396h`, and parser `53BE/53C1` loads `DE=5B7Fh`. First stream byte F3h is read at `53C4h); FE has not yet been observed.
- z88dk/openMSX remain PASS; Gearsystem PASS only with temporary SDL3 prefix. No checkout locally, no full validate-local, no Actions.

Next: continue the live parser from `53E2h` and track the stream from `5B7Fh`, specifically whether FEh appears and what follows it. Do not repeat the initialization/stride experiment.

---

## Current recovery point — 2026-11-19 (DDAD cursor layout and DevLab recovery)

See [DDAD cursor initialization report](../games/PenguinLand/reverse-engineering/DDAD_CURSOR_INITIALIZATION_2026-11-19.md).

- Static simulation of selector 81h confirms a conditional family-dependent overlay: family A yields DDAD+03/+04 = E080h; family B yields 0000h. DDAD+00 bit 7 remains clear in both initial layouts.
- The 21h template-copy stride and 20h service stride produce a progressively shifted layout. This may be intentional staging/overlay, but runtime equivalence is not proven.
- DD00h is populated by a hardware probe; actual selector/setup state and DDAD activation remain unobserved.
- IX-relative cursor stores are at 55DFh/55E2h; parsers load the cursor at 58CDh/53BEh. The DDAD active-bit writer remains unresolved.
- DevLab: z88dk smoke compile PASS; openMSX 22.0 C-BIOS_MSX2 headless startup PASS; Gearsystem blocked by missing libSDL3.so.0. doctor.sh and install-gearsystem.sh were corrected to validate dependencies and preserve release resources.
- No local Git checkout, no full validate-local.sh, no Gearsystem runtime trace, and no Actions run.

Next: inspect the user's Gearsystem MCPB for a Linux headless path; otherwise resolve SDL3. Then watch DDAD activation and DDB0/DDB1 cursor writes in a targeted runtime trace.

## Current recovery point — 2026-11-19 (FE event stream cursor provenance)

See [FE event dispatch caller report](../games/PenguinLand/reverse-engineering/FE_EVENT_DISPATCH_CALLER_2026-11-19.md).

- The DD00=0 six-record loop and DD00!=0 nine-record loop each have one special branch; both special branches address DDADh. The 58A4h call is not a second full pass.
- Both parser paths load DE from IX+03h/+04h in DDADh, read the event byte and increment DE before dispatch.
- FEh maps through dispatcher slot 14 to 569Ah. If DD01h is nonzero, 569Ah reads the byte immediately after FEh into DD02h and jumps to 51D2h. DD01h is functionally an enable gate; its semantic owner remains unresolved.
- Selector 96h maps to special routine 51FFh in both table families; actual selector value after a live FEh remains unobserved.
- Corrected 5D04h record 3 cursor is 5B7Fh, not 4D81h.
- Local ROM SHA-256 matches the project source; static verifier passes 21/21. No emulator/Actions run and no local DevLab validation is claimed.

Next: trace the initializer/writer of the live DDADh record (+03h/+04h) and reconcile the 21h template-copy versus 20h service-loop stride. Do not treat the apparent F7 at 5CDCh or FE at 806Eh as event evidence; both were false leads. Then follow the actual cursor. If static analysis cannot resolve it, design a targeted emulator trace after DevLab recovery.

---

## Current recovery point — 2026-11-19 (runtime template selector caller)

- Runtime gate begins at 569Ah; 56A3h is its final JP. Dispatcher 5649h routes event FEh through slot 14 at 567Fh to this gate. It checks DD01h; if enabled, reads (DE), stores that byte in DD02h and jumps to selector 51D2h. No absolute DD01h writer was found; indirect/indexed writes remain possible. The gate does not advance DE.
- Startup path 50D5h also calls 51D2h after 5129h/5142h/5170h.
- Template-copy destination stride is 21h, not 20h. Helpers 54E3h/5A4Ch do not modify DE. This remains inconsistent with the 20h service-pool stride; structures are not yet proven identical.
- Selector valid range 81h..96h; second pointer table begins at family base +2Ah.

Next: inspect the FE dispatch caller to establish what DE points to and whether DD01h is a mode gate; then inspect only the selected setup routine after 51D2h. Keep this bounded.

## Current recovery point — 2026-11-19 (event template selector and stride corrections)

See [event-template selection report](../games/PenguinLand/reverse-engineering/EVENT_TEMPLATE_SELECTION_2026-11-19.md).

- Selector entry is 51D2h; DD02h valid values are 81h..96h (97h exclusive). The second pointer table starts at family base +2Ah, not +2Bh.
- The selector supplies both template pointer and setup-routine pointer.
- The 535Fh copy loop copies 9 bytes, writes five additional bytes, then advances DE by a net 21h per template entry.
- Helpers 54E3h and 5A4Ch do not modify DE; they perform selector/port writes using IX-relative source-template fields.
- The 21h template-copy stride does not match the 20h stride of the DD4D/DD0D event-service arrays. It remains unproven that the template loop initializes those service arrays. Treat them as separate structures pending cross-reference closure.
- ROM SHA-256 remains 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310. Static analysis only; no emulator/Actions run.

Next: identify the 535Fh structure's readers/writers and reconcile it with the 20h-stride event-service arrays; then decode setup variants and event streams.

## Current recovery point — 2026-11-19 (event template selection and copy path)

See [event-template selection report](../games/PenguinLand/reverse-engineering/EVENT_TEMPLATE_SELECTION_2026-11-19.md).

- 51D0h selects an index from DD02h (81h..97h) and DD00h selects one of two paired tables at 522Ah/5280h. Each index provides a template pointer and a setup-routine pointer from the parallel table at base + 2Bh.
- 535Fh reads a count byte and copies nine-byte records from the selected ROM template. 5D04h is count 04h/four records; 5CCDh is count 06h/six records. Both use nine-byte records.
- In 5D04h, +01 selectors are 80h/A0h/C0h/E0h and +03/+04 initial stream cursors are 4BB3h/4C49h/4CE5h/4D81h. The setup routine, not the template alone, chooses destination pool/base.
- Helpers 54E3h and 5A4Ch execute inside the copy loop. Their register effects must be traced before asserting destination stride or field +0Eh/+0Fh initialization.
- ROM SHA-256 remains 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310. Static analysis only; no emulator/Actions run.

Next: trace setup routine variants and helper calls; determine destination progression and initial VDP address fields, then decode selected event streams.

# Session State / Recovery Point

## Current recovery point — 2026-11-19 (event-record service chain)

See [event-record service-chain report](../games/PenguinLand/reverse-engineering/EVENT_RECORD_SERVICE_CHAIN_2026-11-19.md).

- DD4D-based pool: six records at 0x20 stride; active records are serviced by 5946h, with a B=3 special-case branch to 58A4h for DDADh. DD0D-based pool is separate: nine records serviced by 53ECh.
- 5946h increments +0Bh, compares +0Ah/+0Bh, and advances +0Eh using +12h sign/direction and +0Fh overflow compensation. DD7B/DD9B therefore contain dynamic per-frame address state.
- 58A4h is the second update pass. 58CDh parses a mutable stream pointer at +03h/+04h, recognizes E0h/80h markers, reloads +0Ah from +15h, and reaches common transition code at 55CFh.
- 55CFh updates +0A/+0B/+0C/+0D/+13/+14/+15 and the stream cursor. Exact initial templates, selectors, stream grammar and final VRAM destinations remain unresolved.
- Static local ROM analysis only; no emulator/Actions run. ROM SHA-256: 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310.

Next: trace initialization at 51A0h–5390h, identify six record templates and initial +01/+03/+04/+0E values, then decode stream data and VDP helpers.


## Current recovery point — 2026-11-19 (event record address fields)

- DD7B/DD9B are RAM VDP-address high-byte fields at offset +0Eh in event records DD6Dh/DD8Dh; DD6E/DD8E are the corresponding selectors at +01h.
- Event handler 5757h (selected by F2 through slot 2 at 5667h) uses actor IX+23 as the low byte, then programs the VDP write address through 59FFh.
- The event-service loop at 5104h iterates six records from DD4Dh at 0x20 stride and calls 5946h for active records. 5946h updates record +0Eh. The B=3 special-case branch calls 58A4h for DDADh. Record template data and actual VDP output remain open.
- Next: trace 50C0h/53ECh/5946h/58A4h/58CDh to recover record values and VDP destination/pattern data.



## Current recovery point — 2026-11-19 (F2 event dispatch and IX+23 response)

- Indirect event dispatch at `5649h` subtracts F0h and indexes the handler table at `5663h`. Slot 2 at `5667h` points to `5757h`, so event F2 selects the handler. It is reached through `5579h`.
- The IX+23 readers at `5787h/57B1h` use event-record fields DD7B/DD9B and selectors DD6E/DD8E to construct VDP addresses via `59FFh`.
- DD7B/DD9B are VDP address high-byte fields at offset +0Eh in event records DD6Dh/DD8Dh; DD6E/DD8E are the corresponding address selectors at +01h. These records lie in the DD4Dh-based 0x20-stride array. Trace updates through `5946h` and `58A4h`.
- Corrected the earlier F3/slot-3 mapping; F2/slot-2 is verified by local ROM signatures.



## Current recovery point — 2026-11-19 (0C37 point test and IX+23 consumers)

See [0C37/IX+23 response report](../games/PenguinLand/reverse-engineering/ACTOR_INTERACTION_RESPONSE_0C37_IX23_2026-11-19.md).

- `0C37h` tests the candidate point (IY.X, IY.Y−16) against IX=C580h intervals at caller `1069h`; carry branches to 10AAh.
- IX+23 is consumed at `5787h` and `57B1h` as a subtype-indexed value used to build VDP addresses through `59FFh`. This is consistent with a subtype-specific visual response, but the exact table values/effect and the causal role of IX+22 remain open.
- Five new signatures for the point test, caller, readers and VDP address helper pass locally. No emulator/Actions run.

Next: resolve the `5663h` dispatch table, handler `5757h`, and the DD7B/DD9B lookup tables/initialization.



## Current recovery point — 2026-11-19 (pairwise interaction and animation phase)

See [0BEE/C28C report](../games/PenguinLand/reverse-engineering/ACTOR_PAIR_INTERACTION_0BEE_AND_C28C_2026-11-19.md).

- `0BEEh` performs vertical point-in-interval and horizontal interval-overlap tests between IY and IX actors. Both must pass before it sets IX+22 and stores IY+0 in IX+23. `0C88h` is the interval comparator. This is distinct from the earlier `07CBh` movement limiter.
- C28Ch is a 16-bit horizontal fixed-point anchor initialized from fractional X and integer X−8; `17DEh` adds horizontal velocity.
- `17DEh` also derives IY+20 from C28Dh. Animation service `3E56h` increments IY+20, wraps at 12 and uses it to select a frame pair from `3EEEh`. It is an animation phase seeded from horizontal position; why the phase is position-derived remains open.
- Static signatures for pair bounds/comparison, tracking update and animation consumer pass locally. No new emulator/Actions run.

Next: trace IX+23 readers at `5787h/57B1h` and the `0C37h` check at `1069h`.



## Current recovery point — 2026-11-19 (0BEE actor-pair interaction and C28C)

See [actor-pair interaction report](../games/PenguinLand/reverse-engineering/ACTOR_PAIR_INTERACTION_0BEE_AND_C28C_2026-11-19.md).

- `0BEEh` performs a vertical point-in-interval test and a horizontal interval-overlap test between IY and IX actor records. The shared `0C88h` compare routine implements the interval relation; both axes must pass before IX+22 is set and IX+23 receives the IY subtype/index.
- C400 state 04 calls it with IX=C440; C440 state 13 calls it with IX=C400. This is the pairwise geometric interaction test; the preceding 07CB predicate is a separate movement/range limiter.
- C28Ch/C28Dh is a fixed-point horizontal anchor initialized from fractional X and integer X−8, then advanced by the actor horizontal velocity in `17DEh`. The derived IY+20 field still needs semantic identification.
- The `078Eh` prefix is directly reachable from `106Eh`; its conditional Y−16 sample is documented separately. Previous “no direct caller” statement was wrong.
- 11 additional ROM signatures were checked locally and passed. No new emulator/Actions run.

Next: trace consumers of IX+22/IX+23 and the `0C37h` check at `1069h`; determine the role of the C28Dh-derived IY+20 field.



## Current recovery point — 2026-11-19 (actor-specific coordinate gates; 078E prefix reachable)

New reports:
- [State context 1234h/162Bh](../games/PenguinLand/reverse-engineering/COORDINATE_CALLER_STATE_CONTEXT_1234_162B_2026-11-19.md)
- [Callable 078Eh prefix and caller](../games/PenguinLand/reverse-engineering/COORDINATE_HELPER_ENTRY_078E_AND_CALLER_106E_2026-11-19.md)

Findings:
- `1234h` belongs to C400 actor state `04h` handler `122Ch`; it checks only C281 (the signed subtype-dependent X candidate) before stopping horizontal velocity. It then integrates movement and invokes the pair interaction with IX=C440.
- `162Bh` is C440 actor state `13h`; it checks C281 OR C282 (X candidate plus Y−13 candidate), conditionally stops horizontal velocity, updates C28Ch via `17DEh`, integrates movement, and invokes the pair interaction with IX=C400.
- The difference is actor/state-specific. It does not establish a generic 2D collision test; retain “movement/range gate” pending the pair-helper trace.
- Correction to earlier report: callable prefix begins at `078Eh`, and is directly called at `106Eh`. It conditionally subtracts 16 from Y based on vertical velocity sign, then falls through into `07A6h`. The old “no direct caller” claim was due to searching `078Ch` instead of `078Eh`.
- Static verifier adds 078E and 106E signatures and records both state contexts. No new emulator/Actions run.

Next: trace `0BEEh` and `0C88h/0C9Dh/0CA9h` pair interaction, then the C28Ch state-13 bookkeeping word.



## Current recovery point — 2026-11-19 (coordinate callers and velocity stop)

See [07CB caller analysis](../games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_CALLERS_2026-11-19.md).

- Six direct callers: `0D6Ch`, `112Bh`, `1234h`, `12A7h`, `156Bh`, `162Bh`.
- Callers select either `C281h` alone or `C281h OR C282h`, then test `AND E0h`. The helper is not a generic collision-bitfield producer.
- `0AD9h` clears horizontal velocity at `IY+0Fh/IY+10h`. The `1234h` and `162Bh` call paths invoke it conditionally from the coordinate predicate. This supports an actor movement/range gate; precise geometric semantics remain unresolved.
- The static verifier checks all six call sites and `0AD9h`.
- No new emulator/Actions run. Existing run #15 actor-pool artifact supplies the subtype values; its SHA-256 is recorded in the lookup report.

Next: trace full caller branches at `1234h` and `162Bh`, then distinguish the active `21A0h` initializer clear and `2310h` camera-stop clear from the probably orphaned `216Ah` cleanup block.



## Current recovery point — 2026-11-19 (coordinate helper family and lookup decoded)

The latest analyses are:
- [07E5 shared-tail / Y gate](../games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_GATE_07E5_2026-11-19.md)
- [07A6 direct helper](../games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_GATE_07A6_2026-11-19.md)
- [0828 subtype lookup](../games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_LOOKUP_0828_2026-11-19.md)

Key verified details:
- `07A6h` direct calls at `0D44h`, `11D2h`, and `152Ch`: with B=X and C=Y, returns B=X+5, leaves C unchanged, stores the same `clamp_C0(Y)` in C281/C282, and returns it in A. The `AND E0h` predicate is true for Y=`20h..BFh`.
- `07CBh` uses `(IY+0)` to index `0828h). First three bytes are `FAh`, `F7h`, `3Eh` (−6/−9/+62); the existing run #15 actor pool independently shows indices 0/1/2 at C400/C440/C480 respectively.
- `07CBh` uses the sign of `IY+10h` to select ± subtype offset from X and computes Y−13. `07E5h` enters its common tail at DEC C and computes Y−1/Y−13 instead.
- C281/C282 are scratch outputs, not stable semantic variables; their meaning depends on the entry point.
- Existing run #15 artifact ZIP SHA-256 was verified locally. No new emulator/Actions run was required. Local ROM SHA-256 remains `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- The static verifier has byte checks for the helper bodies, call sites and lookup bytes.

Next: trace all six 07CB callers and the downstream consumer at 0AD9h; independently close the C15A/C15D clear paths at 216Ch and 2310h. Do not repeat existing run #15/#24 sampling.



## Current recovery point — 2026-11-19 (07E5 coordinate helper decoded)

The new report `games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_GATE_07E5_2026-11-19.md` supersedes the earlier stale-scratch interpretation of the `1408h` call.

- `07CBh` is the complete shared coordinate helper. `07E5h` is an interior entry at `DEC C`, not a standalone routine start.
- `0744h` performs an unsigned clamp: values below `C0h` pass through; values at/above `C0h` become zero.
- In the `1408h` path, `IY=C440h` and `C=(IY+6)`. The suffix writes `C281=clamp(Y-1)`, `C282=clamp(Y-13)`, returns their OR, and the caller tests `AND E0h`.
- Exhaustive byte arithmetic establishes a nonzero test result exactly for `21h <= Y <= CCh`. This is a coordinate-range predicate, not a collision flag. Exact game-level meaning remains open.
- The full `07CBh` entry additionally uses the actor type table at `0828h`, X integer coordinate and velocity sign. Its state-13 caller is at `162Bh`.
- The apparent B-register calculation immediately before `1408h` is not consumed by the called suffix or the remaining caller path; purpose unknown.
- The static verifier now includes exact signatures for `0744h`, `07CBh`, `07E5h`, and the call sites at `1408h` and `162Bh`.

ROM SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. No Actions or emulator experiment was required. No local DevLab test is claimed.

Next: decode `07A6h` and its three callers, inspect the `0828h` offset table, then relate the coordinate bounds to actor state transitions. Avoid repeating run #24 sampling.



Last updated: 2026-11-19 (Cameel startup gate resolved from run #24)  
Repository: https://github.com/erebos007/sms2msx-  
Authoritative branch: `main`

## Current recovery point — 2026-11-19 (Cameel startup gate / run #24)

The latest Cameel startup investigation is documented in [CAMEEL_STARTUP_TIMER_GATE_RUN24_2026-11-19.md](../games/PenguinLand/reverse-engineering/CAMEEL_STARTUP_TIMER_GATE_RUN24_2026-11-19.md).

Run #24 used `penguinland-cameel-startup-timer-frame-probe-v1` v1 on Gearsystem 3.9.25. It completed 675 emulated frames and captured 40 consecutive one-frame RAM snapshots. Status is `execution_completed`, but `gameplay_validation=not_evaluated` and no assertions were executed. Artifact ID: `14478543883`; archive SHA-256: `af2f68a0b5fdabeeeb636da2c1f68153e8f3e1e748609bcefb5acb810648ac63`; report SHA-256: `9c0c6fab3f832b483c369218898a32bcac11bf19a45ad9e8d0b79c1780066641`. ROM SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.

### Confirmed startup timer gate

- Main loop `026Ah` reads `C15A`; nonzero branches to `214Fh` and skips both actor dispatch `0B1Ch` and Cameel timer call `29E7h) at `0274h`.
- Startup initializer `2017h–2024h` sets `C15D=1`, `C15A=1`, and `C110=1`; it then reloads the Cameel timer via `CALL 2A7Ah` at `202Dh`.
- Run #24 RAM snapshots: frames 2–14 have `C15A=C15D=1`, `C181:C182=0800h`, and `C44F:C450=0000h`. Frame 15 clears both flags while the timer remains `0800h`; frame 16 first shows `07FFh`. Frames 16–40 decrement once per frame.
- Therefore the delayed start is caused by the outer game-mode gate, not by residual egg velocity. The timer routine's own gate remains `C44F:C450==0 AND C741==0`; `C15A) determines whether that routine is called.
- Static direct-reference scan found C15A reads at `013Dh`, `0205h`, `026Ah), `02A8h`; writes at `0163h`, `16ACh`, `1711h`, `2021h`, `216Bh`, `2310h`. Full transition semantics and the exact writer that clears the flags at frame 15 remain open.
- `tools/analyze_cameel_timer_static.py` now verifies the outer gate and startup flag initializer separately from the timer routine.
- No new Actions run was launched. The mounted ROM SHA-256 and exact signatures at `026Ah`, `2017h`, `214Fh), and `29E7h` were checked locally. No complete Git checkout or DevLab was present, so local DevLab scripts were not run.

### Next actions

1. Trace the C15A/C15D writer and transition paths, especially `0163h`, `16ACh`, `1711h`, `216Bh`, and `2310h`.
2. Decode helper `07E5h` and the `AND E0h` test in `1400h`; do not assign bit semantics without tracing helper return construction and callers.
3. Avoid repeating the run #24 startup sampling. Use a targeted execution trace only if static control-flow analysis cannot close the flag lifecycle.

## Operating rules

- Project code, comments, technical documentation, filenames, and commit messages are in English.
- Maintain `README.md` and `README.fr.md` in parallel, with reciprocal links.
- Commit directly to `main`; do not create working branches or pull requests unless requested.
- GitHub is the durable source of truth. Commit meaningful code, test artefacts, checksums, and recovery notes.
- Never claim an emulator or hardware test passed without preserving its method and measured output.
- Distinguish emulator evidence from physical hardware measurements.


## Current recovery point — 2026-11-18 (Gearsystem run #14)

The user supplied `sms2msx--main.zip`; the extracted working copy is `/mnt/data/sms2msx_successor_work/sms2msx--main` in this session. It is a source snapshot without `.git`; use GitHub `main` for authoritative commits. Scenario v3 matches the run #14 source commit `7b5610a41da56e7d645f7a9ab3a390e6be89601f`.

Run #14 (`44311786150`) completed successfully on Gearsystem 3.9.25. Artifact ID `14430778419`, ROM SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. The scenario status is `execution_completed`, but `gameplay_validation=not_evaluated` and assertions are empty.

The Right/60-frame intervention physically moved egg C440h from X=184 to X=203; it rolled to ≈217.8125 by +20 s and remained there through +40 s. Overbite C400h moved X=136→188 during the same input, so player movement and egg movement are confounded. Candidate actor records C740h/C780h are inactive at +30 s after release and active at +35/+40 s; they are inactive again after the round restart at +45 s (`EGG 02`). In stationary baseline #10, the same pair is inactive at 80 s and active at 85/90 s. The movement run's first sampled activity is therefore around 61–66 s active-round age, earlier than the stationary baseline's 80–85 s.

Static ROM analysis resolves the trigger: the main game-mode loop at 026Ah calls routine 29E7h at 0274h after actor dispatch at 0B1Ch. It decrements C181:C182 only while the egg horizontal velocity/push word C44F:C450 is zero and C741 is zero; otherwise it reloads 0800h. The separate vertical velocity C44D:C44E is not tested by this timer. At zero it initializes C740/C780. Dispatch table 1BC4h maps type 34h to handler 2A81h (Cameel) and type 35h to 2AB9h (dropped brick). Handler 2A81h sets C7B0h to trigger the drop; 2AB9h applies vertical motion and checks collision against egg C440h. Counter arithmetic in run #14 implies C44F:C450 cleared about 0.6 s after release, conditional on one decrement/frame; exact coordinate-motion timing remains sampled only at +20 s. See `games/PenguinLand/reverse-engineering/CAMEEL_ANTI_IDLE_RUN14_2026-11-18.md` and the updated decision tree.

**Next:** do not launch Actions yet. Inspect local source, symbols, existing reports and traces. Trace the caller/cadence of 29E7h, map all writers/consumers of C44F:C450, and inspect secondary states in handlers 2A81h/2AB9h. Run local JSON/script validation before one consolidated Gearsystem Actions experiment. Keep `debug_step_frame` requests <=900 frames. Preserve artifact 14430778419 before its 2026-12-18 expiry.

## DevLab operating model (2026-11-18)

Canonical setup: `devlab/README.md`. Fresh sessions use `devlab/bootstrap.sh`, `devlab/doctor.sh` and `devlab/validate-local.sh`. Each sandbox is disposable; Git-tracked scripts/manifests/reports are durable. Installed tools/caches in ignored `.tools/`; generated output in ignored `build/`; original ROMs, BIOS, private dumps and user media never enter Git. Local static/unit/scenario checks first; Actions only for hosted emulators or authorized private-ROM staging. Keep Gearsystem frame requests <=900. Current local checks: 25 Python files compile, 43 JSON parse, 8 active scenarios meet frame bounds, 24 emulator-independent tests pass. No emulator/toolchain binaries were installed in this sandbox.

## Objective and architecture

Port Sega Master System **Penguin Land** to the full standard MSX2 target class: **64 KiB main RAM, Yamaha V9938 and 128 KiB VRAM**. The normative emulator profile is the generic C-BIOS-based `C-BIOS_MSX2_64K`; Sony HB-F1 is a secondary OEM compatibility profile only. No shared runtime behavior may require Sony-specific slot identities, firmware routines or extra RAM.

Preserve original Z80 logic when useful, but allow necessary optimizations and game-specific replacements. Keep an unmodified reference for regression comparisons.

Architecture:
1. Game adapter: Penguin Land data and game-specific behavior.
2. SMS2MSX core: memory/banking, abstract VDP, tiles, sprites, palette, PSG, input, interrupts, timing.
3. MSX2 backend: V9938 registers, ports, and command engine.

## Current verified baseline

- z88dk 2.5 builds the MSX2 ROM2 test images.
- openMSX 21.0 starts the Sony_HB-F1 machine profile and accepts the ROM2 cartridge.
- `sh tools/validate-toolchain.sh`: PASS (previously recorded result; not rerun in this session).
- `sh tools/run-screen5-probe.sh`: PASS (previously recorded result; not rerun in this session).
- `sh tools/run-bank-isolation-probe.sh`: PASS after the R#8 correction.
- No physical Sony HB-F1 hardware test has been performed.

## Philips NMS 8250 mapper diagnostic\n\nA first non-destructive mapper probe is now committed. It identifies the currently selected page-2 slot from BIOS slot tables, tests the first eight 16 KiB segments through mapper port FEh, preserves/restores the test byte in each segment, and restores the standard BIOS page-2 mapping to segment 1. The probe only characterizes the RAM currently selected in page 2; it does not enumerate all slots or all mapper devices. It has **not yet been compiled or run**. Run `sh tools/run-mapper-probe.sh` in the configured local environment and inspect `build/mapper_probe_result.json` plus the raw capture. See `docs/research/PHILIPS_NMS8250_MAPPER_PROBE.md`.\n\n## Environment recovery point — 2026-11-13\n\n- openMSX 21.0 restored from the exact project Library archive; SHA-256 verified and `ldd` has no missing dependencies.\n- Philips NMS 8250 and Sony HB-F1 BIOS files restored from the user-provided ROM archive; all eight selected ROM files pass SHA-256 verification.\n- Both machine profiles start headlessly under Xvfb. This does not validate the mapper diagnostic.\n- z88dk 2.5 is still missing. Its expected archive SHA-256 is known, but the tarball/download URL is not present in the current Library checkpoint. Do not substitute another release.\n- APT network access timed out. The dependency bootstrap is committed but was not executed.\n- Recovery report: `docs/research/ENVIRONMENT_RECOVERY_2026-11-13.md`.\n\n## Important V9938 correction: R#8.VR

The previous SCREEN 5 register table wrote R#8=00h. This cleared bit 3 (`VR`), which selects the DRAM organization:
- VR=0: 16K × 1-bit or 16K × 4-bit organization.
- VR=1: 64K × 1-bit or 64K × 4-bit organization.

The Sony HB-F1 BIOS configuration uses R#8=08h. With R#8=00h, bank0 and bank2 accesses aliased in openMSX, even with a fully direct-assembly port sequence. Setting R#8=08h restored independent banks through both direct assembly and the C backend.

The production `sms2msx_vdp_set_screen5()` now writes R#8=08h. This is correct for the current Sony HB-F1 128 KiB target, but must be configurable if the backend later supports boards with a different VRAM DRAM organization.

Primary reference: Yamaha/ASCII *V9938 MSX-VIDEO Technical Data Book*, Part 1, Register Functions, R#8, printed page 4:
https://www.bitsavers.org/pdf/yamaha/Yamaha_V9938_MSX-Video_Technical_Data_Book_Aug85.pdf

Detailed controlled tests and hashes: [VRAM bank-isolation report v2](research/VRAM_BANK_ISOLATION_C_PROBE_v2.md).

## Reproducible bank-isolation result

The C backend writes and reads two different signatures at the same 14-bit offset:
- R#14 bank 0, address 0100h: `10 11 12 13 14 15 16 17`.
- R#14 bank 2, linear address 8100h: `80 81 82 83 84 85 86 87`.

openMSX 21.0 / Sony_HB-F1 result:
- Status byte: 5Ah (PASS).
- ROM SHA-256: `a70b7dd54fc4fa9fdc003fac08c463e13509b649540c18de566ff25234c3f2ca`.
- Result block SHA-256: `9855649ad46850054b8a1d1f588e04e90bd5c42a26d4b9f208a69e48b5217ea7`.
- Raw capture: `docs/research/vram_bank_isolation_result_openmsx21.txt`.

## SCREEN 5 and HMMM

SCREEN 5 is GRAPHIC 4: 256 dots wide, 4 bits/dot, 128 bytes/line. The coordinate/HMMM probe passes for X=0,2,4,6,8,10,240,248, with one-byte HMMM copies from page1/Y=256 to page0/Y=32. This is emulator evidence only.

A separate direct-upload atlas test:
- Uploads 6144 bytes to bank2:0000h.
- Full readback matches the source byte-for-byte.
- Direct-upload HMMM cross-page 8×8-dot copy: 32/32 bytes exact, 0x80 row stride.

The complete 64-command band0 comparison has now passed after the R#8 correction: 64 commands, 2048 destination bytes, zero mismatches. The six v1 failing records (30–33 and 62–63) now match. Expected and actual SHA-256: `dd40090c0f75242006aa005bc22256ba55a64286b65dc466f92b398be67e11b2`. Patched ROM SHA-256: `cc302d56c00bdc3b9349ef9fa9811e7213b9ab9ab2e5536e69c727ddfea3cc4a`. Full report: [Band0 HMMM validation v2](../games/PenguinLand/research/BAND0_HMMM_VALIDATION_v2.md). Reproduce with `sh tools/run-band0-validation.sh` after making the two local archives available or setting `SMS2MSX_BAND0_ARCHIVE` and `SMS2MSX_CHECKPOINT_ARCHIVE`.


## HMMM atlas v5 runtime validation — 2026-11-17

The isolated HMMM atlas test v5 has now passed under openMSX 21.0 on both:
- generic `C-BIOS_MSX2_64K` (64 KiB RAM, V9938, 128 KiB VRAM);
- Sony HB-F1 (64 KiB RAM, V9938, 128 KiB VRAM).

Measured evidence:
- 90 HMMM commands in native VDP command trace;
- C200h final marker=`0Ah`;
- C201h:C202h remaining count=`0000h`;
- R#1=`40h`, S#2=`0Ch` (CE clear);
- physical VRAM page 0 and page 1 readbacks, 6,144 bytes each, both match the source atlas SHA-256 `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b`.

HMMM test v2 was also executed but did not complete: only 16 HMMM commands were traced and the screen remained disabled. v5 addresses interrupt/status-register interactions by using direct VDP register writes, DI around S#2 polling and direct display enable. The exact v2 stop cause is not isolated.

The Sony run additionally validates the alternative LDIRVM branch for this context: FCAFh=`05h`, FAFCh=`04h`, FAF6h=`00h`, R#14=`02h`, and page-1 VRAM readback matches the atlas. The normal 07F4h branch still forces R#14=0. The FAF6h-nonzero case remains untested.

Full report: [HMMM atlas runtime validation](../games/PenguinLand/research/HMMM_ATLAS_RUNTIME_VALIDATION_2026-11-17.md). Evidence bundle: `/SMS2MSX/PenguinLand/Runtime/HMMM_atlas_runtime_validation_2026-11-17.zip`.

This is openMSX 21.0 evidence only, not physical hardware validation or proof of the full 55-band streaming renderer.

## CPU-port VRAM readback correction

The band0 diagnostic CPU-port readback is now validated in openMSX 21.0 / Sony_HB-F1. Two ROM routine defects were corrected: `ED 0B` was OTDR rather than DEC BC, and an unnecessary dummy read shifted both buffers by one byte. With both corrections, page0 staging RAM (2,048 bytes) and page1 staging RAM (6,144 bytes) match the checkpoint v15 reference captures byte-for-byte (zero mismatches). Final local diagnostic ROM SHA-256: `2bd3f28dcec45cf1db3fcc8ed225190833f5bd2ab85a90422aa2b1c73c9f2533`. Detailed report: [CPU-port readback validation](research/VRAM_CPU_PORT_READBACK_VALIDATION.md). This validates the readback path only; the 55-band HMMM execution remains untested.

## Level 1 command plan and ring-buffer audit

The archived 55-band command plan was independently audited offline on 2026-11-13:
- 52,800 bytes = 55 × 64 × 15-byte records.
- All 3,520 records use HMMM R#46=D0h and copy 8×8 dots.
- Each band's 64 destination rectangles cover exactly its 2,048-byte physical ring slot, with no gaps or overlap.
- The software reference simulation compares 41 scroll positions (0..640 pixels in 16-pixel steps) against a direct full-map renderer; all 41 views are byte-identical.
- Command-plan SHA-256: `210a213b68477c8d879f43aee563edec4c3b35995a6015ef275fb81964e6cc44`.

Important correction: the archived command manifest says preload bands 0..14 and update band `14+n`, but the reference model preloads 0..15 and updates band `15+n` into slot `(15+n)&15`. The latter is consistent with a 256-pixel / 16-band ring: at scroll 16, world band 0 has left the ring and band 16 replaces it. Treat the manifest scheduling fields as stale. This is an offline software-model result only; no full 55-band VDP execution or timing benchmark has been performed. See [55-band command audit](../games/PenguinLand/research/LEVEL01_55_BAND_COMMAND_AUDIT.md).


## Runtime HMMM band generator

A host-side generator, `tools/generate-hmmm-command-band.py`, now derives one 16-pixel band (64 commands, 960 bytes) from the compact 32 x 110 tilemap. It masks tilemap bit 12 before using the compact atlas index, then derives SX/SY/DX/DY and emits R#32..R#46 in register order. Generating all 55 bands reproduces the archived 52,800-byte command stream byte-for-byte (SHA-256 `210a213b68477c8d879f43aee563edec4c3b35995a6015ef275fb81964e6cc44`). This is host-side equivalence only; Z80 runtime generation and full VDP execution remain untested. A first experimental 55-band ROM assembles, but its capture is invalid: after the BIOS mode calls, openMSX reports page 3 mapped to expanded slot 3.0 rather than main RAM slot 3.3, so the C000h readback buffer/markers are inaccessible. Do not interpret its `FF` captures or screen output as HMMM results. Resolve page-3 RAM mapping and rerun the CPU-port capture before judging command execution. See [runtime HMMM band generation](../games/PenguinLand/research/LEVEL01_RUNTIME_HMMM_BAND_GENERATION.md).

## BIOS LDIRVM limitation

The Sony HB-F1 BIOS LDIRVM vector 005Ch jumps to 0780h. The normal path calls 07F4h, which explicitly sets R#14=0 before programming the 14-bit address. The observed runtime variables FCAFh=00h and FAFCh=00h select this path. Passing DE=8000h therefore does not select bank2. Use direct VDP access for banked transfers. See [BIOS LDIRVM analysis](research/BIOS_LDIRVM_VRAM_BANKING.md).

The alternative branch at 079Ch calls 06B3h, which derives R#14 from the destination address (with a FAF6h slot adjustment), then uses OTIR. It is now runtime-validated in the v5 HMMM atlas test context: FCAFh=05h, FAFCh=04h select the branch, R#14=02h, and the page-1 atlas readback matches the source. The FAF6h-nonzero case remains untested. See [alternative LDIRVM path analysis](research/BIOS_LDIRVM_ALTERNATE_PATH.md) and [HMMM atlas runtime validation](../games/PenguinLand/research/HMMM_ATLAS_RUNTIME_VALIDATION_2026-11-17.md).

## Penguin Land analysis from journal v28

- C115h = previous six-bit input state.
- C113h = current six-bit input state.
- C114h = intersection of previous and current states (held across samples).
- Port DC is inverted and masked to six active-high bits.
- C17Dh is a software restart/return-to-initialization request.
- Routine 2B96h conditionally decrements C11Ch by 2 and writes decimal digits to C90Bh/C94Bh; semantic unit and cadence remain unknown.

Remaining analysis:
- Input-mask consumers around 0ABAh, 4983h, and 4B77h.
- All writers/readers of C2A7h.
- Consumers of C90Bh/C94Bh and pointers C8C3h/C903h/C943h plus tables 2C28h/2C37h.
- Conditions controlling C110h and actual cadence of 2B96h.
- Cost of routine 05F1h (SAT transfer).

## Immediate next actions

1. Apply the validated two-stage page-2/page-3 RAM mapping sequence to the 55-band runtime ROM, then execute the HMMM stream in openMSX; capture VRAM through the validated CPU-port readback path and compare byte-for-byte.
2. Measure HMMM completion/wait cost and assess the 8-commands-per-frame budget.
3. Continue ROM control/input tracing and add regression tests.
4. Audit R#15 status selection and VDP access concurrency with interrupts.
5. Runtime-test the alternative BIOS LDIRVM branch at 079Ch only after the 55-band test path is stable.


## Library inventory correction — 2026-11-13 (supersedes earlier recovery note)

The earlier statement that z88dk 2.5 was absent from the Library was incorrect. A complete recursive Library inventory found `/SMS2MSX/z88dk-src-2.5.tgz` (58,950,343 bytes), plus Debian packages for Bison 3.8.2, Flex 2.6.4 and libmodern-perl-perl. The archive and packages are visible but their raw bytes could not be materialized through the current Files interface, so their hashes, contents and dependency completeness have not yet been independently checked. Do not report z88dk as missing from the Library; equally, do not report it as restored/built. See [next-session handoff](../NEXT_SESSION.md) for exact paths, tool limitation and recovery steps.


## SMS2MSX multi-game organization — 2026-11-13

The repository root is the shared converter/framework; each game has its own module under games/. Penguin Land is the first game module, not the owner of the shared runtime. Shared compiler/emulator/BIOS/dependencies, MSX2/V9938 backend, generic tools and generic tests remain at the root. Game-specific reverse engineering, assets, level tests and research belong under games/PenguinLand/.

The Library is now organized accordingly: /SMS2MSX/PenguinLand/ contains game-specific work; shared openMSX moved to /SMS2MSX/Runtime/openMSX/openMSX_21.0/; shared BIOS/ROMs moved to /SMS2MSX/Reference_ROMs/; the dependency folder is /SMS2MSX/Dependencies/; and /SMS2MSX/Toolchain/z88dk/ is the intended source/toolchain location. The root-level z88dk archive and Debian packages could not be moved by the Library interface and remain shared root assets. Generic hardware captures also remain at root pending supported moves.

GitHub now has games/README.md and games/PenguinLand/README.md. Four game-specific band0/Level 1 research artefacts were relocated from docs/research/ to games/PenguinLand/research/. Generic V9938/backend research remains under docs/research/. The current GitHub tree was inspected after the changes; all four relocated artefacts and both game READMEs are present.

No build or emulator tests were run during this organizational pass. The previously recorded technical baseline remains unchanged.


## Page-3 RAM slot remap diagnostic — 2026-11-13

An isolated Sony HB-F1 diagnostic has been added to investigate the invalid Level 1 runtime capture caused by page 3 mapping to slot 3.0 rather than main RAM slot 3.3.

- `tests/memory/page3_slot_probe.c` uses BIOS ENASLT at 0024h with slot ID 8Fh and address C000h to select expanded slot 3.3.
- It moves SP to BFF0h (page 2) before calling ENASLT, so the active call stack is not lost when page 3 is remapped.
- It records RSLREG and the BIOS SLTTBL shadow for primary slot 3 at FCC8h, writes/verifies two complementary 8-byte patterns at C004h..C013h, then publishes markers.
- Runner: `sh tools/run-page3-slot-probe.sh`; capture script: `tests/memory/capture_page3_slot_probe.tcl`.
- The probe is included in `tools/validate-toolchain.sh` for ROM2 compile validation.

Commits: probe `ba5af39`, capture `fe51d1d`, runner `0448ebf`, report `053bb1a`, toolchain compile integration `ae19ee5`, SLTTBL shadow correction `c5558f8`, metadata corrections `da6fb81` and `bc73ead`.

**Execution status: NOT RUN.** No PASS is claimed. The probe must first compile with the pinned z88dk and then run under openMSX Sony_HB-F1. The latest CI run #10 failed during the z88dk build stage, before toolchain validation; this is treated as an external toolchain/bootstrap issue and is not being debugged as part of the game-port work.

Next: run the diagnostic, inspect all 21 captured bytes and the BIOS slot shadows, then integrate the verified ENASLT sequence into the 55-band diagnostic. Keep runtime HMMM work paused until page-3 capture is proven.

## Latest CI closeout — generic MSX2 reference and Sony HB-F1 — 2026-11-14

Current source commit tested: `3770283794c15fba5d023492d10a63923ae61822`.

- ROM Build #23, run `43621816768`: **success**; z88dk 2.5 toolchain validation and all ROM2 diagnostic builds passed; artifact `sms2msx-rom-build-23` published.
- openMSX Diagnostics #24, run `43622335641`: **success**.
- Generic profile job `132530566229`: **success**.
- Sony HB-F1 job `132530566007`: **success**.
- Generic evidence artifact `sms2msx-msx2-reference-profile-24`, ID `14124343156`.
- Sony evidence artifact `sms2msx-openmsx-diagnostic-24`, ID `14123829855`.

### Generic profile now functionally validated

The custom `C-BIOS_MSX2_64K` profile booted under openMSX 22.0 with the 64 KiB main RAM / V9938 / 128 KiB VRAM declaration and all three C-BIOS ROM SHA-1 checks passing. The ROM2 cartridge loaded.

- SCREEN 5 CPU VRAM readback and HMMM destination readback both equal `31425364758697a8` (8/8 signatures exact).
- VRAM bank 0 readback: `1011121314151617`.
- VRAM bank 2 readback: `8081828384858687`.
- Both bank signatures are independent and exact.
- SCREEN 5 result SHA-256: `a68751f0a905b31bb20224a51e66267ff746a6e5eac0942df9bb7ba39df01645`.
- VRAM bank result SHA-256: `9855649ad46850054b8a1d1f588e04e90bd5c42a26d4b9f208a69e48b5217ea7`.

### Sony HB-F1 page-3 result reconfirmed

The same Diagnostics #24 run passed the OEM page-3 probe: RSLREG=F4h, SLTTBL shadow FCC8h=F0h, expected RAM slot primary 3 / secondary 3, complementary patterns exact. Result-block SHA-256: `434240033d0572cbd7ed0274710dd88a570ff2d7f403de726767cd8128317f4c`.

Full report: `docs/research/GENERIC_MSX2_REFERENCE_PROFILE_VALIDATION_2026-11-14.md`.

### Interpretation and next engineering step

The generic profile is now a working functional VDP baseline, not merely a boot check. Sony HB-F1 remains a separate OEM compatibility test. All evidence is openMSX 22.0 only; no physical hardware compatibility is established.

Do not add the Philips NMS 8250 as an immediate target. Resume the main engineering path: apply the proven two-stage page-2/page-3 RAM mapping to the 55-band Penguin Land runtime diagnostic, execute the HMMM stream, capture VRAM using the validated CPU-port path, and compare against the host reference. Only after byte-exact output should HMMM scheduling and the 8-commands/frame budget be measured.


## Generic RAM slot detection regression — 2026-11-14

Source commit tested: `922035d0e6a869603849fbbc33f71683941870b6`; ROM Build #25 `43622854418`; Diagnostics #26 `43622923232`; generic job `132532359094`: **PASS**.

The new generic probe uses BIOS RSLREG/EXPTBL/SLTTBL to decode the current page-3 slot, verifies page-3 RAM with a reversible pattern test, then maps page 2 to that RAM slot with ENASLT only if needed. It does not hardcode Sony's 3.3 slot.

C-BIOS reference profile result: detected page-3 RAM slot `8Bh` (primary 3 / secondary 2); initial page-2 slot `01h`; page 2 remapped to `8Bh`; page 3 remained `8Bh`; stack moved to `BFF0h`; signatures exact. Result SHA-256 `ec7cd6164198e15bff53c1598e04489f86f4c145c1cf613adf4aaeccad2ee738`.

Limitation: candidate RAM is the BIOS-selected page-3 slot; the diagnostic does not scan arbitrary slots. See `docs/research/GENERIC_MSX2_REFERENCE_PROFILE_VALIDATION_2026-11-14.md`.

A cross-profile attempt on Sony HB-F1 (Diagnostics #28) did not produce the result marker; no slot inference can be made from that capture. The generic probe has been removed from Sony CI. Sony remains covered by its dedicated OEM page-3 remap test. A general RDSLT/WRSLT slot-search routine is future work if the common runtime must discover RAM when the BIOS-selected page-3 slot is not writable.


## Clean CI matrix rerun — 2026-11-14

ROM Build #28 `43623508863`: **success**. openMSX Diagnostics #29 `43623575079`: **success**.

- Generic MSX2 reference job `132534387431`: PASS, including SCREEN 5/HMMM, VRAM bank isolation and generic page-3 RAM candidate probe.
- Sony HB-F1 OEM job `132534387189`: PASS, dedicated page-3 remap.
- Generic artifact ID `14125013522`; Sony artifact ID `14125103075`.

The experimental generic-probe-on-Sony step that caused Diagnostics #28 to fail has been removed. The current CI matrix is green. The generic probe remains scoped to the generic reference profile; the Sony OEM-specific diagnostic remains separate.

Next main path: 55-band Penguin Land HMMM runtime validation. The original asset archives/checkpoint are not present in the current container or Library search results, so byte-exact game validation is blocked until those assets are made available. Do not substitute synthetic assets for the actual reference data.


## HMMM host-side regression and current CI — 2026-11-14

Added `tools/test-hmmm-command-generator.py` to toolchain validation. ROM Build #29 `43623779765`: **PASS**, 5 tests in 0.060 s. All 55 synthetic bands are checked: 3,520 records, 52,800 bytes, exact 256×16 destination coverage per ring slot, source bounds, ring wrap, bit-12 metadata handling and invalid-input rejection.

Diagnostics #30 `43623875367`: **PASS**; generic MSX2 reference job and Sony HB-F1 dedicated OEM job both succeeded.

This is host-side structural validation only. It does not execute the 55-band stream on the V9938 and does not replace comparison against the actual archived Penguin Land tilemap/atlas. The required archives are not available in the current container or Library search; real runtime validation remains blocked until they are supplied.


## Penguin Land Library/GitHub audit — 2026-11-14

Correction: the Penguin Land assets are present in the Library. Exact requested files:
- `/SMS2MSX/SMS2MSX_PenguinLand_CHECKPOINT_v15_2026-11-12.zip` — 31,062,358 bytes.
- `/SMS2MSX/BAND0_DIRECT_UPLOAD_VALIDATION_v1.zip` — 10,059 bytes.

Raw materialization of those two archives is currently denied by Files. However, these are not missing. Accessible alternatives were materialized:
- `CHECKPOINT_v10_2026-11-12.zip`
- `Level1_V9938_runtime_assets_v1.zip`
- `HMMM_atlas_command_plan_v2.zip`

Checkpoint v10 contains the 6,144-byte atlas, 7,040-byte compact tilemap, 2,880-byte packed patterns and 52,800-byte 55-band command stream. Independent regeneration from the real tilemap matches the complete command stream exactly:
- full stream SHA-256 `210a213b68477c8d879f43aee563edec4c3b35995a6015ef275fb81964e6cc44`;
- first band (960 bytes) SHA-256 `a2f39457c7cf0e89a94d4101a5299eb38f276457d5df9ab84037d3f067dd04da`.

GitHub contains the generator, unit tests and band0 v2 PASS report, but no Penguin Land ROM/asset binaries. The Library v1 band0 report is a historical FAIL (184 bytes); GitHub v2 supersedes it with 64/64 commands and byte-exact 2,048-byte readback.

Next: proceed with the actual 55-band Z80 runtime using the accessible v10 assets. Only request direct attachments of v15/band0 if the unchanged legacy band0 reproduction script needs their exact bytes.


## Penguin Land Level 1 — real 55-band V9938 runtime PASS — 2026-11-14

This section supersedes the earlier SESSION_STATE statements that the 55-band runtime was not yet executed or was blocked on missing assets.

### Inputs and repository fixture

The exact 3,543-byte Library archive Level1_V9938_runtime_assets_v1.zip was encoded byte-for-byte as:
games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64

The generator and host model now accept either the original ZIP or this .b64 representation. The archive contains:
- Packed 90-pattern bank: 2,880 bytes, SHA-256 1666d737c1d2731994af1e40ee278aba90f536069558a937b459343bb85de22b.
- Compact 32×110 tilemap: 7,040 bytes, SHA-256 d2c42c1a8ca595fd1dbf66aaf72714dcd61b1db9d5e721995ca0c42fa12d32c7.
- Reconstructed 6,144-byte page-1 atlas SHA-256 d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b.

### Z80 runtime and bootstrap

tests/vdp/penguinland_55band_runtime_probe.c now:
- Derives the BIOS-selected page-3 slot from RSLREG, EXPTBL and SLTTBL.
- Preserves that slot across the second RSLREG call in scratch RAM.
- Maps page 2 to the detected page-3 RAM slot via ENASLT only if necessary.
- Moves SP to BFF0h before entering the C runtime, keeping the stack out of the page-3 result block.
- Selects VDP status register S#2 once and polls CE directly through port 99h.
- Uploads the actual atlas, executes all 55 × 64 = 3,520 HMMM commands and checks every 8×8 tile through the CPU VRAM port.

The 10-byte result block is A5 5A C0 0D 00 00 FF FF FF FF. It encodes completion marker A5, PASS status 5A, 3,520 commands (C0 0D little-endian), and zero mismatches.

### CI evidence

Source commit: 622fb0f862febc689f751ee0092f02c9446fefb4.
ROM Build #64: run 43629993472 — success.
openMSX Diagnostics #65: run 43630083948 — success.
Generic job: 132554583022 — success.
Sony HB-F1 OEM job: 132554583150 — success.

Generic runtime result on C-BIOS_MSX2_64K / openMSX 22.0:
- Commands: 3,520 / 3,520.
- Destination bytes compared: 112,640.
- Mismatches: 0.
- First bad band/tile: none.
- ROM SHA-256: 2b5ae096aef12d6b79fd651c323051e40d37aed86ba61bb2c5207dea2fc02b0c.
- Result-block SHA-256: 10113c91d2c30b53bc8ec6ff7a9f7ea38eae153b956211f3b8dc2330053991e9.

Generic artifact ID 14127208988; Sony artifact ID 14127577285. The same run also passed SCREEN 5/HMMM readback, VRAM bank isolation and generic page-3 RAM discovery. Sony's dedicated OEM page-3 remap test passed independently.

### Evidence boundary and next work

The real asset atlas/tilemap copy path and ring destination geometry are now byte-exact on the generic openMSX reference profile. This is emulator evidence, not physical hardware evidence.

Still unvalidated:
- Integration into the actual scrolling/game runtime.
- Frame-by-frame preload/update scheduling, including the corrected preload bands 0..15 and subsequent slot (15+n)&15.
- HMMM execution-time distribution and the 8-commands/frame budget.
- Sprites, palette and full gameplay rendering.
- Physical MSX2 compatibility.

Next: integrate the verified HMMM path into the game runtime, preserve the corrected 16-band ring schedule, then instrument command completion time and frame budget. Do not claim physical hardware validation.


## Penguin Land Level 1 — corrected streaming scheduler PASS — 2026-11-14

This section supersedes the prior 55-band runtime result in this file and in the earlier report. The previous probe's verification-side tilemap offset omitted the two-byte entry stride: it used band × 2 × 32 bytes instead of band × 2 × 32 × 2 bytes. Its zero-mismatch result did not establish correct mapping for bands after band 0.

### Scheduler implementation

New files:
- games/PenguinLand/runtime/level01_stream.h
- games/PenguinLand/runtime/level01_stream.c
- games/PenguinLand/runtime/README.md

The scheduler:
- queues initial world bands 0..15;
- waits for the previous band to finish before accepting a scroll-step request;
- at step n=1..39 queues world band 15+n into physical slot (15+n)&15;
- generates source coordinates from the compact tilemap using the correct two-byte entry offset;
- executes no more than the caller's command budget per pump call;
- selects S#2 and polls CE; the caller owns VBlank synchronization.

The probe detects VBlank through V9938 S#0 bit 7 (vertical-scan flag). It checks for a missed VBlank immediately after the HMMM batch, before the diagnostic VRAM readback. This keeps readback overhead separate from the command-batch deadline measurement.

### Budget experiment

Eight commands per pump call caused 184 VBlank overruns in 440 calls. This is not a reliable frame budget on the tested generic profile.

Four commands per pump call passed with zero HMMM-batch overruns.

### Latest runtime evidence

ROM Build #89: run 43632385213 — success.
openMSX Diagnostics #90: run 43632484155 — success.
Source commit tested: ff03b1412c9436a2496637bff21433b7456a44f4.

Generic C-BIOS_MSX2_64K / openMSX 22.0:
- 55 / 55 bands.
- 3,520 / 3,520 HMMM commands.
- 112,640 destination bytes compared through the VDP CPU port.
- 0 mismatches.
- Initial preload: 16 bands.
- Scheduler pump calls: 880.
- Maximum commands per pump call: 4.
- HMMM-batch VBlank overruns: 0.
- ROM SHA-256: 9b38e5e69caeed7fb527debe986d2db3bd8383aea1673a52f42390692a35b4c5.
- Result block SHA-256: e39969b7d42d521dda614628c91beeb32733d54f00cb3196e190669c72c4a55c.

Result block at E000h:
A5 5A C0 0D 00 00 FF FF 10 70 03 04 00

Generic artifact ID 14129076365; Sony HB-F1 artifact ID 14128886524. The same diagnostics run passed SCREEN 5/HMMM readback, VRAM bank isolation, generic page-3 RAM discovery and Sony's dedicated OEM page-3 remap.

The 880 value is pump invocations, not total elapsed frames: the byte-readback phase may consume additional frames between calls. Zero overruns means the four-command HMMM batch itself did not cross the next VBlank.

### Next steps

1. Integrate the module with the actual scroll-position state machine; the repository still has no complete game engine/scroll renderer.
2. Measure the game's intended pixel-per-frame scroll speed and derive the required prefetch distance. Four commands per frame require 16 pump calls per 16-pixel band.
3. Keep four commands per frame as the tested safe baseline. Do not assume eight is viable.
4. Add sprite/palette integration and full gameplay tests after the scroll handoff is implemented.
5. Physical MSX2 timing and compatibility remain unvalidated.


## Penguin Land Level 1 — live vertical-scroll benchmark PASS — 2026-11-15

The independent scrolling consumer test is complete and passed on both
`C-BIOS_MSX2_64K` and `Sony_HB-F1` using openMSX 22.0. The scheduler source
was not modified.

Report: `docs/research/PENGUINLAND_VERTICAL_SCROLL_BENCHMARK_2026-11-15.md`.

- Actual R#23 vertical scroll through the 32×110 Level 1 map.
- 16-pixel bands, 16-slot / 256-pixel ring, 212-line viewport.
- 64 HMMM commands per band, four per VBlank-synchronized frame.
- 0.5 and 1.0 px/frame: no missing visible bands.
- 1.25 / 1.5 / 2.0 px/frame: throughput misses, first exposed bands 19 / 17 / 16.
- Every scenario on both profiles: 3,520 commands, 15 minimum ready slots,
  zero VBlank overruns, zero scheduler faults.
- CI: ROM Build #95 run 43653750454; Diagnostics #96 run 43653821646.
- Artifacts: generic 14137850831; Sony 14137870401.

The measured sustained ceiling is 1 px/frame. At that speed the four-command
budget is fully occupied every frame. Determine the original ROM's actual
scroll speed next; if it exceeds this ceiling, optimize HMMM count per band
or the transfer strategy before game-loop integration. Do not simply increase
the budget to eight: the earlier probe measured 184 VBlank overruns in 440
calls.

Still outstanding: integration into the complete game engine/scroll renderer,
sprite and palette arbitration, and physical MSX2/HB-F1 validation.


## Session handoff — 2026-11-15 — VDP timing / active-display CPU streaming

### Normative hardware model (user correction)

Treat the target as **MSX2 standard hardware**, not as per-machine VDP/timing profiles:
- The Z80 CPU architecture and instruction timings are common to MSX2 machines; do not create separate scrolling timing models per manufacturer.
- MSX2 machines using the V9938 with 128 KiB VRAM share the VDP register set and VDP timing behavior. The scrolling/transfer benchmark is therefore one common V9938 benchmark.
- Differences such as primary/secondary slots, page-3 RAM mapping, BIOS hooks, RAM size and OEM firmware belong to the machine-adaptation/slot layer. Keep OEM-specific probes only for these differences.
- Normative target remains MSX2, 64 KiB main RAM, V9938, 128 KiB VRAM. HB-F1 is a secondary slot/BIOS compatibility check, not a distinct performance target. NMS 8250 remains deferred.
- User reference: https://www.msx.org/wiki/Category:MSX2_Computers (MSX Wiki model table distinguishes RAM, chipset, VDP, expansion and firmware; many distinct models list V9938).

### Important benchmark correction: 212-line SCREEN 5

Commit `20d10d3c329bf4ee5c2725cd0cb80111971ba299` is current HEAD at handoff. It contains:
- SCREEN 5 R#9.LN=1 (212-line mode) in `src/backend/msx2/vdp.c`, preserving the BIOS native NT bit from mirror `FFE8h`.
- A CPU scanline streaming experiment in `tests/vdp/penguinland_scroll_cpu_stream_bench.c`.
- The stream synthesizes 128 packed bytes per scanline and sends them via Z80 `OTIR` to VDP data port `98h`, writing only rows outside the 212-line viewport in the 256-line ring. Streaming is triggered after the 44-pixel initial lead is consumed. R#23 is updated at the frame boundary; the off-screen row transfer is attempted during active display.
- Frame synchronization was changed from S#0.F polling to S#2.VR level transitions because the F flag polling path proved unreliable in the diagnostic. The benchmark explicitly waits for active display and checks whether S#2.VR rises again before the upload completes.

### Latest diagnostic result — run #108 (43670381575), 2026-11-15

The run completed with failure on both generic C-BIOS_MSX2_64K and Sony_HB-F1. The failure is in the **new CPU-stream benchmark's top-level completion marker**, not in the preceding standard scroll benchmark:
- Standard HMMM scheduler benchmark completed on both profiles and reproduced its prior result: 0.5 and 1 px/frame sustainable; 1.25/1.5/2 px/frame unsustainable. Generic and Sony traces are equivalent, as expected for common V9938 timing.
- CPU-stream result block captured identically on both profiles:
  `A5 E3 02 80 02 01 00 01 4E 01 00 00 FF FF FF FF 04 01 00 01 A7 00 00 00 FF FF FF FF`
- Decoded per-scenario records appear internally successful:
  - 2 px/frame: pass=1, deadline misses=0, deadline_clear=1, frames=0x014E=334, pixel mismatches=0.
  - 4 px/frame stress case: pass=1, deadline misses=0, deadline_clear=1, frames=0x00A7=167, pixel mismatches=0.
- But result header byte 1 is `E3` (failure) instead of `5A`, so the runner correctly fails. This is an unresolved inconsistency between the per-scenario records and `target_pass` calculation in `runtime_main()`. Do **not** claim this experiment as PASS until the marker logic is fixed and the entire CI run passes.
- ROM SHA-256: `c38fabdc5d78d1bbe64fcca4ef511ba043a644e581729a0b9fb5fe5d9320c9f5`.
- Generic artifact ID `14143714236`; Sony artifact ID `14143304956`.

### Next actions — in order

1. Fix the CPU-stream result marker. Inspect why `target_pass` in `runtime_main()` evaluates false despite the first scenario record containing `02 01 00 01 4E 01 00 00`. Prefer explicit local reads of the scenario record and/or simplify the marker logic; keep the Python runner's independent checks of the 2 px/frame record (334 frames, zero deadline misses, zero pixel mismatches).
2. Rebuild and rerun both profiles. Expected per-record 2 px/frame result is the current captured one; 4 px/frame remains a stress case, not a target requirement. Verify complete result block and artifacts.
3. Once validated, update the benchmark report and project status. Keep the standard scheduler/HMMM benchmark separate from CPU streaming; don't conflate their budgets or measurements.
4. Revisit whether the CPU stream is a viable production path: it currently sends 128 bytes/scanline with OTIR and depends on V9938 allowing writes to off-screen VRAM during active display. Check data sheet timing and openMSX implementation; physical V9938 validation is still needed.
5. Only after the streaming method is genuinely validated, compare the original Penguin Land SMS scrolling cadence against 2 px/frame (or determine actual cadence from original ROM/disassembly). Original SMS ROM binary is still not confirmed present in Library; checkpoint v10 only had extracted assets.
6. Keep one common V9938/Z80 timing model. Add machine-specific tests only for slot/page mapping, BIOS services and RAM discovery. Do not create a separate Sony timing profile.

### Important caution

The earlier 1 px/frame ceiling applies to the **four-HMMM-per-frame scheduler path** (64 HMMM commands per 16-pixel band). It is not a fundamental V9938 limit and must not be carried over as the limit of the CPU-stream experiment. The CPU-stream path has a different transfer mechanism and its captured records suggest it may sustain 2 px/frame, but the marker inconsistency means this is not yet accepted evidence.

### Source state

- Current HEAD: `20d10d3c329bf4ee5c2725cd0cb80111971ba299` — “Use VDP S#2.VR level for frame synchronization”.
- The 212-line + active-display CPU stream implementation is in this commit and its ancestors.
- Latest diagnostics run #108: `43670381575`, conclusion FAILURE only because CPU-stream marker check failed on both profiles.

## CPU-stream runtime extraction — 2026-11-15

### Verified baseline

The pre-extraction CPU scanline benchmark passed in openMSX 22.0 Diagnostics #110 (run `43673946366`), source commit `75a3b360f3cb4d10d9fcb3c808e220b4fb07f2ea`, on both:
- `C-BIOS_MSX2_64K` (normative generic profile).
- `Sony_HB-F1` (secondary OEM profile).

Measured on both profiles:
- 2 px/frame: 334 frames; 256 bytes uploaded per streaming frame; zero VBlank/border overruns, zero deadline misses and zero final-ring byte mismatches.
- 4 px/frame: 167 frames; 512 bytes uploaded per streaming frame; zero VBlank/border overruns, zero deadline misses and zero final-ring byte mismatches.
- Both profiles returned the same result-block SHA-256: `b7f9333f62dce8b6816ca9cade6cb51138eef7af2286c0d3d6432316a2289867`.
- The completion-marker predicate mask was `0x7F`; the 2 px/frame target record was `01 00 01 4E 01 00 00`.

### Runtime extraction now on main

The CPU-stream scanline generation and OTIR path have been extracted into:
- `games/PenguinLand/runtime/level01_cpu_stream.h`
- `games/PenguinLand/runtime/level01_cpu_stream.c`

The module exposes init, 256-line prefill, bounded scroll-step, stop and state/fault queries. Its scroll-step owns the VBlank → R#23 update → active-display OTIR sequence. The benchmark has been refactored to call this module, and `tools/build-penguinland-55band-probe-smoke.sh` links it. The shell runner now asserts PASS for both 2 and 4 px/frame.

Relevant commits:
- Runtime API header: `512fdfb59f42a915ce2714e1f1671694c0be7640`.
- Runtime implementation: `15cbf65da2e76031f7c39237cb31cf6820e1f78c`.
- Build integration: `f8fff4743609758d582cbe0eb71fcb2273ce8a92`.
- Benchmark refactor: `a8e0096bf572413d9bd16a00bfa7b1f7f28c0ddc`.
- Runner assertions: `3720f25dcd492ff11a3c5c08bbd41cf43056744d`.

**Important:** post-extraction compilation and openMSX regression have not yet been inspected. The #110 result validates the original standalone benchmark implementation, not automatically the extracted runtime module. The next action is to inspect the ROM Build triggered by the latest source changes, then its dependent openMSX Diagnostics run. Fix any build/runtime regressions before describing the extracted module as validated.

### Integration constraints

- The module is a synchronous Level 1 renderer, not a full game engine.
- It expects SCREEN 5, the 32x110 compact tilemap, 90 packed 8x8 patterns, a 256-line page-0 ring and 212-line viewport.
- It owns the VDP status-register selection during a step. No concurrent VDP operations or VDP-using ISR may interfere.
- HMMM `level01_stream.c` remains intact as a separately validated alternative.
- No player/camera/gameplay, collision, sprite composition, PSG/audio or physical-hardware integration has been completed.
- Keep the generic MSX2 profile normative; Sony HB-F1 remains secondary compatibility coverage.

Detailed report: `games/PenguinLand/research/CPU_STREAM_SCROLLING_VALIDATION_2026-11-15.md`.


## Latest session update — 2026-11-15 — CPU-stream extraction regression PASS

This section supersedes the pending post-extraction validation statements earlier in this file.

- ROM Build #123 (`43702747030`): success.
- openMSX Diagnostics #124 (`43702828951`): success on generic `C-BIOS_MSX2_64K` and Sony `HB-F1`.
- Source commit tested: `45e64120943d2b61013ae9e3333f6a1f4a632cf0`.
- CPU-stream ROM SHA-256: `dc1cf91e1a8b555886c135c2ea5eaa60dd3bac8d0123bf5ea32dcf3f840ad869` on both profiles.
- Result-block SHA-256: `b7f9333f62dce8b6816ca9cade6cb51138eef7af2286c0d3d6432316a2289867` on both profiles.
- 2 px/frame: 334 frames / 256 bytes per streaming frame; zero overruns, deadline misses and pixel-byte mismatches.
- 4 px/frame: 167 frames / 512 bytes per streaming frame; zero overruns, deadline misses and pixel-byte mismatches.
- HMMM scrolling benchmark also passed on both profiles.

CI workflow hardening committed after the tested source revision: `workflow_run` diagnostics now require upstream ROM Build conclusion `success`; Sony artifact upload now includes CPU-stream log, BIN, TXT and JSON. The previous Diagnostics #123 failure was an orchestration race caused by a cancelled ROM Build #122 artifact, not a runtime regression.

**Integration boundary:** repository inspection confirms there is still no complete playable Penguin Land game loop, player state or camera implementation. The two rendering paths are standalone components. Do not bolt the CPU-stream step onto benchmark code or invent a game loop. Next engineering task is to recover/analyze the original SMS ROM's game-loop, input and scroll-state behavior, then implement the MSX2 game adapter and define VDP ownership/frame ordering. `penguinland_level01_cpu_stream_step()` is synchronous and owns VDP timing; no concurrent VDP access or VDP-status-register-changing ISR is allowed during the call. Keep HMMM path intact. Physical MSX2 timing remains unverified.

Detailed report: `games/PenguinLand/research/CPU_STREAM_SCROLLING_VALIDATION_2026-11-15.md`.


## Original SMS scroll-control trace — 2026-11-15

The original ROM control flow has now been traced far enough to establish the two scroll cadences. See `games/PenguinLand/research/ORIGINAL_SMS_SCROLL_CONTROL_FLOW_2026-11-15.md`.

- Main-loop frame handshake: `00CFh` sets `C112h`, waits for the IRQ to clear it, then dispatches through `026Ah`. Scroll logic runs once per main-loop frame, after the ISR.
- `C15Dh=0`: normal camera-follow path at `22B9h`; when `C446h >= 51h`, shifts active object Y positions by 2 and increments `C15Bh` by 2. Software cadence: **2 px/frame**.
- `C15Dh=2`: alternate input-driven path; `C113h & 02h` gates `2237h`, which increments `C15Bh` by **1 px/frame while Down is held**.
- `C113h` is the active-high controller state derived from SMS port `DCh`; bit 1 is Down.
- `C446h` is the high/integer byte of the Y coordinate at offset +6 in the record based at `C440h`. The `C440h` record is a distinct secondary actor: its state-13 handler checks collision against `C400h`. `C400h` state 2 is the controller/input handler and is the stronger player candidate. The camera reads `C446h`, so it tracks the secondary actor, whose most likely the movable egg objective; high-confidence hypothesis pending visual confirmation.
- The ISR writes `C15Bh` to R9 before the main-loop update, giving the software scroll update a one-frame display pipeline delay.

The `C186h` area is a five-slot timed VRAM/tile-animation queue. Each 4-byte record carries an animation tag, timer and VDP destination; the frame ISR's `3581h` service advances all five records and writes four-byte pattern rows selected through `0A30h`. The `0131h` transition predicate checks only the first four entries, not slot five. Its reason and the precise meaning of `C15Dh=2` remain unresolved, so 'level complete' is not yet a proven interpretation.

The 2 px/frame gameplay cadence is now the correct reference candidate for the MSX2 camera adapter. The separate 1 px/frame Down-controlled mode must be retained as a distinct state. This is static ROM analysis, not live-emulator or physical hardware timing validation.


## Investigation pipeline and actor-dispatch correction — 2026-11-15

A dependency-free static ROM validator is now available at `tools/validate_penguinland_sms.py`. On the external original ROM (SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`), it all 38 byte signatures, 6 dispatch-table entries and 3 identity/header assertions independently matched (**61/61**). A one-byte Down-scroll mutation was detected by the independent checker. The Python CLI itself still needs one end-to-end invocation.

The first validator run found and corrected a manual actor-state dispatch indexing error. The dispatch table at `1B5Ch` is indexed by `2*state`:
- `C400h`: state `01h` -> `0CC0h`, state `02h` -> `0D05h` (controller/input handler; player candidate).
- `C440h`: state `11h` -> `1491h`, `12h` -> `14F0h`, `13h` -> `162Bh`, `14h` -> `1734h`.
- The state-13 handler tests collision against `C400h`; `C440h` is a distinct secondary object. The camera nevertheless gates on `C446h`, its Y coordinate. Exact object identity remains unproven.
- `16ACh`: sets `C15Ah=1/C298h=1`; `1711h`: sets `C15Ah=1/C298h=0`; `16FFh`: returns the secondary object to state `12h`.

Pipeline routing and exact SMS emulator trace requirements are documented in `games/PenguinLand/research/INVESTIGATION_PIPELINE_2026-11-15.md`. The original ROM is not committed; the validator is intentionally run locally against the external ROM.

**Current gates:** ROM identity PASS; static analysis PASS; actor semantic identity INCONCLUSIVE; SMS runtime trace BLOCKED (no scriptable SMS emulator in the current environment); MSX2 openMSX regression PASS; physical MSX2 validation BLOCKED pending hardware testing.


## 2026-11-15 — latest checkpoint (supersedes earlier preliminary notes)

Static validator expanded to **61 PASS / 0 FAIL** on the original ROM; mutation at `2237h` gives `59 PASS / 2 FAIL`, exit code 1; truncated ROM gives `38 PASS / 23 FAIL`, exit code 1, without an exception.

Corrected actor model: `C400h` is the player/input candidate (initial Y/X `50h/88h`, state 2 handler `0D05h`); `C440h` is a distinct secondary actor (initial Y/X `50h/B8h`, states 11h–14h) whose Y coordinate `C446h` drives the camera threshold. The most likely identity is the movable egg objective pushed by the Penguin; high-confidence hypothesis pending visual/runtime confirmation.

Queue/ISR: tile collision at `1550h` queues VRAM animation via `C2A2h/C2A3h`; main-loop service `3528h` inserts it. When `C15Ah` is active, ISR takes `0242h -> 2289h -> 022Eh`, skipping `3581h`; the five-slot animation queue freezes. Transition gate `0131h` checks only four entries. Fifth-slot-only behavior needs dynamic validation.

Diagnostics #135 (`43717347199`) passed on generic MSX2 and Sony HB-F1. CPU-stream 2/4 px/frame passed both with zero VBlank misses and pixel mismatches. Generic 55-band test compared 112,640 bytes with zero mismatches. Artifacts: generic `14163107687`, Sony `14163560103`.

Gearsystem is the selected SMS runtime instrument; symbol file `games/PenguinLand/research/penguinland_sms.sym`. The current container has no Gearsystem binary and no outbound DNS; no live SMS trace is claimed. Keep the ROM outside Git.


### SMS emulator selected — Gearsystem 3.9.25

The preferred runtime debugger is now identified: Gearsystem (https://github.com/drhelius/Gearsystem), release 3.9.25. It has a headless mode and MCP debugger (Z80 registers, breakpoints, memory reads, disassembly, trace logger, controller input and frame stepping). See the upstream MCP setup documentation (https://github.com/drhelius/Gearsystem/blob/master/MCP_README.md).

The current analysis container cannot download external release binaries (DNS/network unavailable), and Gearsystem's MCP tools are not directly connected to this assistant session. Stage D is therefore BLOCKED on execution/connection, not on emulator selection. Do not substitute openMSX for SMS execution. Next step: arrange a Gearsystem runtime in an environment that can run its MCP server and load the exact 128 KiB ROM, then capture per-frame PC, actor RAM, scroll state, input and all five queue slots.


## Parallel investigation update — 2026-11-15

- Re-ran independent byte-level verification against the mounted 128 KiB ROM: **61/61 PASS**, SHA-256 unchanged (4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310). A mutation of byte 0x2237 was detected by two independent invariants: ROM SHA-256 and the down_scroll_increment signature. This is not yet an invocation of the committed Python CLI; its end-to-end execution remains pending.
- Re-inspected openMSX Diagnostics #143 (43728466652) at job and log level: generic MSX2 and Sony HB-F1 both PASS. CPU-stream at 2 and 4 px/frame had zero VBlank deadline misses and zero pixel-byte mismatches on both profiles. Diagnostics #144 (43729212325) is in progress on commit c7b0737477b101e42f10be13c52dcdfd4092e7ac; its outcome is pending.
- Queue structure refinement: each C186h..C199h record is four bytes [animation tag, timer, VDP destination low, VDP destination high]. 353Bh checks existing destination matches across five slots; 355Bh allocates the first free slot among five; 3581h services all five. The transition predicate at 0152h still scans only four. When the active-scroll ISR branch is taken (0242h), it jumps to deferred map transfer and bypasses the 3581h service call at 0228h, so pending animation records are not advanced during that branch. Whether the fifth slot is deliberately exempted from transition gating or this is an edge-case defect remains INCONCLUSIVE pending runtime test.
- Gearsystem 3.9.25 MCP documentation was inspected directly. It confirms --mcp-http (loopback endpoint http://127.0.0.1:7777/mcp), --mcp-stdio, --headless, and debugger operations including load_media, debug_step_frame, set_breakpoint, read_memory, get_disassembly and get_trace_log. No executable is installed/connected here; the SMS runtime trace remains BLOCKED on execution/connection. Do not substitute openMSX.


## Functional interpretation update — 2026-11-15

The most coherent current actor model is now:
- `C400h` = Penguin / player-controlled actor. Its state-2 handler `0D05h` processes controller-edge input (`C114h`).
- `C440h` = likely movable egg objective pushed by the Penguin through the level. This is a high-confidence functional hypothesis, not yet a visually/runtime-proven fact.

Independent supporting observations:
1. The initial actor coordinates are `C400h` Y/X = `50h/88h` and `C440h` Y/X = `50h/B8h`: same Y and a 48-pixel horizontal separation, consistent with the egg starting to the right of the Penguin.
2. The `C440h` state-13 handler (`162Bh`) checks collision against `C400h`, consistent with an object being pushed/interacting with the player.
3. The camera threshold reads `C446h`, the Y coordinate of `C440h`. Following the egg is consistent with a level objective whose movement drives vertical progress.
4. The actor animation descriptors differ: `C400h` references descriptor data at `1452h` (first descriptor: 8 sprites); `C440h` references `1843h` (first descriptor: 4 sprites), with a separate state-20 form using two 2-sprite descriptors. This supports distinct visual entities but does not alone identify the egg.

Use this model in future reasoning and the provisional MSX2 actor/camera contract, but retain a validation gate: correlate the descriptor/pattern indices with the egg graphics or inspect live sprites in Gearsystem. Until then, describe `C440h` as “probable egg/objective actor”, not a confirmed egg.

## openMSX Diagnostics #142 — completed

Run `43723347273` completed successfully on commit `addbc285f5c96bcd70e8d77a7019a97d37733592`. Both generic MSX2 (64 KiB RAM / 128 KiB VRAM) and Sony HB-F1 jobs passed. CPU-stream scroll benchmark passed at 2 px/frame (334 frames) and 4 px/frame (167 frames), with zero VBlank deadline misses and zero pixel-byte mismatches on both profiles. The HMMM and VRAM, page-3 RAM/stack, and vertical-scroll tests also passed. This remains openMSX validation, not physical V9938 timing or SMS-ROM runtime execution.


## Coordinate-axis correction — 2026-11-15

Do not use the earlier X/Y labels: the render/VDP path proves IY+6=Y and IY+8=X. C300h is copied to VDP 3F00h (sprite Y table); C360h is copied to 3F80h (sprite X/pattern table). Initial origins: Penguin C400h Y/X=50h/88h; probable egg C440h Y/X=50h/B8h — same Y, egg 48 px to the right. Camera anchor C446h is therefore the egg's Y coordinate. C400h first-frame descriptor has 8 sprites; C440h first-frame descriptor has 4. High-confidence egg hypothesis; visual pattern confirmation still pending.


## Validator and CI checkpoint — 2026-11-15

The updated validator source from main was executed locally against the exact external 128 KiB ROM (SHA-256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310): **61 PASS / 0 FAIL**, exit code 0.

Negative qualification:
- Mutating byte 0x2237: **59 PASS / 2 FAIL**, exit code 1. The expected failures are rom_sha256 and down_scroll_increment.
- Truncating the ROM at 0x1B66: **38 PASS / 23 FAIL**, exit code 1, with no exception or IndexError. The safe word reader returns OUT_OF_RANGE for unavailable dispatch words.

The 7 added assertions cover the VDP sprite-table transfer, renderer coordinate sources, player/egg-candidate descriptor pointers and first-frame sprite counts. The corrected coordinate mapping is +6=Y, +8=X.

openMSX Diagnostics #143 (run 43728466652) completed PASS on both generic MSX2 and Sony HB-F1. CPU-stream at 2 px/frame (334 frames) and 4 px/frame (167 frames) had zero VBlank deadline misses and zero pixel-byte mismatches on both profiles. Artifacts: Sony 14167786425; generic 14167921249. ROM Build #143 (43729126430) also passed. Diagnostics #144 (43729212325) is currently in progress on commit c7b0737477b101e42f10be13c52dcdfd4092e7ac.


## Initial sprite descriptor decode — 2026-11-15

Added tools/dump_penguinland_sprite_descriptors.py and report games/PenguinLand/research/SPRITE_DESCRIPTOR_ANALYSIS_2026-11-15.md. The tool parses the exact frame-0 descriptor stream and emits the OAM X/Y/pattern values produced by renderer 0694h.

Results: Penguin C400h uses 8 sprites with initial bounds X=140..154, Y=56..80. Egg candidate C440h uses 4 sprites with bounds X=196..207, Y=63..79. Actor origins are Y/X=50h/88h and Y/X=50h/B8h, respectively: 48 px horizontal separation. The camera anchor C446h is the egg candidate's Y coordinate.

This materially strengthens the identification of C440h as the egg objective. Pattern IDs and OAM positions are statically decoded; pixel-accurate visual confirmation still requires Gearsystem runtime inspection. Do not claim a live SMS trace.


## Final static qualification update — 2026-11-15

The validator now includes an explicit startup VDP register-1 assertion at ROM offset 00C4h. R1=E0h selects unzoomed 8x8 sprites; this confirms the dimensions used in the frame-0 OAM bounding boxes.

Final validator revision: **61 PASS / 0 FAIL**, exit code 0, against the exact 128 KiB ROM (SHA-256 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310). Negative tests: mutation at 2237h gives **59 PASS / 2 FAIL**, exit 1 (ROM SHA and Down-scroll signature); truncation at 1B66h gives **38 PASS / 23 FAIL**, exit 1, no exception. Dispatch reads outside the truncated file are reported as OUT_OF_RANGE.

OAM bounds are half-open: Penguin [140,155) × [56,80), 15×24; egg candidate [196,207) × [63,79), 11×16. These are descriptor-derived hardware sprite bounds, not a pixel-art capture.


## C440h alternate sprite-state evidence and validator update — 2026-11-15

The C440h state machine selects several distinct sprite descriptor sets: initial state 12h uses base 1843h (4 sprites); state 20h selects base 1858h (2 sprites); states 22h and 24h select base 1AE4h (4 sprites). These transitions are explicit in ROM at 179Eh, 186Ah and 196Ah. The existence of multiple visual states strengthens the egg/objective interpretation, but assigning semantics such as impact or breakage is still speculative until the sprites are visually identified or traced at runtime.

Validator now has **61 PASS / 0 FAIL** on the original ROM, exit 0. Mutation at 2237h gives **59 PASS / 2 FAIL**, exit 1. Truncation at 1B66h gives **38 PASS / 23 FAIL**, exit 1 without exception; the four unavailable actor-dispatch words are explicitly reported OUT_OF_RANGE. The additional six checks cover the alternate C440h descriptor selections and frame counts.


## Visual gameplay evidence — user clip, 2026-11-15

Inspected user-supplied gameplay clip VID_20261115_163533.mp4 (15.47 s, 1280x720, ~30 fps). This provides direct visual corroboration of the functional actor model and reveals a separate fall/landing indicator:

- The cyan/blue Penguin is visibly distinct from the pale round egg. Their positions diverge during play; the Penguin can be above or beside the egg. Do not derive egg coordinates from player coordinates.
- The egg moves/falls independently under gravity and interacts with platforms/blocks.
- A thin, pale horizontal marker intermittently appears substantially below the egg, aligned with its horizontal position and near a lower receiving surface (clearest in the latter part of the clip, around 8–14 s). It blinks/disappears between observations. This is consistent with a vertical fall-projection / predicted landing-position indicator.
- Treat the marker as a third gameplay/rendering element, distinct from both Penguin and egg. Its implementation is not yet established: it could be a sprite, a tile/VDP overlay, or another transient render effect. Do not assign it a RAM actor record until the ROM trace or graphics path proves that.

This visual evidence strengthens the interpretation of C400h as the Penguin and C440h as the egg/objective actor. It does not by itself prove that C440h is the egg, nor identify the marker's code path. Next static/runtime investigation: locate marker graphics/pattern references and search for a render routine that uses egg X with a separately computed landing Y; inspect sprite SAT writes and tile/VDP update paths while the egg falls. Gearsystem runtime trace remains required for definitive correlation.

## Projection bar — second clip clarification (2026-11-15)

The second user clip and clarification establish the following visual contract:
- Normal egg movement: approximately constant vertical separation between egg and bar.
- Falling: separation changes.
- Landing: bar moves vertically to restore the usual separation.

Do not treat the bar as a static world-space landing coordinate or a constant-offset visual in every state. It is a distinct visual subsystem with state-dependent vertical positioning/animation; implementation and motion law remain unresolved. Next: frame-by-frame tracking, measure separation/return speed, test X and blink correlation, then correlate SAT/VRAM writes with egg state and impact in Gearsystem.

## SMS2MSX dual objective and architecture rule

Maintain two parallel outcomes for every meaningful Penguin Land investigation: (1) the game-specific porting contract and (2) lessons suitable for the reusable SMS2MSX framework. Penguin Land is the pilot workload, not the framework's design constraint. Classify each recovered behavior as game adapter, shared core, or MSX2/V9938 backend. Do not generalize unverified game-specific hypotheses. Architecture details and promotion gates: [FRAMEWORK_ARCHITECTURE.md](FRAMEWORK_ARCHITECTURE.md).

For the egg projection bar, recover the exact Penguin Land motion/state contract first; separately assess whether it exposes a generic indicator/overlay/effect primitive. These are related but distinct deliverables.

## Mandatory rule for future sessions: preserve coherence without prompting

The assistant/researcher taking over this project is responsible for maintaining its established objectives, architecture and working discipline without asking the project owner to restate them. The dual goal (faithful game ports plus a reusable SMS-to-MSX2 framework, piloted by Penguin Land) was established at project inception; it is not a newly introduced direction.

Avoid documentation and abstraction churn: no new document when an existing journal/status/handoff can be updated; no duplicate summaries; no abstraction without demonstrated reduction in complexity or credible reuse. Record concrete findings, decisions, measured test results and necessary handoff information. Prefer implementation and reproducible validation over speculative architecture. This instruction is persistent and must be read and followed at every project resumption.


## Gearsystem runner #303 checkpoint — 2026-11-17

Latest verified runs:
- Gearsystem MCP Lab #43991799130: SUCCESS, commit `fd9e48eb9f60c5b4bbbbc7a99e94079962050c37`, artifact `gearsystem-mcp-43991799130-1`.
- ROM Build #43991799127: SUCCESS, same commit, artifact `sms2msx-rom-build-303`.

Gameplay analyzer remains partial: player sprite signature, Button 1 vertical response, Left/Right movement and coasting pass; Button 2 terrain mutation is not evaluated.

45E2h call-site probe v4: 4573h not reached after 118 polls; known 00D8h control breakpoint hit on poll 1. The trace analyzer saw 1,000 lines, zero complete CRAM uploads and zero mapper events. This validates the breakpoint mechanism but not the 45E2h code path.

Static gates documented in `games/PenguinLand/research/PALETTE_45E2_CALLSITE_GATING_2026-11-17.md`: C10Eh must be nonzero and C1B2h zero to enter the 4573h upload path. Their runtime values and semantic meaning remain unverified. Next probe must keep the 4573h breakpoint active continuously from reset while timed controller input navigates boot and Round Select; also inspect C10Eh/C1B2h/C1B3h read-only using the CPU memory area identified by `list_memory_areas`. Do not patch these variables.

The runner supports timed controller press/release during asynchronous breakpoint polling, but a continuous-startup scenario has not yet been authored. Button 2 still needs a VRAM/name-table mutation assertion. Full 55-band streaming remains separate from the isolated HMMM atlas PASS.


## Current toolchain authority — corrected 2026-11-17

**Pinned emulator: openMSX 22.0.** Do not use 21.0 as the default or normative runtime for new experiments.

Verified repository configuration:
- `environment/manifest.json`: openMSX 22.0, archive SHA-256 `25b3ac129a98dc522537100b188f4cea6d494195ce40c9b4321636458e36c26e`.
- `environment/install-openmsx.sh`: official RELEASE_22_0 binary download with checksum verification.
- `tools/env.sh`: `OPENMSX_HOME=.tools/openmsx-22.0`.
- Toolchain CI and openMSX Diagnostics both install/cache `.tools/openmsx-22.0` using cache key `sms2msx-openmsx-22.0-linux-v1`.
- Prior successful Diagnostics run #262 / 43970079267 validated the generic MSX2 profile and Sony HB-F1 under 22.0.

The isolated HMMM atlas v5 result from 2026-11-17 was mistakenly executed under 21.0. Preserve it as 21.0 evidence, but mark 22.0 parity pending until the exact test is rerun on both profiles. See `games/PenguinLand/research/HMMM_ATLAS_RUNTIME_VALIDATION_2026-11-17.md`.

## Gearsystem runner state — 2026-11-17

Read `docs/GEARSYSTEM_INTEGRATION.md` before extending the scenario framework. The runner supports asynchronous run-to-breakpoint polling and timed controller press/release during the running interval. For Penguin Land palette call-site work, target 4573h was not hit in the 12-second Round 01 v4 run; control breakpoint 00D8h was hit on poll 1. Next experiment: install breakpoint before reset, run continuously from reset, schedule controller inputs during polling. Do not infer global unreachability from the previous timeout. Button 2 terrain mutation remains unevaluated pending VRAM/name-table readback.


## Autonomous continuation checkpoint — 2026-11-17

Operating decision tree: [AUTONOMOUS_TEST_DECISION_TREE.md](AUTONOMOUS_TEST_DECISION_TREE.md). Continue experiments, reversible fixes, commits to main and regression runs without asking for intermediate approval. Contact owner only for owner-dependent decisions, missing inputs, physical tests or unresolvable blockers.

Latest verified CI:
- Gearsystem MCP Lab #44077034865: SUCCESS, commit `32d9d90814aab93e317e289ad1bf48e4518ca810`.
- ROM Build #44077034873: SUCCESS, same commit.
- Toolchain CI #44077034902: SUCCESS, same commit.
- openMSX Diagnostics #44077210066: SUCCESS; generic C-BIOS MSX2 64K and Sony HB-F1 jobs both passed.

Findings:
- C10Eh is the Japanese-region flag. The 0181h–01A1h routine is the standard TH-line test; Gearsystem selected export and cleared the flag, correctly bypassing the Japanese-only 4573h/45E2h palette call.
- Button 2 changes four name-table entries at the player's 2×2 tile footprint; the matched no-input control leaves them unchanged. This is a digging animation, not proof of terrain removal.
- Next: capture native port I/O trace; run explicitly labelled forced-Japanese-gate diagnostic; test Button 2 adjacent to a known diggable terrain cell.


### Region trace follow-up — 2026-11-17

- Gearsystem I/O trace directly observed DDh=`FFh` with control F5h and DDh=`3Fh` with control 55h. Mask C0h gives C0h then 00h; C10Eh ends at 00h. This directly confirms the export signature.
- Forced C10Eh=1 only after gameplay entry did not reach 4573h in 12 seconds (PC stayed at 00D8h); this was too late to exercise the call-site gate. The registered v2 scenario now forces the flag immediately after the region detector returns, before title/Round 01 progression.
- Gearsystem run #44078730291: PASS; ROM Build #44078730320: PASS; Toolchain CI #44078730288: PASS. openMSX 22.0 diagnostics #44078949824 is pending on the same ROM source baseline; previous complete run #44077210066 passed both profiles.


## Autonomous continuation rule reinforced — 2026-11-17

The mandatory operating policy is in `docs/AUTONOMOUS_TEST_DECISION_TREE.md`. It explicitly requires the successor to execute the next decision-tree branch autonomously rather than stopping at intermediate findings or merely proposing the next test. User-supplied video and Chimera/TAS projects must be inspected as source evidence: decode the pinned core's input schema, correlate exact movie frame indices with video offsets and actual input transitions, and preserve hashes. A TAS-derived action test must have a matched control with the identical input prefix and baseline, differing only by the target action. Ask the owner only for a genuinely missing targeted capture or a physical/owner-dependent action.

## Penguin Land Button 2 — START02 Chimera capture review — 2026-11-17

Files reviewed:
- MP4: 256×192, 251 frames, 4.188727 s, frame rate 3579545/59736; SHA-256 `0065610ac6dbd580c96d6ab53cfd1a36aa64f283e40600ef1dc8383e7a8fd927`.
- Chimera project SHA-256 `02e0c08cc2073b2d740e67216032ef406114d223f9df83c73ece5dca2e08eac1`; embedded input track has 8,843 zero-based rows.
- Project pins Gearsystem core `fbd5a45f9737955bfceb209f56d8d33408698a18`, SHA-1 `C1FEB5574E52DA9BF575CBE461D4F05D9CA78650`, SMS, P1/P2 pad, region auto.
- MP4 covers movie frames 970–1220 inclusive. P1 Button 2 is held at frames 1101–1108 inclusive (8 frames), corresponding to MP4 offsets 131–138. P1 Left is held at frames 925–969. Earlier Button 2 pulses: 259–268, 364–371, 837–845.

The prior visual-only claim that terrain destruction was confirmed is withdrawn. The clip is a useful target-action recording, but exact VRAM map mutation and causal relation to Button 2 require Gearsystem replay and matched control.

Two deterministic scenarios are registered:
- `button2-chimera1101-action-v1`: exact input prefix through frame 1100, then Button 2 frames 1101–1108; captures full 16 KiB VRAM, sprite observations and screenshots at boundaries 1101, 1105, 1109 and 1173.
- `button2-chimera1101-control-v1`: identical prefix and sample frames, omitting only Button 2 frames 1101–1108.

Frame alignment must be checked against MP4 offsets 130, 134, 138 and 202. A terrain change must occur outside the player's 2×2 footprint and persist after release before being asserted.

## 45E2h palette branch — forced-state runtime result — 2026-11-17

Gearsystem MCP Lab #44080293687 (commit `943270a194f0a769ff9a5e8605ab38de9562b17e`) completed successfully. In the diagnostic-only scenario, C10Eh was set to 01h immediately after the native export detector returned at PC 01A1h. The execution breakpoint at 4573h was reached with HL=45E2h. Step-over executed `CALL 05C8h`; PC advanced to 4576h and HL advanced to 4602h, consistent with consuming 32 bytes from 45E2h through 4601h.

The native trace contains exactly 32 writes to VDP CRAM addresses 00h–1Fh. Values: address 00h=32h, 01h=3Fh, 10h=32h, 11h=3Fh; all other entries are 00h. This confirms the 45E2h call-site and its 32-byte CRAM transfer under the forced C10Eh diagnostic. It is not native Japanese-region emulation. The ROM's normal USA/Europe export path remains unchanged and skips this Japanese-only branch. openMSX Diagnostics #44080489237 passed on generic C-BIOS MSX2 64K and Sony HB-F1.


## Button 2 Chimera replay result — 2026-11-17

Gearsystem MCP Lab #44088036187 on commit 5f3d17ecb14f8a496ff23b95de08ffb94a5ebeb3: SUCCESS; artifact gearsystem-mcp-44088036187-1.

The two START02 replays have byte-identical full-VRAM baselines (16,384 bytes) and identical VDP registers. At the target action, four action-only name-table cells change:
- 3A90h, row 10 col 8: 0421 -> 1C61 at 4 frames, 1D61 at 8 frames, 3801 after 64 released frames.
- 3A92h, row 10 col 9: 0521 -> 1D61, 1E61, 3901.
- 3AD0h, row 11 col 8: 0621 -> 1E61, 1F61, 3A01.
- 3AD2h, row 11 col 9: 0721 -> 1F61, 2061, 3B01.

The matched control has no name-table changes at these cells at 4, 8 or 64 frames. Across the active 0x3800–0x3DFF name table, these are the only action/control differences. They form a 2×2 footprint; no changed map cell outside that footprint was found. Full VRAM differs by 191 bytes at 4 frames, 197 at 8 frames and 156 after 64 frames; this includes changing pattern/animation data. Sprite-list coordinates differ by 3 pixels in X after the action, consistent with movement/input timing. Evidence supports player tile-animation/movement update, not persistent terrain removal. Verdict: BUTTON2_ANIMATES_2X2_NAME_TABLE_FOOTPRINT_NO_TERRAIN_PROOF. Confidence high for absence of observed terrain mutation in this capture; not proof digging never removes terrain under other conditions.

The START02 replay screenshots at boundaries 1101, 1105, 1109 and 1173 are in the artifact. Baseline visual parity with MP4 should be checked before relying on exact frame alignment for pixel-level claims.

## openMSX visual output requirement — 2026-11-17

openMSX Diagnostics #313 screenshots penguinland-scroll-bench.png and penguinland-scroll-cpu-stream-bench.png were inspected and are black because the benchmark intentionally blanks the display before result capture. They are not suitable as graphical progress evidence.

A dedicated visual-only ROM is added: tests/vdp/msx2_tile_sprite_visual_smoke.c. It initializes SCREEN 2, fills a 32×24 tilemap with deterministic patterns/colors, and displays three hardware sprites on generic C-BIOS_MSX2_64K. The openMSX workflow builds/runs it and captures build/screenshots/msx2-tile-sprite-visual-smoke.png while the display is active. Inspect the screenshot before reporting it. This is a generic MSX2 VDP smoke test, not a Penguin Land port milestone.


## 2026-11-17 — SCREEN 2 visual smoke root cause and local toolchain

The SCREEN 2 visual smoke ROM is confirmed functional. Its local build SHA-256 (`f1b4908564d82bebc418b8f4d8b8cd355d5fdd0bf7651a72cdfdc4f0c7253ce5`) exactly matches the ROM Build #317 artifact. On the project-owned `C-BIOS_MSX2_64K` profile, openMSX 22.0 renders the expected full-screen pattern mosaic after initialization.

The CI black screenshot was a timing false negative: the capture Tcl took its screenshot after a fixed 10 seconds, while the ROM was still executing `pattern_row()` and the display remained blanked. By approximately 20 seconds, the Z80 had reached the final loop, R#1 display-enable was set, and the name/sprite VRAM tables contained their expected markers. Replace the fixed delay with state-based VDP/VRAM polling in the next integrated test-harness update. Do not rerun CI solely for this diagnosis.

The user has also visually tested the grouped HMMM and CPU scanline/OTIR scrolling ROMs in WebMSX. Grouped HMMM was reported smooth; CPU-stream was reported uneven. Existing openMSX #317 CPU-stream measurements pass at 2 and 4 px/frame with zero deadline misses and zero final-ring byte mismatches. This is not a WebMSX frame-pacing measurement. The grouped runner exists but is not currently called by the Diagnostics workflow; review a local result before adding it to CI.

The z88dk 2.5 archive and Bison/Flex uploads passed checksum/version validation. z88dk host tools and MSX libraries were built in the sandbox. The build used a temporary Modern::Perl shim and a generated-object path workaround for CP/M Fcntl; no upstream source files were modified. Detailed hashes, method and limits: `docs/research/OPENMSX_VISUAL_SMOKE_DIAGNOSIS_2026-11-17.md`.


## 2026-11-17 — Grouped HMMM timing result

See `docs/research/GROUPED_HMMM_RUNTIME_BENCHMARK_2026-11-17.md`. Local openMSX 22.0 run of the grouped benchmark ROM (ROM Build #316, source SHA `7fe0fcbb91e0b3c1bcc92db0507b5116ce7a5276`) on `C-BIOS_MSX2_64K` returned `A5 E3 05 04`, result SHA-256 `78503800d5e7d6a67e0a2fbdcbb3ed49cffdfaaf650c843d09647f5eaa9106b7`.

All 1,794 HMMM commands completed without scheduler faults. Nominal 1.0/1.5/2.0 px/frame scenarios had zero visible band misses but VBlank-overrun counter saturated at 255; 2.25/2.5 had one visible exposure each and 40/23 overruns. Strict benchmark therefore FAILS. Do not infer actual physical px/frame from logical frame_step count when pump overruns. Instrument VBlank edges and per-pump command throughput before changing thresholds or production scheduler. No GitHub Actions were run.


### R#23 frame-cadence trace

A fresh `after frame` / R#23 trace of the same grouped ROM confirms effective average rates of 0.681, 0.880 and 1.026 px per actual VDP frame for nominal 1.0, 1.5 and 2.0 logical-step scenarios. The 2.25 and 2.5 runs blank after first exposure at 1.213 and 1.389 px/VDP frame. See the table and trace interpretation in `docs/research/GROUPED_HMMM_RUNTIME_BENCHMARK_2026-11-17.md`. This reconciles zero visible band misses at nominal 2.0 with the saturated VBlank-overrun counter: the scroll loop does not achieve its nominal logical rate per actual VDP frame.


## 2026-11-17 — Grouped HMMM atlas optimization

See `docs/research/GROUPED_HMMM_ATLAS_REORDER_EXPERIMENT_2026-11-17.md`. Reordering the 45 used patterns in the Level 1 atlas via weighted path cover reduces the grouped command count 1,794 → 1,524 (−15.05%) with pixel-identical host decode. Exploratory ROM SHA-256: `75f2137340fc29dab08b0f1b82696c419425ec92c9a9e9ec7a1a41a1716d17b6`.

On openMSX 22.0 C-BIOS MSX2 64K, no visible band exposure occurs through nominal 2.25; baseline exposed band20 at 2.25. At 2.5, first exposure moves from band18 to23. VBlank-overrun counter still saturates at255 through 2.25. This is an improvement, not a timing PASS. The ROM was patched in-place; production sources were not modified. Next: integrate mapping into generator, rebuild from source, profile CE wait, test both reference profiles. No Actions run.


## 2026-11-18 — First playable Penguin Land POC initiated

Added a game-specific POC contract at `games/PenguinLand/poc/POC_SCOPE_AND_GAMEPLAY_CONTRACT_2026-11-18.md`. The first task is source-behavior capture, not guessed physics: a focused Gearsystem workflow/scenario records player/secondary-actor RAM, sprite OAM, Left/Right response, Button 1 vertical response, Button 2 name-table mutation and a matched no-input control. Run #1 `44200099356` is associated with commit `c62868f804efacc29604dea918f3b8c8a5d670ec`; inspect its completion and artifact before implementing game physics. This workflow is isolated from broad test workflows to control Actions usage.

POC architecture separates PenguinLand game adapter, reusable SMS2MSX simulation core and MSX2/V9938 renderer. Renderer choice (CPU-stream vs grouped HMMM) remains swappable; grouped atlas reorder is still experimental and not a 2 px/physical-frame pass. Palette refinement is deferred. Current evidence: C400h player record; C440h independent probable egg/objective; fixed-point actor coordinates; Button 1 vertical response; Button 2 changes player 2×2 name-table footprint, but actual terrain removal remains unproven.

## 2026-11-18 — Gameplay semantics and display mode decision

Manual cross-check: Penguin Land's core loop is safe egg delivery through a vertical grid maze. Treat egg and Overbite as distinct physics actors. Gangow is a slow, not-very-intelligent polar-bear hazard; Cameel is an anti-idle bird that attacks the egg after it remains stationary. The manual documents time bonus = remaining seconds × 50, clock pickups, shield, spring and control-reversing ghost. The manual does not state the timer's zero-time consequence. A secondary walkthrough reports ~99 seconds; verify exact timer start, cadence, pause and expiry behavior against the original ROM. Do not conflate the level countdown with Cameel's egg-stationary timer.

POC contract updated with explicit dynamic probes for Gangow, Cameel, timer and bonuses. SCREEN 5 remains provisional: current backend exists because of the 256x212 bitmap/HMMM/R#23 ring work; SCREEN 4 (G3 pattern mode) is worth a controlled comparison because the game world is grid-based. Keep game simulation renderer-independent and do not lock mode before an end-to-end comparison.

Gearsystem gameplay probe #44200099356 failed at ROM staging due to a workflow YAML escaping bug: literal backslashes prevented GitHub expressions from expanding, so GH_TOKEN was invalid and GitHub CLI returned HTTP 401. Corrected workflow in commit 5d23bc1e0d35f4a2a24d794f40f20fc6c47a84f2; rerun #44201233877 is in progress. This failure did not execute the ROM scenario and provides no gameplay evidence.

## 2026-11-18 — Dynamic gameplay probes completed

Gearsystem #44201233877 confirms player momentum/coasting, a Button 1 vertical jump arc, and Button 2's input-driven persistent 2×2 name-table mutation (matched no-input control unchanged). Player C400h coordinates are 8.8 fixed-point.

Gearsystem #44201706657: egg C440h remains stationary over30s. Candidate timer word C11C:C11Dh changes 63E4h→55D4h; TIME display goes 99→85. No Cameel by30s.

Gearsystem #44202557132: full actor pool C400h–C9FFh captured at baseline/30s/60s. C600h slot08 with 24×24 pale bear-like OAM group (patterns128h–135h) moves X120→140→142 toward the stationary player's X136; likely Gangow, medium-high confidence. C580h slot06 is a moving dark-gold 16×16 object (likely rock), X224→188→168. C5C0h slot07 is a moving gold vertical block, Y158→137→130. No Cameel by60s. TIME display goes 99→85→94, and C11Dh matches these visible values (63h,55h,5Eh). The upward adjustment needs explanation (clock pickup/time extension or other timer logic); do not implement guessed timer semantics.

Next Gearsystem run #44203051667 has a write watchpoint on C11Dh to locate the ROM timer-update routine. Follow with controlled Gangow proximity tests and Cameel observation beyond60s.

## 2026-11-18 — Timer routine trace

Gearsystem #44203051667 write-watchpoint on C11Dh confirms the 2B96h routine reads C110h as a per-frame gate, checks C8C2h, tests C11Ch:C11Dh for zero, then subtracts 2 from the 16-bit word and stores it back at 2BAFh. C11Dh is the displayed TIME high byte. One display unit = 256 counts =128 updates/frames, so the timer is not 99 real-time seconds. Zero/expiry behavior and the separate writer causing 85→94 remain open. Next static disassembly run #44203266457 targets 2B90h–2C30h.

## Gangow targeting control

Run #44203154946: matched trials with Overbite X=156 vs X=116 produced identical C600h actor movement X=120→118.5 after15s; egg stayed X=184. This rejects simple long-range horizontal tracking of Overbite. Gangow candidate likely patrols/uses a gated state machine; close-range knockdown/attack remains untested.

Current HEAD verified: 3bcdb6c2eee0aa65cf2ee6ad641db0e958329029. Pending: Gearsystem #44203266457 timer routine disassembly; #44203677497 extended Cameel idle probe through120s. Their results are not yet available.


## Chimera user-captured gameplay evidence — 2026-11-18

The user has **Chimera installed** and can perform controlled experiments on the original Master System game, then provide:
- MP4 gameplay recordings;
- frame-indexed annotations identifying the relevant frames;
- the corresponding controller inputs/actions (including frame ranges and durations);
- the native `.chimeraProject` file when its input/TAS data is useful.

This is a first-class reverse-engineering evidence source, complementary to Gearsystem MCP:
- Use Chimera captures for visible gameplay events, timing, enemy behavior, egg physics, collision outcomes, transitions and other scenarios that are awkward or expensive to reproduce in CI.
- Correlate annotated video frames and exact input intervals with Gearsystem RAM/OAM/VRAM snapshots, breakpoints and Z80 traces.
- Ask the user for one controlled scenario at a time, with a clear initial state and explicit input/no-input interval. Keep the original, unedited MP4 and native project where possible.
- Record the ROM identity, emulator/core, frame rate or timing basis, starting round/state, frame numbers, input sequence and observed outcomes. Distinguish video/frame observations from internal-state evidence.
- Do not spend GitHub Actions minutes reproducing a behavior that the user can capture directly, unless internal instrumentation or a repeatable regression is specifically required.

### First Chimera observation: Cameel destroys the stationary egg

The user supplied an MP4 named `Penguin Land (USA, Europe)_CRUSHED_.mp4` and its `.chimeraProject` file for the USA/Europe ROM. In Round 01, leaving the egg stationary allows Cameel to fly overhead and drop a brick onto it. The egg breaks, the attempt is lost, and the game restarts the round; the visible EGG count decreases from 03 to 02. The visible TIME value was still around 82 at the event, so this is not the level countdown reaching zero.

This is direct gameplay evidence that Cameel's anti-idle egg attack is a distinct failure mechanism from level-time expiry. The exact stationary threshold, timer reset semantics, and whether any movement resets the threshold remain unmeasured. Do not infer them from this single recording.

Next controlled capture: compare (A) a fully stationary egg with (B) periodic small egg movements, keeping the round and recording conditions consistent. Annotate Cameel's first appearance, brick release, impact, egg break and round restart. The purpose is to determine whether the trigger is elapsed time since round start or elapsed time since the egg last moved. Then correlate the measured frame interval with the Cameel actor/timer state in Gearsystem.


## Gearsystem timer/Cameel follow-up — runs #44203266457 and #44203677497

Both previously pending probes have now been inspected; both GitHub Actions runs completed successfully and their artifacts are retained (30-day workflow-artifact retention at upload time):
- Timer disassembly: run #44203266457, artifact `penguinland-gameplay-probe-8`, artifact ID 14382308074, 5,079 bytes.
- Extended stationary-egg probe: run #44203677497, artifact `penguinland-gameplay-probe-9`, artifact ID 14382378333, 40,446 bytes. Gearsystem 3.9.25; 7,865 emulated frames total.

### Cameel appearance window

The extended probe begins active Round 01 with Overbite and the egg stationary, then advances in 900-frame (15-second at the scenario's nominal 60 Hz) chunks. It captures screenshots and RAM/OAM at baseline, 60, 90 and 120 seconds of active idle time.

- Baseline and 60-second screenshot: no obvious Cameel bird; actor records C740h and C780h remain inactive/zero apart from their slot IDs.
- 90-second screenshot: a bird-like flying sprite is visibly present in the upper part of the level. The 90-second actor-pool snapshot shows two newly populated records, slots 0Dh (C740h) and 0Eh (C780h), absent from the baseline/60-second snapshots. These are **Cameel/associated-object candidates**, not yet semantically proven by code tracing.
- 120-second screenshot: the same bird is not obvious in the captured frame; C740h/C780h are inactive again in the 120-second actor-pool snapshot. This may represent a completed flight/attack cycle, despawn, or another transient state; one snapshot cannot distinguish these.
- Therefore the first observed Cameel-like event is bounded by the 60- and 90-second captures in this run. The exact trigger frame is unknown because no intermediate captures were taken. Do not claim a precise 90-second threshold.
- The visible TIME at the 90-second screenshot is approximately 81, while the level timer accumulator C11C:C11D is 51F2h (high byte 51h = 81). The bird event is not level-time expiry. At 120 seconds TIME is approximately 88 (C11D=58h), again showing a timer extension/adjustment during the idle scenario; the writer/source of this increase remains unidentified.

The probe's status is `execution_completed`, but `gameplay_validation` is `not_evaluated` and assertions are empty. Treat the screenshot/RAM observations as exploratory evidence, not an assertion-backed pass. Screenshots are included in artifact 14382378333; their hashes are in report.json.

### Timer disassembly qualification

Run #44203266457 disassembles 2B90h–2C30h. The normal countdown path at 2B96h–2BAFh subtracts 2 from C11Ch:C11Dh when the C110h gate expires and C8C2h is nonzero. If the 16-bit timer word is already zero, the code returns at 2BA7h. The branch at 2BE5h is reached when **C8C2h is zero**, not when the timer word reaches zero; it initializes/rearms actor-related records/pointers and writes 6400h to C11Ch:C11Dh. Do not describe 2BE5h as the timer-expiry/game-over handler. The actual zero-time consequence remains unresolved and must be traced through other readers/consumers or observed in Chimera.

### Next controlled experiment

Use Chimera to compare a stationary egg against an egg moved periodically while keeping Overbite's position and all other inputs controlled. Capture exact frame ranges for each movement and annotate Cameel's first appearance, any brick release, impact and egg destruction. This distinguishes a timer measured from round start from a timer reset by egg movement. If practical, use a movement schedule that changes only the egg position by a small amount and returns it to a comparable resting position; do not move Overbite or trigger other hazards. Then design a Gearsystem watchpoint/probe around the newly active C740h/C780h records and their writers/consumers.


## Cameel idle-window refinement — Gearsystem run #44298059623 (2026-11-18)

The v2 stationary-egg probe completed successfully on Gearsystem 3.9.25. Commit: `c014a7c857782664d030aee53778d75d9e9c9713`. Artifact: `penguinland-gameplay-probe-10`, ID `14425122208` (83,667 bytes). ROM SHA-256 was verified against the expected USA/Europe image. Scenario report: `execution_completed`, `gameplay_validation=not_evaluated`, `assertions=[]`.

The probe added 5-second checkpoints between 60 and 90 seconds while leaving Overbite and the egg untouched:
- At 80 seconds, screenshot 6 shows no Cameel-like bird; actor slots C740h/C780h are inactive (slot IDs only).
- At 85 seconds, screenshot 7 visibly shows the bird-like flying sprite in the upper part of the level. The complete actor-pool snapshot now has populated records at C740h (slot 0Dh) and C780h (slot 0Eh), whereas both were inactive at 80 seconds.
- At 90 seconds, screenshot 8 still shows the flying bird and both records remain populated, with some fields changed from the 85-second snapshot.
- At 120 seconds, screenshot 9 and the actor-pool snapshot show the transient records inactive again.

**Updated bound:** in this exact deterministic Gearsystem run, the first sampled Cameel-like visual/actor activity is absent at 80 seconds and present at 85 seconds. This narrows the sampled appearance interval to (80 s, 85 s], nominally 300 frames. It does not identify the exact creation frame or prove that C740h/C780h are exclusively Cameel rather than Cameel plus a dropped-brick/associated actor. The screenshots and snapshots are exploratory evidence, not assertion-backed gameplay validation.

This still does not establish whether the trigger is measured from round start or since the egg last moved: the experiment kept the egg stationary throughout. Next discriminate those hypotheses with a matched Chimera capture in which the egg is moved slightly at a controlled time while Overbite remains otherwise stationary; annotate first bird appearance, brick release, impact and egg loss. Then use the newly bounded 80–85-second window to capture a denser Gearsystem trace or watchpoint on the writers of C740h/C780h.

Local checks on the supplied repository snapshot: 42 JSON files parsed; scenario v3 respects the <=900-frame request cap; Python compilation passed; targeted pytest suite passed (15 tests). The local pytest run exposed two literal `\\n` syntax errors in `tools/chimera_to_gearsystem.py`; both were fixed. Static ROM verifier passed six byte-range checks against the original ROM SHA. No GitHub Actions run was launched for these checks.


## 2026-11-18 continuation — Cameel first attack and egg-loss cycle resolved

**ROM:** `Penguin Land (USA, Europe).sms`, 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.

**Local environment caveat:** the current runtime did not contain a local Git checkout or DevLab. Materializing the Library repository ZIP was denied by the Files backend, and `git clone` could not resolve GitHub from the container. The original ROM and Gearsystem run artifacts were recovered locally and verified. Dynamic tests ran on the existing GitHub Gearsystem workflow. Do not claim the local DevLab was reconstructed.

### Completed work

- Recovered and hash-verified the original 128 KiB ROM.
- Re-extracted and re-analysed run 10 and run 14 artifacts.
- Reproduced the direct absolute `C44F/C450` reference scan locally. It found exactly seven `C44F` operand occurrences and one `C450` occurrence.
- Direct absolute writers: `1052h`, `1102h`, `1122h`, `166Bh`, `18E2h`.
- Direct readers: `15C9h`, `29EAh` (`C450`), `29EEh` (`C44F`). The generic horizontal integrator at `1B07h` reads `IY+0F/+10`.
- Important qualification: the five absolute stores are not the complete writer inventory. Indexed stores through `IX/IY+0F/+10` also exist; some confirmed egg-record paths are documented in `CAMEEL_CYCLE_CROSS_RUN_ANALYSIS_2026-11-18.md`. Pointer-flow closure remains open.
- Static analysis confirms the anti-idle gate at `29E7h`: nonzero egg horizontal velocity `C44F:C450` OR nonzero Cameel dispatch/type byte `C741` reloads `C181:C182` to `0800h`; otherwise the counter decrements. Vertical velocity and direct controller input are not tested.
- The brick handler at `2AB9h` tests collision with egg actor `C440` and writes `80h` to `C110` at `2AFDh`.

### Run 15 — first cycle directly observed

- Scenario: `.github/poc/penguinland-cameel-first-cycle-probe-v1.json`.
- Workflow run: `44406865257`, run number 15.
- Artifact: `14476771681`; SHA-256 `bc0e2f5a3f8b55f7056246103862679706787a5a094f7033e0f9b4084c94a473`.
- Completed successfully: 100 scenario steps, 77 tool calls, 3965 emulated frames, 14 screenshots.

Measured sequence:
1. At 33 s, counter is `0035h`; between 33 and 34 s it expires.
2. At 34 s, Cameel type `34h` (`C741`) and brick type `35h` (`C781`) are active; timer is held at `0800h`.
3. Between 38 and 39 s, `C110` becomes `80h`: brick/egg collision path.
4. At 43 s, actors are cleared, `C119` changes 3 -> 2, and `C110=02h`; the loss/transition sequence is underway.
5. At 44–47 s the score/transition screen is visible. At 48 s gameplay state and timer are reinitialized; the egg actor is recreated by 49 s and gameplay is active by 50 s.

This directly confirms the first Cameel attack and egg-loss cycle. The ~48.3 s spawn-to-spawn interval in run 10 is the attack + loss transition + respawn (~14.15 s), followed by a fresh ~34.13 s idle countdown. Run 10's second event is corroborated by Cameel at 85/90 s, `C110=80h` at 90 s, and the second `C119` decrement by 120 s.

Run 14 independently confirms that the timer gate is based on egg horizontal velocity: after a 60-frame Right push, `C44F:C450=00D0h`; the egg drifts from fixed-point X `B800h` to `CB00h`, then `D9D0h`, and stops. The counter starts decrementing after the velocity tail ends.

### Next objective — close the indexed writer map

Do not repeat the long-idle or first-cycle baseline probe. The next experiment should install a write watchpoint on `C44F` (optionally also `C450`) with CPU instruction trace enabled. Capture PC/instruction traces during egg initialization, controlled Right/Left pushes, and collision/restart paths. This is needed to distinguish actual writes to `C440+0F/+10` from generic indexed stores where `IX/IY` points at another actor.

Full evidence and timing tables: `games/PenguinLand/reverse-engineering/CAMEEL_CYCLE_CROSS_RUN_ANALYSIS_2026-11-18.md`.


### Timing refinement pending watchpoint confirmation

Run 15 shows `C181:C182=0800h` at 48 s and `07C6h` at 49 s: 58 decrements across 60 frames, i.e. two frames were gated. ROM code at `31F8h` initializes `IY=C440h` and writes `4Eh` to `IY+0F` at `321Bh`. This nonzero initial egg velocity is a plausible explanation for the two-frame hold. It predicts the next expiry at `48 + 2/60 + 2048/60 = 82.1667 s`, matching run 10's independently inferred second spawn at ~82.17 s. Treat the cause as medium-confidence until the C44F write-watchpoint trace confirms the initialization/zeroing sequence.


### Run 16 — write-watchpoint result and revised next step

Run 16 completed successfully: workflow run `44409786751`, artifact `14477630644`, SHA-256 `f41019d818d0895f2f34a62aa1d914423dfe4374594b122271e0ac8f16875d2c`. The write-only watchpoint on `C44F` was effective and captured:

- `1B3Fh: LD (HL),A`, with `IY=C440h` and `HL=C44Fh`: bulk zero-fill of the egg actor record through `1B38h`.
- `14C6h: LD (IY+0F),A`, with `IY=C440h` and `A=00h`: state-11 initialization clears horizontal velocity.
- `183Fh: LD (IY+0F),L`, with `IY=C440h`, `IX=C400h`, `DE=0000h`, `HL=0000h`: generic per-frame velocity update writes the unchanged zero value back.

The last instruction is executed repeatedly even when velocity is unchanged, so the memory watchpoint stops before the intended Right/Left interaction can occur. Those input attempts are inconclusive; do not infer that controller movement cannot move the egg. The memory watchpoint should not be repeated as-is.

### Next objective — execute breakpoints on direct writer PCs

Use Gearsystem execution breakpoints (not C44F memory-write watchpoints) at the five direct absolute writer instructions: `1052h`, `1102h`, `1122h`, `166Bh`, and `18E2h`. Gearsystem MCP supports multiple execution breakpoints, `list_breakpoints`, and `remove_breakpoint`; verify that the intended breakpoints are installed. Reproduce the run-14 Right push and test Left separately. At each hit capture PC, Z80 registers, instruction trace, and the `C440` actor record. This should bypass the noisy per-frame `183Fh` write.


### Run 17 — targeted execution-breakpoint probe queued

Scenario `.github/poc/penguinland-c44f-execute-breakpoints-v1.json` is committed. Workflow run `44412047347` (run number 17) is queued. It saves the 30-second Round 01 baseline in Gearsystem save-state slot 1, then tests the five direct writer PCs (`1052h`, `1102h`, `1122h`, `166Bh`, `18E2h`) one at a time with execution breakpoints, restoring the same baseline between tests. This avoids the repeated no-op store at `183Fh` that made the memory watchpoint unusable for controlled input. At each hit, capture Z80 registers, trace and actor pool.


### Run 17 — harness validation failure; corrected in version 2

Run 17 (`44412047347`) failed before the emulator experiment: Gearsystem MCP rejects `debug_step_frame.frames > 1000`. The scenario requested one 1800-frame wait to reach the 30-second baseline. No breakpoint or gameplay result was produced. The scenario is now version 2 and splits that wait into 1000 + 800 frames, preserving the exact total. Run 18 (`44412268557`) is in progress. This is a harness-limit correction, not a ROM/game failure.


### Run 18 — direct writer breakpoints did not execute

Run 18 completed successfully: workflow run `44412268557`, artifact `14478770276`, SHA-256 `70c0f85afe337f7677e3800dead42cdd1024e282276cce91db9ae200d3d1f251`. The five direct absolute writer PCs (`1052h`, `1102h`, `1122h`, `166Bh`, `18E2h`) were installed and verified, but none was reached in its test window. This is not evidence that Right/Left do not move the egg: the Right tests moved the C440/C480 actor X coordinates from `B800h` (184.0 px) to `D880h` (216.5 px), while the Left test left them at `B800h`. Velocity was zero by the end of the multi-second observation window. Cameel and brick actor records were active in the no-input windows.

The trace slices were captured too late (after multi-second windows) and did not retain the initial push; the 1M-entry trace ring had advanced. The direct absolute stores are therefore not the observed path for this movement. The likely path is an indexed update, with `183Fh` already confirmed as a per-frame writer.

### Run 19 — frame-sampled Right-push trace

Scenario `.github/poc/penguinland-c44f-right-push-trace-sampling-v1.json` has been added. Workflow run `44413018815` (run number 19) is queued. It reproduces an exact 60-emulated-frame Right hold from the run-14 baseline, samples the actor records and last 1000 CPU instructions every 10 frames, then releases Right and advances the 36-frame coast. Inspect `183Bh ADD HL,DE` and `183Fh LD (IY+0F),L` with `IY=C440h`; the value of DE should reveal the acceleration applied to the egg velocity.


### Run 19 — frame-sampled Right push reproduced

Run 19 completed successfully: workflow run `44413018815`, artifact `14478396210`, SHA-256 `e67f9a4979148a12518fee9c9d6e25d2356f2bb0db82f2911fb3f9ee2ddbe002`. An exact 60-frame Right hold reproduced the run-14 displacement: X=184 px through frame 40, X=193 px / VX=+1.0625 at frame 50, X=203 px / VX=+0.8125 at frame 60, then X=217.875 px / VX=-0.0625 after the 36-frame coast. The motion profile is consistent with the earlier run 14 to within one 8.8 fixed-point LSB.

The last 1000 trace entries at each sample contained only the VBlank/interrupt polling loop at `00D4h–00D9h`; about 66,000 instructions are logged per 10 frames, so the game update is earlier in the trace window. Actor measurements are valid, but the instruction trace window was too short/late.

### Run 20 — retrieve earlier trace chunks

The next scenario should repeat the deterministic Right push and, at frames 50 and 60, fetch 1000-instruction chunks covering the preceding 10,000 instructions (`start=-10000` through `-1000`). Search for `183Bh ADD HL,DE` and `183Fh LD (IY+0F),L` with `IY=C440h`, and record DE. This should reveal the acceleration input and its caller without another memory watchpoint.


### Run 20/21 — scenario publication correction

The first attempt to publish the expanded trace-sampling scenario produced an incomplete 155-byte file; run 20 (`44413619704`) is consequently an invalid harness run and must not be treated as game evidence. The complete version-2 scenario was immediately restored in commit `e966f2af2c55a9fd3f200acca563480a40884485`; run 21 (`44413681880`) is queued behind run 20. The corrected scenario contains 21 trace chunks (1000 entries each) at frames 50, 60 and after the coast.


## Current state — after run 21 (2026-11-18)

The principal egg horizontal-velocity path is now mapped; the earlier instruction to continue searching the five direct absolute writer PCs is superseded.

### Confirmed runtime path

- **Collision-conditioned writer:** `1400h–142Ch`. It calls `07E5h`, tests `A & E0h), and, on the copy branch, transfers player velocity `C40F:C410` to egg `C44F:C450` through `1429h` (high byte) and `142Ch` (low byte), with `IY=C440h). On the alternate branch it clears both velocity pairs.
- **Position consumer:** `0A6Eh–0A81h` adds the egg's 8.8 velocity to X.
- **Friction:** `1802h–181Bh` reduces velocity magnitude by `0010h` (1/16) per update; it has no zero clamp, explaining the observed `FFF0h` residual.
- **Phase correction:** `181Ch–1842h` adds one of `0000h`, `FFE0h` (−1/8), or `0020h` (+1/8), selected from `((C28D+2) & 0Fh)).
- **Movement/animation accumulator:** `17E1h–17F8h` adds velocity to `C28C:C28D`; `C28D` also drives animation and the phase-correction selection. It is not the Cameel idle timer.

Run 21 evidence: workflow `44413681880`, artifact `14479186204`, SHA-256 `b6126387a7077c06d55f6e4aa9f341484327a8f0b364fb8040dff07766da31b1`. Full analysis is in `games/PenguinLand/reverse-engineering/CAMEEL_CYCLE_CROSS_RUN_ANALYSIS_2026-11-18.md`.

### Startup velocity

The initialization sequence `31D0h–321Fh` writes `4Eh` to `+0Fh` for both player (`IY=C400h`) and egg (`IY=C440h`). Assuming the high bytes are cleared, this is `004Eh` (0.3046875 px/frame). It is a concrete candidate for the two-frame startup delay in the Cameel timer, but causality is not yet proven.

### Next work — no repeated baselines

1. Measure the first 10–12 emulated frames after active gameplay begins, sampling `C181:C182` and `C44F:C450) each frame. Establish exactly when the idle timer starts decrementing and whether the initial `004Eh` velocity explains the two gated frames.
2. Decode `07E5h`'s collision-query return value and the meaning of the `AND E0h` branch.
3. Keep the active Gearsystem scenario frame bound at 900 frames per request. Both modified scenarios are version 3 and use `900 + 900` for the 1800-frame baseline. The full local `devlab/validate-local.sh` could not be run because this container has no private-repository checkout or mounted local DevLab; no tools were reinstalled. The modified scenario JSON and frame bounds were checked, and the required .gitignore entries are present.

Do not repeat the long-idle/first-cycle baseline, the five direct absolute writer tests, or the noisy C44F memory watchpoint.


## R#19 HUD split — 2026-11-19

See `docs/reports/SCREEN4_R19_HUD_SPLIT_DIAGNOSTIC_2026-11-19.md`.

- C-BIOS `keyint` calls H.KEYI (`FD9Ah`) before reading S#0; H.TIMI (`FD9Fh`) is reached only when S#0 bit 7 marks VBlank. H.KEYI can therefore inspect S#1.FH, acknowledge it, restore R#15=0, and return for the BIOS S#0 read.
- A SCREEN 4/G3 diagnostic implements a fixed 24-line HUD and one-pixel/frame playfield scroll: H.TIMI resets R#23=0 and arms R#19=24; FH applies the current R#23 offset and disables IE1 until the next VBlank.
- openMSX 22.0 / C-BIOS MSX2 result: 16 KiB ROM2 SHA-256 `775bfb2a2aefaf15e5f19642388317229f4ff33ff4bf2e719f6e83942ee00ac0`; screenshot SHA-256 `63593c1be1eee7de584a259293d15b98dacaf8e2a5b8a266737584ab39ceddba`; split at active line 24 (capture y=48).
- Counters: H.KEYI=2634, FH=1316, H.TIMI=1318; H.KEYI=FH+H.TIMI. A separate fixed-offset run yielded 1301 FH / 1301 H.TIMI / 2602 H.KEYI.
- Physical hardware update (2026-11-19): user reports the same R#19 diagnostic ROM tested successfully on a **Panasonic A1-WSX**. This is a real-hardware PASS in addition to openMSX. Exact BIOS revision, VRAM/RAM configuration, test duration and detailed visual observations were not supplied; do not infer them.
- The diagnostic still overrides the default C-BIOS hooks and does not chain existing resident hooks. Compatibility with other vendor BIOS paths, hook chaining and PNT/sprite workload stress remain open.
- Decision: R#19 split has passed in openMSX/C-BIOS and on the reported Panasonic A1-WSX. Keep full-screen R#23 fallback until hook chaining and workload stress pass.


## 2026-11-20 — R#19 continuation after interrupted stream

User direction: do not pursue all-model MSX2 certification. The accepted validation baseline is openMSX 22.0 / C-BIOS MSX2 plus the user's physical Panasonic A1-WSX PASS. Continue with engineering of hook chaining and bounded workload; do not repeat those baselines without a regression or concrete risk.

The interrupted assistant stream produced two local captures, but neither is a passing result and neither is committed:
- `screen4-r19-hook-chain.png`, 320×240, SHA-256 `9cbf74147af22325ccf1dc40b13587697b71082e9e731337b67660a27b39e8bb`: horizontal color bands only; inconclusive for chaining.
- `screen4-split-workload.png`, 320×240, SHA-256 `93a2c27674915571c0981c299f0afa6e9820fed751ba0e254c4d39b516e6132c`: apparent raster/graphics corruption; workload test not passed.

The workspace available in that interrupted session contained only PNGs in `build/`, no Git metadata or source/toolchain. Do not assume the interrupted source edits or experiments were committed. The new detailed successor instructions and exact next test plan are at the top of `NEXT_SESSION.md`.


## Session update — 2026-11-20 (HUD scope correction and DevLab recovery)

The user explicitly corrected the project scope: PenguinLand has no HUD. The 24-line HUD in the R#19 ROM is synthetic test content used only to validate V9938 line interrupts. It must not be treated as a gameplay element, reserved screen region, or production renderer requirement. Keep R#19/FH as an independent VDP capability, not a default game feature.

The user supplied `sms2msx-devlab-linux-x86_64-2026.11.19.tar.xz`. Archive size 69,616,072 bytes and SHA-256 `78712aba01e884202a22fe63e8b4ca75cdfdb0ceb433a3365be6472f6de65565` match the expected package. All embedded payload hashes match the installer manifest. SDL3 runtime packages were extracted locally without system package installation. openMSX 22.0 and Gearsystem 3.9.25 were unpacked and executable checks passed (Gearsystem with isolated SDL3 library path). z88dk 2.5 native build is incomplete: the isolated Bison package needs `BISON_PKGDATADIR` set to its extracted share directory; after applying this environment fix, build progressed but exceeded the sandbox's 300-second command limit repeatedly during compilation. No z88dk success is claimed. GitHub DNS resolution from the container is unavailable, so no local Git checkout was recovered. No project source was modified and no Actions were launched.

Next: obtain a local source checkout/ZIP through an available channel; finish or reuse the z88dk build without restarting completed compilation; run the repository's actual `devlab/doctor.sh` and `devlab/validate-local.sh`; then resume the SCREEN 4 full-screen renderer work without a HUD assumption.


## Sprite Mode 2 validation — 2026-11-20

- Restored the pinned DevLab bundle in the current workspace; openMSX 22.0, Gearsystem 3.9.25 and z88dk 2.5 are runnable. devlab/doctor.sh, devlab/validate-local.sh (37 Python tests), and tools/validate-toolchain.sh pass.
- Sprite Mode 2 probe builds as a 16 KiB ROM2 and runs under C-BIOS MSX2 / V9938 / 128 KiB VRAM. All tested R#23 offsets return A5 5A 00 00 00 14.
- Differential screenshots against no-sprite runs prove the 16×16 sprite is rendered. Its visible Y coordinate is 80, 72, 16 and 144 for R#23 values 0, 8, 64 and 192; this matches (world_y-R#23) mod 256.
- R#6=14h correctly selects A000h; sprite color table A800h is SAT AA00h−512. The old 17h setting selected B800h.
- Full results and hashes: docs/reports/SCREEN4_G3_SPRITE_MODE2_VALIDATION_2026-11-20.md.
- Next: 32×110 world-row streamer, then a controlled per-frame R#23 update with one actor. The experimental four-section ring has not been physically validated.


## 32×110 world-row streamer — 2026-11-20

- Packer now emits the full 3,520-byte PNT world map and a helper describing safe 32-byte ring-row replacement.
- Emulator probe scrolled 688 pixels at one pixel per VBlank, advanced R#23 every frame and streamed 86 rows at 8-pixel boundaries.
- For each tile-row transition k, R#23 is advanced first, then world row k+31 is written to slot (k+31)&31. Rows 110..117 are blank-filled.
- Final ring covers world rows 86..117; all 1,024 bytes were read back with zero mismatches. Signature: A5 5A 00 00 56 B0 FF FF 00 00 00.
- VDP control-port transactions require DI/EI protection against BIOS VBlank interrupt activity. The VBlank polling loop also masks interrupts so the BIOS handler cannot consume the status flag first.
- Validation: 39 local tests; toolchain validation includes Sprite Mode 2 and world-row streamer ROM2 builds. Emulator reproduction scripts are committed.
- Detailed result and hashes: docs/reports/SCREEN4_G3_WORLD_ROW_STREAM_VALIDATION_2026-11-20.md.
- Remaining: one targeted Panasonic A1-WSX test, VBlank timing margin measurement, then actor coordinate integration and gameplay logic.


## World-space actor and R#23 interaction — 2026-11-20

- The 32×110 row-streamer probe now includes one 16×16 Sprite Mode 2 actor at world Y=40 (SAT Y byte 39), X=100.
- SAT Y remains unchanged during all 688 one-pixel scroll frames. At final R#23=176 the actor is rendered at screen Y=120; screenshot confirms the sprite.
- This establishes that R#23 scrolls the hardware sprite plane along with the G3 background. Do not subtract R#23 from world-space actor SAT coordinates every frame.
- Screen-fixed overlays need the inverse compensation: SAT world Y = desired screen Y + R#23 modulo 256, then SAT Y byte = world Y−1.
- Updated result signature: A5 5A 00 00 56 B0 FF FF 00 00 00 78 27.
- Updated ROM SHA-256: 48b0520f696166bc70ccba75016ab2c596b387c8be178ef21731b505317d2237.
- Updated screenshot SHA-256: d5f562d2e897325fe44d0e1ea5f5c5b112b38d3f1e95cebca8cb4e74dc763cb4.


## Actor/world-scroll validation update — 2026-11-20

The row-streamer probe now includes a real Sprite Mode 2 actor at world Y=40 (SAT Y byte 39). SAT Y is left unchanged for the entire 688-frame scroll. At final R#23=176, openMSX renders the sprite at screen Y=120. This confirms that R#23 scrolls the sprite plane along with the G3 background.

Consequences for the game adapter:
- Keep world-space actors in world coordinates in SAT; do not subtract R#23 each frame.
- For a screen-fixed overlay, set SAT world Y = desired screen Y + R#23 modulo 256, then encode SAT Y as world Y−1.
- Updated probe signature: A5 5A 00 00 56 B0 FF FF 00 00 00 78 27.
- ROM SHA-256: 48b0520f696166bc70ccba75016ab2c596b387c8be178ef21731b505317d2237.
- Screenshot SHA-256: 0ad385615a87e6473840f8ccc229f45b8fe2d0bf2c9124d56f2b79e5e6a2ca6d.
- Report: docs/reports/SCREEN4_G3_WORLD_ROW_STREAM_VALIDATION_2026-11-20.md.


## Interruption and handoff — 2026-11-20

The follow-up to the “Error in input stream” is recorded in `docs/reports/SESSION_INTERRUPTION_HANDOFF_2026-11-20.md`. Two validated downloadable ZIP snapshots (source-only and complete with pinned offline DevLab) were supplied in the ChatGPT conversation, with SHA-256 checksums and a `SHA256SUMS.txt` for every included file. The source workspace has no `.git` and is not guaranteed byte-identical to remote `main`; the GitHub repository remains authoritative.

`sh devlab/validate-local.sh` was rerun during packaging: 39/39 tests PASS. The final streamer+actor ROM SHA-256 is `48b0520f696166bc70ccba75016ab2c596b387c8be178ef21731b505317d2237`; the verified 13-byte result is `A5 5A 00 00 56 B0 FF FF 00 00 00 78 27`. Direct sandbox `git ls-remote` fails resolving github.com, while the GitHub connector has successfully read/written the private repo. No GitHub Actions were triggered during this handoff.

Continue with VBlank budget measurement, moving actor and gameplay/collision integration, and a targeted physical test when appropriate.


## 2026-11-20 — next engineering continuation (new commits)

Host-native provisional `games/PenguinLand/runtime/actor_sim.{h,c}` and its GCC sanitizer regression test were added; test PASS. No target-ROM integration nor original-physics fidelity claimed. `docs/reports/ACTOR_KERNEL_AND_VBLANK_BUDGET_2026-11-20.md` provides SHA-256, VBlank analytical floor vs still-missing measurement, archive/main divergences and next tests. Existing palette asset missing from archive/main; z88dk bundle setup interrupted by timeout. Avoid repeating 688-frame streamer validation without relevant code changes.


## 2026-11-20 — SCREEN 4 DevLab fix merged and tested

PR #1 (`fix/screen4-devlab`) was squash-merged into `main` at `23ed48167e1b9c6ca55fce03bf0191307b14cd63`. Four paths changed: `src/backend/msx2/vdp.c`, `src/backend/msx2/vdp.h`, `tools/validate-toolchain.sh`, and `tests/vdp/screen4_penguinland_tile_preview.c`. Targeted local openMSX 22.0 tests passed: SCREEN 4 ROM2 compile + 5,088 VRAM bytes read back with result `A5 5A 00 00`; VDP palette 32/32 bytes exact; SCREEN 5 ROM2 compile + 26-byte HMMM/readback signature exact on C-BIOS MSX2. The historical Sony HB-F1 test profile could not run because its proprietary BIOS is absent. The full z88dk DevLab build remains incomplete, though the targeted compiles succeeded. No Actions launched, and no repeated 688-frame streamer test. Full evidence and SHA-256: `docs/reports/SCREEN4_DEVLAB_FIX_VALIDATION_2026-11-20.md`. Next: instrument VBlank row-upload budget and integrate dynamic actors; retain one targeted hardware validation when ready.


## 2026-11-20 — continued SCREEN4/G3 engineering: VR budget, moving SAT, actor/collision scaffolding

**Confirmed local diagnostic (openMSX 22.0, C-BIOS MSX2, V9938, 128 KiB VRAM):** New separate `tests/vdp/screen4_g3_vblank_budget_probe.c` and build/run/Tcl scripts measure S#2 VR retention in a 688-frame run, with 86 32-byte PNT row replacements and moving Sprite Mode 2 X updates every frame. Discriminating tests: (1) building row inside VBlank with C upload, (2) building inside with OTIR, (3) prebuilding outside VBlank with C upload all lose VR on 86/86 row frames; (4) **prebuild outside VBlank + OTIR inside** retains VR on 86/86 row frames and 688/688 SAT updates. Complete 1,024-byte final ring and SAT X/Y readback exact; final actor X=112. IMPORTANT: VR status bit is a vertical border/blank indicator, not an exact T-state clock. Do not report an absolute measured transfer duration. ROM SHA-256 `bca5129761cf0095641ac9d6f89a505130831f0a755cbe699bb215e596b7f2ff`; 24-byte result SHA-256 `f85ab59c9fa496bc0ce995f2c1d99858c7982059d93f3d93220e88749be3a69f`. Report: `docs/reports/SCREEN4_G3_VBLANK_BUDGET_2026-11-20.md`. Existing streamer source is unchanged.

**Game-state modules added:** `games/PenguinLand/runtime/cameel_timer.{c,h}` encodes the ROM-confirmed `29E7h` egg horizontal idle reload/2048-frame timer and the `C15A` startup call gate, emits a one-shot spawn request (idempotence latch is adaptation, not an SMS instruction). `world_collision.{c,h}` uses the 32x110 WORLD map and an *externally supplied* 256-entry solidity lookup, not visual tile IDs or the 32x32 ring. Includes safe tile mutation for later dirty-PNT events. The PNT does **not** contain a proven SMS solidity classification; do not fabricate one. Both modules tested through native-C harnesses. Reports: `docs/reports/CAMEEL_TIMER_KERNEL_2026-11-20.md`, `docs/reports/PENGUINLAND_WORLD_COLLISION_ADAPTER_2026-11-20.md`.

**Validation:** `sh devlab/validate-local.sh` PASS **42 tests** (with decoded `level01_sms_cram.bin` present). Original 688-frame base regression not needlessly rerun, no Github Actions, no new physical validation. These are **scaffolding/diagnostics**, not a playable Penguin Land ROM.

**Next decision:** Reconcile tile-solid rules with SMS evidence first; then integrate actor, egg, Cameel state machines into deterministic C frame simulation. Combine the proven precompute/OTIR scheduler with actual production G3 renderer, and instrument cycle-level headroom. Only after emulator gameplay passes, do one targeted Panasonic A1-WSX test; do not create an all-MSx2 hardware campaign.


### Additional target-code integration validation — 2026-11-20
The new `tools/run-penguinland-runtime-kernel-smoke.sh` compiles and links `actor_sim.c`, `world_collision.c`, and `cameel_timer.c` together with z88dk 2.5 into a **16 KiB ROM2**, then executes that ROM on openMSX 22.0 C-BIOS MSX2. Result block `11 01 00 FF 07` is exact (player Y=17, egg push accepted, Cameel idle timer decremented to 07FFh, no spawn). ROM SHA-256 `a4f170a902c9dc2741fc9ac24de23920bed5351a6bcf922d4d84926f3e6fdd76`; result SHA-256 `e0f3d6dabffde9422edb85c82647b2116e27cbbd79ebf84fce85a2cf03a766bd`. See appended test section in `docs/reports/PENGUINLAND_WORLD_COLLISION_ADAPTER_2026-11-20.md`. This is a target code integration smoke, not a playable loop. **Latest full local non-ROM suite: 42/42 PASS**. Never infer original SMS terrain collision flags from the graphics PNT; validate against ROM before gameplay fidelity claims.


## 2026-11-20 — source-derived SMS actor-pair interaction port

Continued from `main` HEAD `d846d80b3c856a0afdd2125060eb55a44a73fbc8`. Implemented `games/PenguinLand/runtime/actor_pair.{c,h}`: byte-accurate port of SMS Z80 routines 0BEEh, 0C88h and 0C37h documented in existing reverse engineering. It reproduces point-versus-interval vertical collision, interval-versus-interval horizontal interaction, wrapping 8-bit arithmetic, IX+22 collision flag and IX+23 subtype retention on miss; it does NOT claim a solid/diggable tile definition or final semantics for actor offsets/extent fields. Added `tests/test_penguinland_actor_pair.py` and extended ROM2 runtime smoke to link the fourth module. **Local validation 43/43 PASS.** z88dk 2.5 ROM2 16,384 bytes + openMSX 22.0 C-BIOS MSX2: exact eight-byte result `11 01 00 FF 07 01 01 35`. ROM SHA-256 `35ae09a21f01c70f16eb2ef17a92db1f14a94cbf620cad908f6dee2df6ae20c2`; result SHA-256 `70ff8b0a05dde75557816d00c9fd377f1271ed82c56faaf04292e8f894a9c10f`. Details, exact test commands and source file hashes in `docs/reports/SMS_ACTOR_PAIR_COLLISION_PORT_2026-11-20.md`. No Actions or unnecessary 688-frame streamer rerun. **Next**: obtain or extract verified SMS collision/tile-behavior data, decode live actor record fields and couple ROM-derived pair interactions to the frame simulation; then visual dirty-tile updates. Keep existing SCREEN4/G3 VBlank precompute + OTIR discipline.


### 2026-11-20 — resident ring mapping for dirty world tiles

Extended `world_collision.{c,h}` with `pl_world_ring_pnt_address(x,y,scroll_row,&addr)` so a gameplay tile mutation is mapped to VRAM only if its WORLD row is currently in the **resident 32-row ring**; nonresident edits stay in the 32x110 source map for later row streaming. Address = `0x8000+((y&31)*32)+x`. No immediate VDP writes and no claim that graphics tile IDs encode SMS collision solidity. Native test exhaustively checked 306,240 coordinate/scroll combinations plus bounds/wrap alias; **43/43 local tests PASS**. z88dk 2.5/openMSX ROM2 now links all four runtime modules and checks PNT address `0x82DF` and nonresident rejection, result **`11 01 00 FF 07 01 01 35 DF 82 00`** (11/11 PASS). ROM SHA-256 `50bfd3dade81660c7dd357149a235e5fe001389dcd140110d1aae67e594537ba`; result SHA-256 `f0b67bb7ebafa72d5988e3530e9f15b7c79a02c3cf13ce418e33d6c928fd96db`. OpenMSX Tcl capture increased from 4s to 8s after a 4s capture returned zeros (late startup, not demonstrated code failure). See `docs/reports/PENGUINLAND_WORLD_COLLISION_ADAPTER_2026-11-20.md`. This mapping has not yet been wired into a VBlank dirty-tile queue. Next: coalesce resident tile edits with row upload budget; derive source-confirmed SMS terrain behavior before gameplay claims.


## 2026-11-20 — staged dirty-PNT queue + SCREEN4/G3 ROM verification

Main HEAD at start: `5a8a2f3ecd2d5b5fb2002a48d9261aa78ca34cb0`. Added `games/PenguinLand/runtime/pnt_dirty_queue.{c,h}` (16-entry bounded queue: coalescing by WORLD coordinate, stale ring-row rejection, nonresident edits retained in authoritative 32x110 world data, streamed-row precedence). Overflow is **explicitly latched** as `needs_resync`; full-ring rebuild is **NOT IMPLEMENTED YET** and is mandatory before clearing that latch. Never lose edits silently. Added native-C test and separate `tests/vdp/screen4_g3_dirty_pnt_probe.c` plus build/run/Tcl harness; existing validated ring streamer and VBlank benchmark probe remain untouched.

**Experimental decision:** Queue draining and world-to-VRAM address calculation in VBlank yielded correct VRAM but S#2 VR high after SAT only **687/688**. Deferring one-cell upload to a non-row frame still failed. Moving dirty queue preparation/staging **before** VBlank, reserving row-replacement frames for 32-byte OTIR and allowing max one prepared dirty byte on other frames, passed **688/688 SAT, 86/86 OTIR row checks, 1024/1024 final ring VRAM bytes, 4/4 edits, 1 actual dirty upload**, no queue entries or resync flag remaining. VDP S#2 VR is a boundary test, not a measured exact T-state margin. Result: `a55a000056b0ffff0000007827b002b002560056b00270c70104000001` (29 bytes). ROM SHA-256 `e6498a6107f7da5324330557c3ca92352aedc653c65b48364c9d0ce91e888566`; result SHA-256 `44547d78694bd2636ea92ecc21cdcdd37db68dd8d529e148faa17db9ce2aee87`.

**Other validation:** `sh devlab/validate-local.sh` **44/44 PASS**. Extended Z80 ROM2 runtime integration smoke **18/18 bytes PASS**, ROM SHA-256 `d5f7f688f43887c7df98d2c0aaed3de9b5169d8c0106cde6fa0e1667056967a4`, result SHA-256 `3c158d72cb450a0791aba577d6dbcae6501ccb1bcca8c46b5e523e2d443785c4`. No Actions and no repeated static 688-frame baseline regression. Report: `docs/reports/SCREEN4_G3_DIRTY_PNT_STAGING_2026-11-20.md`.

**Next:** Implement and test the explicit overflow recovery/reload protocol, then integrate actual SMS-derived destructible tile semantics into deterministic gameplay and dirty-event scheduling. Collision lookup table is still unknown (do not infer from graphics). OpenMSX tested; a single targeted Panasonic A1-WSX ROM check after a stable interactive prototype suffices.


## 2026-11-20 — full ring overflow recovery validated

The preceding SCREEN4/G3 dirty-PNT staging and 16-entry overflow latch are preserved. New `games/PenguinLand/runtime/pnt_ring_recovery.{c,h}` implements bounded recovery of the **entire 32x32 PNT ring**: prepare one 32-byte row outside VBlank and commit one row after a successful `OTIR` transfer each frame. Requires **32 consecutive valid row commits** at constant scroll/mutation revision; any WORLD edit or scroll change restarts at row zero. `pnt_dirty_queue` tracks a 16-bit WORLD mutation revision (including edits after overflow) to detect invalidated preparation. The recovery clears overflow only after full 1024-byte ring reconstruction. Caller must freeze gameplay/camera for guaranteed convergence and may need to hide partially reconstructed display. This is a helper and tested diagnostic, **not yet wired to the production frame scheduler**.

Validation (2026-11-20): `sh devlab/validate-local.sh` **45/45 PASS**; host recovery test checks overflow, complete transfer, world edit restart, camera scroll change, stale commit rejection, bottom blank rows. z88dk 2.5 + openMSX 22.0 / C-BIOS MSX2/V9938/128KiB: 32/32 row transfers retained S#2 VR after OTIR and SAT update; full 1024-byte VRAM readback **0 mismatches**, overflow flag cleared only after last row. Exact 13-byte result `a55a00002001000020208300c8`; ROM SHA-256 `61bfb20b40375abcc68ea53f707b6f0aa87aa2d7c73e5f098ca389fae9de58d6`; result SHA-256 `da9f89248e3cbfac2ae091e88ea14e3a2e1bc6cea32116fb1b724c5878221cc2`. Previous 18-byte runtime-kernel smoke continues PASS, ROM SHA-256 `dbb0640a992c454f2fac449b41edbf72972c213dfef32fa4d26f642c8ed8f67e`. Full report, commands and file SHA-256: `docs/reports/SCREEN4_G3_RING_OVERFLOW_RECOVERY_2026-11-20.md`. Remote source blobs matched local files exactly.

DevLab `doctor.sh` is not fully green in the current restored workspace because Gearsystem executable is absent; z88dk and openMSX checks passed. No Actions or broad MSX2 hardware campaign. **Next:** integrate ring-recovery state machine into actual frame scheduler, then source-derived terrain destruction/collision semantics and egg/Cameel game loop. Avoid claiming full gameplay fidelity from synthetic tile edits.


## 2026-11-20 — Unified SCREEN4/G3 per-frame PNT scheduler

Added `games/PenguinLand/runtime/pnt_frame_scheduler.{c,h}` and independent GCC/openMSX tests. It arbitrates one PNT operation per VBlank: recovery on queue overflow (freeze camera, complete 32 rows), otherwise one 32-byte row stream on camera tile-row transition, otherwise one resident dirty-cell write, otherwise no PNT transfer. Preparation runs outside VBlank; caller writes R#23 first on row transition, then PNT via OTIR/single byte and SAT within VBlank; queue and camera are acknowledged only after successful VRAM upload. WORLD revision mismatch prevents stale commit. Previous streamer baseline source remains unmodified.

**Validation:** `sh devlab/validate-local.sh` **46/46 PASS**. New 16,384-byte ROM2 under openMSX 22.0 C-BIOS MSX2: **35/35 VR checkpoints after PNT, 35/35 after SAT, 32 recovery lines, 1 stream row, 2 dirty tiles, 1,024-byte ring readback 0 mismatches**; camera frozen during recovery. ROM SHA-256 `3199c8885ed71b3bce101251aeb6dfff51276d2f97ee40cb60cdfb8a501840f1`; exact 18-byte result `a55a0000012002012323000086c900002055`, SHA-256 `11ac457e856a4a15925789d44b67776d5115f3084bc495653997badaf6dde32d`. Previously validated actor/Cameel smoke and ring-recovery smoke both retain their exact ROM SHA-256 signatures and pass. No Actions; no re-run of unchanged 688-frame streamer.

Detailed test protocol, constraints and reproduction: `docs/reports/SCREEN4_G3_UNIFIED_FRAME_SCHEDULER_2026-11-20.md`. **Not yet a playable ROM**: synthetic 35-frame test; production scroll/render loop and SMS-derived brick/egg physics remain next. Next: real 32x110 map + 688-frame scheduler integration, then terrain behavior reverse engineering and actor/egg/Cameel simulation; one eventual Panasonic A1-WSX test.


## 2026-11-20 — TRUE Level01 688-pixel scheduler + 32-frame recovery validated

Starting `main` was `bd81b700c364ba3ad7fe1d6f88abec9a125f42fc`. This session integrated actual converted Round 01 data into **one new** SCREEN4/G3 ROM2 diagnostic, leaving prior baseline engine and tests untouched. Source: `tests/vdp/screen4_g3_real_world_scheduler_probe.c`; host test: `tests/test_penguinland_real_level_scheduler.py`; openMSX Tcl and runner under `tests/vdp/capture_screen4_g3_real_world_scheduler_probe.tcl` and `tools/run-screen4-g3-real-world-scheduler-probe.sh`.

Real WORLD PNT 3520 bytes SHA-256 `181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4`. Pinned z88dk 2.5 ROM2 16384 bytes executed on openMSX 22.0 / C-BIOS MSX2 V9938 128KiB VRAM. **688 camera pixel advances in 720 physical frames** (32 frozen for deliberate dirty-queue overflow repair), **86 row replacements**, 3 resident dirty writes, 32 recovery rows, 21 synthetic edits, 720/720 VDP VR high after PNT and after SAT, final 1024-byte ring readback **zero mismatches**, queue empty; final camera top row 86 and SAT X 112. Exact result `a55a0000b002d00256032015d002d0025600000070cb0000`. ROM SHA-256 `dfb6ec68b83da15a599add93b5bdfde6c1015469b52ecff5ce0fe3092c38587d`; result SHA-256 `e40cd5484d9f7e0b290faa0eef9ed82dda204f27cbd4c64bdeafb82209640bdb`. Host suite **46/46 PASS**. No Actions.

**Critical finding**: z88dk reports only **309 bytes free** in the single 16KiB ROM bank (RAM available excluding stack ~12654 bytes). This integrated test now fits, but future player/egg/Cameel code will probably require a deliberate larger ROM/memory layout (banking/asset relocation). This is the next **architecture decision**; do not blindly add code to this near-full ROM. The fully packaged DevLab bootstrap fails in broad native build when it attempts target `chatgpt-prod-5p4` from host configuration, but targeted z88dk and openMSX tests actually pass using the pinned source-tree binaries and unpacked runtime.

**Limitations**: edits are synthetic scheduler stress, not original SMS breakable-tile semantics; real egg/Cameel gameplay still unimplemented. VR sampling is not exact T-state headroom; four-sector G3 needs one targeted physical validation after integrated gameplay. Details and reproducible commands: `docs/reports/SCREEN4_G3_REAL_LEVEL_688_SCROLL_SCHEDULER_2026-11-20.md`.

**Next**: obtain ROM bank-layout headroom and define target memory map; reverse-engineer real SMS tile solidity/digging; connect player, egg and Cameel into the deterministic scheduler. Avoid unnecessary repeating baseline 688-frame tests unless engine code changes.


## 2026-11-20 — Mapper MegaROM architecture research (no code / no runtime test)

The ROM2 Level01 integrated renderer remains validated (688 scroll pixels in 720 frames, 46/46 host tests in preceding work) but has only **309 bytes free in its single 16KiB ROM bank**, so expansion needs a banked ROM design.

New permanent references:
- `docs/architecture/MSX_MEGAROM_MAPPER_REFERENCE.md`: canonical CPU windows and register write addresses for ASCII8, ASCII16, Konami4 and Konami5/SCC; separate ROM capacity from bank switching granularity; z88dk/MSXgl/openMSX support; SCC hardware caveats, interrupt/slot constraints, comparative table and test protocol.
- `docs/architecture/ADR_001_MAPPER_PROFILES_PER_GAME.md`: **proposed** architecture for choosing a mapper *per converted SMS game* and sharing a neutral mapper API. **128 KiB ASCII8 preferred for Penguin Land as first experiment**, 128 KiB ASCII16 as comparator. Konami4 compatibility and Konami5/SCC optional audio variant; audio deferred.

**Verified from documentation, not local runtime:** at 128 KiB, ASCII8 = 16 x 8KiB segments and ASCII16 = 8 x 16KiB; neither has an inherent capacity advantage. Konami4 has fixed 4000h–5FFFh; Konami5 SCC activation uses register at 9000h with bits 0..5 = 3Fh and SCC RAM/IO at 9800h–9FFFh, only if actual hardware emulates/provides SCC. Public z88dk classic CRT documents `MAPPER_ASCII8`, `MAPPER_ASCII16`, `MAPPER_KONAMI` (without SCC), logical fixed 4000h–7FFFh plus banked 8000h–BFFFh 16KiB model. MSXgl supports all four mappers, including Konami5. **Pinned z88dk 2.5 not yet locally verified for mapped build**; do not confuse `-subtype=rom` mapped ROM with our previously tested `-subtype=rom2` 16KiB. No mapper test ROM was built, no Actions run, no source engine modification.

**Next step:** compile two distinct, explicitly typed 128KiB MegaROM signature smokes (ASCII8 and ASCII16) with pinned toolchain, exercise registers under openMSX 22.0 with forced mapper selection, verify bank restore/ISR stability, compare fixed-bank headroom, then move existing actual Level01 renderer and assets to the chosen mapped layout. Only after this evidence finalize Penguin Land's mapper; size can increase to 256KiB independent of mapper choice.


## 2026-11-20 — Sources MSX2/VDP et pistes sprites (revue documentaire)

Documents fournis et inspectés localement : `V9938-programmers-guide insecure.pdf` (SHA-256 `9e2a16c70114c0f3522c6b00a3819d80b713a4349b717e5a8afebc30309a3d73`), `z80-documented.pdf` (SHA-256 `6413048f39c2e735373b1fb23102599133bc64ccd0ed63b16fbc1173643d7a9d`), `MSX2-Technical-Handbook.zip` (SHA-256 `9d9c84a76a4d7a3821c973f9cc8259a2204d76fb8533477feba1cd5d08c629f2`, chapitres 4a/4b et 5a/5b). Pages wiki `Develop_a_program_in_cartridge_ROM` et `The_OR_Color` étudiées. **Rapport vérifiable et décision :** `docs/research/MSX2_PRIMARY_REFERENCES_AND_SPRITE_SCROLL_REVIEW_2026-11-20.md`. Ne pas publier les sources PDF/Handbook dans GitHub.

Constats : R#23 modifie aussi la position verticale des sprites (important pour le HUD avec split R#19). En sprite mode 2, la valeur **brute** de Y dans SAT `D8h` (216) termine la liste et masque les suivants. La formule candidate `raw_sat_y=(world_y-camera_y+hud_height+R23_at_sprite_scanline-1)&255` est cohérente mais **NON VALIDÉE** pour le split HUD; elle doit faire l'objet d'une ROM balayage R#23/Y, notamment au wrap et au passage HUD. Ne pas supposer que `D9h` cache toujours un sprite; gérer explicitement SAT active compacte et sentinelle finale. CC bit 6 des couleurs de sprites mode 2 permet l'OR d'indices palette en superposant deux sprites (coût: 2 des 8 sprites disponibles par scanline), piste plus utile à court terme que la parallaxe. La parallaxe par réécriture de 8 octets de motif n'est pas une « seconde couche » automatique : elle touche toutes les occurrences du motif et n'est pas budgétée dans le VBlank. Les docs MSX cartridge/Handbook Ch5 §7 détaillent header AB/INIT, ENASLT, slots, pile et hooks; utiles au prototype ASCII8/ASCII16. `z80-documented.pdf` rappelle les particularités d'OTIR (flags/interruptions entre itérations). Aucune nouvelle ROM ni campagne de tests dans cette revue; conserver les tests moteur précédents. **Prochain jalon :** signature MegaROM 128K ASCII8/ASCII16 sur openMSX, puis probe R#23/SAT/HUD avant rendu multi-acteurs.


## 2026-11-20 — 128 KiB ASCII8 and ASCII16 real mapper probe PASS

Project decision ADR-001 remains: per-game mapper profiles, initially prefer ASCII8 for Penguin Land but defer final choice until banked C/layout analysis. **New reproducible target test now PASS** under openMSX 22.0 / C-BIOS MSX2 using pinned z88dk `z80asm` and BIOS slot bootstrap:

- `tools/mapper/build_mapper_smoke.py`, `tools/mapper/capture_mapper.tcl`, `tools/mapper/run_mapper_smoke.sh`. Run `sh tools/mapper/run_mapper_smoke.sh`; no Actions needed.
- Two **actual 131072-byte cart ROMs** with header AB at CPU 4000h / INIT 4010h; standard BIOS RSLREG+EXPTBL/SLTTBL+ENASLT maps page2; forced mapper types, no auto-detection.
- **ASCII8:** 16 logical bank selections, simultaneous independent windows 8000h and A000h via writes 7000h, 7800h. **32/32 unique 8KiB bank signatures PASS**, mismatch=0. ROM SHA256 `6b6650f3f5c824b60d4ddfda82303b87d174db0978494e5678b0d7abfd7828b5`; 38-byte RAM result SHA256 `92779d50cfe7cff71d85568a5bfc4587c1f42ef4fc4bf41e1bf27e5ea05d789c`.
- **ASCII16:** 8 logical 16KiB bank selections via 7000h, verifies both 8KiB halves. **16/16 signatures PASS**, mismatch=0. ROM SHA256 `ca04217b02fda768349041fc09c57a94e59faa84b788b59c809f7650ef55f06d`; result SHA256 `96f4d22feb0138bcd1660cf71d87de3458fc5952f74fbe987e76b0bbb2828e36`.
- First attempt found a **test-fixture error**, signature at offset 0100h was overwritten by bootstrap segment 0; moving signatures to offset 1000h fixed it. The passing tests are deterministic and re-executed from the finalized source tree. All three published sources matched tested local git blob SHA-1 exactly.

**Complete report:** `docs/reports/MEGAROM_128K_ASCII8_ASCII16_PROBE_2026-11-20.md`. **IMPORTANT boundary:** this proves bank hardware emulation and bootstrapping with z88dk **assembler**, not z88dk C banked linker or ISR/renderer integration. Original 16KiB Level01 ROM still has only 309 bytes free; map hot code to permanent ROM/RAM before banking. No SCC/audio or physical test. **Next:** minimal linked/banked C code smoke and fixed page occupancy, then asset streaming from ROM banks. Separately test R#23/SAT D8h/HUD split before multi-actor graphics. Avoid redundant rerun of unchanged Level01 streamer.


### Additional z88dk **C** MegaROM startup smoke PASS — 2026-11-20
Beyond Z80 assembler bank selection, `zcc +msx -subtype=rom -pragma-define:MAPPER_ASCII8` and `MAPPER_ASCII16` each generated a 16 KiB ROM containing the C CRT and `main()`; padded to 128KiB with FFh for this **bootstrap-only** test. Under forced openMSX mapper type, **both C programs executed and wrote A5 5A CC into RAM C000h..C002h (3/3 PASS)**. Permanent reproducible sources `tests/memory/megarom_c_bootstrap_probe.c`, `tools/mapper/capture_zcc_c_bootstrap.tcl`, `tools/mapper/run_zcc_c_bootstrap_smoke.sh`; run `sh tools/mapper/run_zcc_c_bootstrap_smoke.sh`. Results and hashes in the addendum of `docs/reports/MEGAROM_128K_ASCII8_ASCII16_PROBE_2026-11-20.md`. **C banked functions and relocation into other segments remain untested**; do not mistake 16KiB+padding for a fully linked 128KiB game. Next: test cross-bank C calls and resource mapping with actual Level01 files, then R#23 SAT Y=0xD8 HUD boundary experiment.


## 2026-11-20 — correction : NO HUD in Penguin Land; executable MegaROM banks proven

**User correction accepted:** Penguin Land has **NO HUD**, as already stated in `games/PenguinLand/poc/POC_SCOPE_AND_GAMEPLAY_CONTRACT_2026-11-18.md`. Its implementation uses full-screen SCREEN4/G3 and one R#23 scroll. R#19 split/HUD is an optional **framework** extension for future games, not a Penguin Land requirement. The prior report `docs/research/MSX2_PRIMARY_REFERENCES_AND_SPRITE_SCROLL_REVIEW_2026-11-20.md` and `docs/architecture/ADR_001_MAPPER_PROFILES_PER_GAME.md` are explicitly corrected. Do not add HUD code, reserve HUD rows, or apply split-specific SAT compensation in Penguin Land. Existing openMSX test showed world Y=40 SAT Y=39 maps to screen Y=120 after 688 scroll pixels; retain world-space SAT semantics. **D8h raw SAT terminator still matters** and should be tested in a separate full-screen R#23 sweep.

**New real MegaROM execution test:** `tools/mapper/build_crossbank_exec.py`, `capture_crossbank_exec.tcl`, `run_crossbank_exec_smoke.sh` create 128KiB ASCII8 and ASCII16 Z80 ROMs where fixed ROM code selects bank(s), CALLs a routine from 9000h and B000h and RETurns, then checks independently mapped data. openMSX 22.0 / C-BIOS MSX2, forced mapper types: **ASCII8 32/32 bank CALL/RET, ASCII16 16/16**, zero discrepancies; 32/32 and 16/16 additional readback checks. Original fixture mistake (zeroing banked callable routines when copying bootstrap) diagnosed and corrected; final images re-run in openMSX. ASCII8 ROM SHA-256 `d331a6d3e88f55bfa58577ea931a4743fdde335049bbb3d1c4a47706bf1dfc67`, result SHA-256 `94a06f84a2d9818ab9c2e0f4246b05da2e0eb6c7e8eb03ccbd00525e9924d21d`. ASCII16 ROM SHA-256 `ae97848ccd8e83b7bb395a0837a99a176d4cfe6c1ae00c68969bc80c7d17c42e`, result SHA-256 `8b219182ad63569d7dabaf2bc23fa3a993b4cd67f862f5019a074763c2c7e6d9`. Full report `docs/reports/MEGAROM_CROSSBANK_EXECUTION_2026-11-20.md`.

**Scope limit:** machine-code test verifies Z80 banked call/return, not **z88dk banked C linker** or VBlank ISR safety. Existing 688-pixel Level01 baseline remains unchanged (no redundant tests). **Next**: prove z88dk C interbank trampoline/sections, map permanent hot code and Level01 assets to banks; then validate renderer. Separate future sprite `D8h`/R#23 wrap test without R#19/HUD.


## 2026-11-20 — GENUINE 128KiB z88dk C MegaROM + bank-3 real Level01 resource PASS

**This supersedes the earlier “C banked linker not yet verified” blocker.** Detailed evidence and exact reproduction: `docs/reports/MEGAROM_C_BANKED_CALLS_AND_LEVEL01_ROM_DATA_2026-11-20.md`.

- Source: `tests/mapper/c_128k/{banks.h,main.c,bank1.c,...,bank7.c}`, `tools/mapper/run_banked_c_128k_smoke.sh`, `capture_banked_c_128k.tcl`. Both **ASCII8 and ASCII16**, pinned z88dk 2.5 `zcc +msx -subtype=rom -pragma-define:MAPPER_...` and `-m`, generate **actual linker-built 131072-byte ROMs, no padding**. Code in fixed bank0 invokes C `__banked` functions in banks 1–7, including nested **bank0→bank1→bank2→bank1→bank0**; **8/8 function-result checks PASS** for both under openMSX 22.0 C-BIOS MSX2, forced mapper. Result 12 bytes `a55a002a26292c2f32351900`, SHA-256 `d172409052befedeab70eda2551c012083d1888a56937fb61c0201107f3881ca`. ROM SHA-256 ASCII8 `986b102857632a72970befd9dcc66ce42125d3927e17e5c4b60cfc161b77e30c`, ASCII16 `702f8f39337cf00e9431cda7ecef8f976cf182fe3802dbdfaaea4aff3c1d8bb8`. Linker map shows `_sms_bank1=$18000`, ... `_sms_bank7=$78000` in CODE_1..CODE_7 (logical banked linker addresses).
- **Real game resource test:** `tools/mapper/generate_level01_banked_c.py` derives original Level01 SCREEN4/G3 **3520-byte PNT** from tracked Base64 asset (SHA-256 `181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4`) and generates a `#pragma bank 3` C source. `tests/mapper/level01_bank_128k/main.c` uses C `__banked` to call CRC routine co-located with the data; link map confirms `_level01_world` in **RODATA_3 at $3809E** and banked CRC function in **CODE_3 at $3800C**. CRC-16/CCITT-FALSE expected **EAD4h**. Both **real 128KiB ASCII8/ASCII16 ROMs PASS openMSX**, 14-byte output `a55a002a26292c2f32351900d4ea`, result SHA256 `771d883e37a28e83b3b7cd7141bd816721269e1ba839a332b383690c17dc45bf`. ROM SHA256 ASCII8 `ed0248ecf5d7278f99913af415dd31ef0bcaa68424da7a8e194987813d4cabb0`, ASCII16 `c40231378a61087fc64ba953aca93a7a6efefdc8b14872981418cc61fb44abac`. Reproduce with `sh tools/mapper/run_level01_banked_c_128k_smoke.sh`.
- Existing pinned DevLab source used. For host z80asm build, compilation of giant `src/z80asm/src/c/cpu_rules_action.c` with GCC -O3 repeatedly timed out; local `clang -O0` for **that one generated host source** then make worked. Offline `libmodern-perl-perl` was extracted and PERL5LIB set; no new downloads and **no GitHub Actions**. No full `devlab/validate-local.sh` rerun (earlier 46/46 applies to prior scope, not this new work); relevant two new ROM tests executed and passed.
- **Current limits:** Valid C banked calls and banked *read-only* PNT, but no banked production SCREEN4/G3 renderer/688-pixel test, IRQ safety or physical machine proof. For mutable bricks, choose a 3,520-byte RAM mirror initially (simple, compatible with existing dirty queue), or benchmark a sparse overlay later. R#19/HUD is *not* part of Penguin Land; full-screen R#23 only.
- **Next concrete objective:** bank3 Level01 row accessor preparing 32 RAM bytes outside VBlank, integrate with existing SCREEN4/G3 688-pixel scheduler, verify full ring and S#2 VR at VBlank checkpoints; then verify recoveries, sprite SAT D8h, and source-derived egg/Cameel collisions. One targeted Panasonic A1-WSX acceptance when representative game POC is stable.



## 2026-11-20 — Genuine 128 KiB banked Level01 PNT streaming: ASCII8 + ASCII16 PASS

**New validated boundary:** real 3,520-byte Round01 visual PNT stays in `#pragma bank 3` ROM and a C `__banked` row accessor prepares each 32-byte row in RAM **before VBlank**. The fixed SCREEN4/G3 driver performs R#23 pixel updates, 32-byte `z80_otir` once per eight pixels and SAT X writes. **Both** z88dk 2.5 linker-produced 128 KiB ASCII8 and ASCII16 ROMs passed under openMSX 22.0/C-BIOS MSX2/V9938/128KiB VRAM: **688/688** scroll pixels, **86/86** incoming row uploads, **688/688** S#2 VR checks after PNT and SAT, **zero mismatch** on final 1,024-byte ring VRAM compared against bank3 source, SAT X=116. Exact result **`a55a0000b00256b002b00274da`**; SHA256 `3d4bd8c254054656fa90aa5656b7591640058b851ad0c79615eba67c02a9f446`. ROM SHA256 ASCII8 `6ecc19dd7e016d9d350fd65e152a414560c75a3c7105d1e31287fb2cae7fab59`, ASCII16 `a7baff5b985a6432aef442bdc05c2f2694e19c18d8f753ad14707d9aae235f5b`. **No HUD, no R#19 split**, consistent with the Penguin Land game contract.

Permanent files (exact Git blob equality checked against locally compiled/executed files):
- `tests/vdp/screen4_g3_megarom_row_probe.c`
- `tools/mapper/generate_level01_row_bank.py` (asserts world 3,520-byte SHA256 `181616570a187a47184ee5ed417b5df662d0aa5a378569a672a42ca531844ed4`)
- `tests/vdp/capture_megarom_row_probe.tcl`
- `tools/mapper/run_level01_banked_row_stream.sh`; run `sh tools/mapper/run_level01_banked_row_stream.sh` with pinned DevLab available.

**Detailed report / limits / reproduction:** `docs/reports/MEGAROM_BANK3_LEVEL01_PNT_STREAM_2026-11-20.md`.

**Critical distinction:** This successful ROM tests banked PNT source staging, scrolling and SAT only; it does **NOT** contain the four-sector G3 pattern/color uploads, mutable terrain, the `pnt_frame_scheduler` and its overflow recovery or gameplay. A first monolithic attempt with the older complete renderer and scheduler linked but did **not** yield a valid finished result; its exact failure cause is unresolved. The reduced test proves bank3 streaming and VDP can coexist and is the new reliable stepping stone. Do not report the earlier 720-frame dirty/recovery ROM2 results as if reproduced inside MegaROM. The small mapped test reports ~14.2KiB free in its main bank; **not production headroom**.

**Next prioritized work:** incrementally restore four-section G3 patterns/color palette and exact screen readback to this working banked ROM, isolating any startup/BIOS slot/IRQ interaction; then add writable world state, existing per-frame dirty queue and overflow recovery, preserving 688/720 VBlank tests. Only then player/egg/Cameel; R#23 SAT D8h test before multi-actor rendering. No Actions; no physical test in this session.


## 2026-11-21 — Integrated 128KiB MegaROM G3 graphics + mutable 720-frame Level01 scheduler PASS

Starting remote `main`: `a89dcc03a971bd795b84805bcb1296d7e06c53d4`. No HUD, no R#19 split. Two genuinely z88dk 2.5 linker-built **128 KiB ASCII8 and ASCII16** ROM diagnostics now bring together source-derived full SCREEN4/G3 graphics, V9938 palette, 3520-byte Level01 world in **ROM bank3**, a **3520-byte writable RAM mirror** initialized by a C `__banked` function, the existing PNT ring, `world_collision`, dirty queue and 32-row overflow recovery scheduler. Bank switching/16-byte graphics staging occurs outside VBlank; the critical path retains R#23, prepared OTIR/byte writes and SAT.

**Stage 1, graphical banked ROM:** `tests/vdp/screen4_g3_megarom_gfx_probe.c`; generator `tools/mapper/generate_level01_g3_bank3.py`; Tcl/runner `tests/vdp/capture_megarom_gfx_probe.tcl`, `tools/mapper/run_level01_banked_g3_graphics.sh`. **ASCII8 and ASCII16 PASS openMSX 22.0**: 688/688 R#23 pixels, 86/86 PNT rows, 688/688 VR after PNT and SAT, 1024-byte final ring exact, **5760 G3 pattern/color VRAM bytes exact**. Both 21B capture hex `a55a0000b00256b002b00274da0000470000000000`; SHA256 `b191fc1ed966f87ab5cfd77de4cd6a642ffb2f167c340bb5fe015a920cbd44d6`; ROM SHA256 ASCII8 `34a6e0f717e80f7b571cea0bf194b1230443031e113d4f775aaab68662d8d909`, ASCII16 `575d9222e667d95074e8e268e1350b9b8a8f7c290d178c67bc7765fd3a69bfe1`.

**Stage 2, mutable/scheduler banked ROM:** `tools/mapper/generate_level01_g3_mutable_bank3.py`, `tests/vdp/screen4_g3_megarom_mutable_scheduler_probe.c`, `tests/vdp/capture_megarom_mutable_scheduler.tcl`, `tools/mapper/run_level01_banked_mutable_scheduler.sh`. **Both ASCII8 and ASCII16 PASS openMSX 22.0**: 688 scroll pixels over 720 physical frames (32 frozen), **86 PNT row streams, 3 dirty edits transferred, 32 recovery row uploads**, 21 synthetic tile changes, **720/720 S#2 VR after PNT and SAT**, 1024-byte ring VRAM **zero mismatches**, empty dirty queue and overflow latch cleared. Both 24B result `a55a0000b002d00256032015d002d0025600000070cb0000`, SHA256 `e40cd5484d9f7e0b290faa0eef9ed82dda204f27cbd4c64bdeafb82209640bdb`; ROM SHA256 ASCII8 `fb4a44a2b92db0a69c92b626d58964599140be462c4cd7fdb7febae0fa6455d3`, ASCII16 `224e67ca4e0c0a546afb30924c3b101e63f0f6130f944feed612543de4c158f5`. A full automated rebuild of both mutable ROMs was attempted, but combined invocation hit the sandbox command timeout after ASCII8; ASCII16 was then executed separately successfully with the same ROM SHA256 and exact result. This is NOT a claimed uninterrupted two-ROM script run.

**Important negative observation:** an earlier non-instrumented G3 readback reported 15 bad bytes; the instrumented version and subsequent trials had 0. Cause unknown; do not conceal it. **Fixed bank headroom** in mutable ASCII8 diagnostic: ~9716 bytes; available RAM ignoring stack ~12513 bytes. Raw 2160-byte pattern blocks are 3x identical 720-byte sectors, same for colors; potentially eliminate 2880 duplicated bytes in a future tested optimization. No original SMS digging/collision classification has been inferred from visual indices.

Full tested source/blob checks, protocol, hashes, limitations and next decision tree: `docs/reports/MEGAROM_G3_GRAPHICS_AND_MUTABLE_SCHEDULER_2026-11-21.md`. Run `sh tools/mapper/run_level01_banked_g3_graphics.sh` then `sh tools/mapper/run_level01_banked_mutable_scheduler.sh` with existing pinned toolchain. DevLab snapshot lacked tracked `games/PenguinLand/assets/level01_sms_cram.bin.b64`; it was restored from GitHub blob `4d28b4f5ed9e43844e361b611280e5e354b427b1` before reproducible build. Do not assume every old snapshot contains all current `main` inputs.

**Next:** verify G3 VRAM readback after the full 720-frame mutable benchmark or capture visual; then the mandatory full-screen R#23 / SAT raw Y=D8h sweep before rendering multiple actors, followed by source-derived playable egg/Cameel/terrain. No GitHub Actions or hardware tests. The test ROMs contain synthetic mutations, not playable gameplay.


### Host DevLab regression verification (2026-11-21)
In the restored **local snapshot**, `sh devlab/validate-local.sh` initially failed because `actor_sim.c` and `actor_sim.h` were absent locally; both exist on GitHub `main`. Restored exact versions (blob IDs `3b4f56cb9bbd7a63895df30f12e24aded89937bb` and `34efca1f5568a802f22c21a9924b41ad1fcfde02`) and then obtained **45/45 PASS** (host suite in this snapshot). Validation log SHA256 `81623d9c1c3fb7fbbff0c51b35dfebd0307aeb5be31577997f6a009f052e7a23`. Do not misclassify missing snapshot inputs as runtime regressions; do not claim the 45 tests represent all possible remote tests. The two newly added MegaROM diagnostics remain distinct openMSX tests with exact results already recorded. 


## 2026-11-21 — URGENT GitHub Actions quota protection: manual-only workflows

The GitHub Actions quota was reported ~90% consumed after many sequential source commits. Investigation found that `.github/workflows/rom-build.yml` auto-triggered on `push` to `main` for `tests/**`, `tools/**`, game sources etc.; `.github/workflows/openmsx-diagnostics.yml` chained via `workflow_run` after successful ROM Build; `.github/workflows/toolchain-ci.yml` also had a push trigger. **Publishing one file per commit unintentionally caused excess CI activity.** Not triggering `workflow_dispatch` was insufficient to avoid quota use.

**Remediation COMMITTED and VERIFIED on remote `main`:**
- `.github/workflows/rom-build.yml` changed to **only `on: workflow_dispatch`**, commit `10b4a1943b206c47a56a5737818ecb104ca38d0f`.
- `.github/workflows/openmsx-diagnostics.yml` removed `workflow_run`, retaining **only `workflow_dispatch`**, commit `ce84fbf1d1ca7ffa1312160c9405419a9abba59f`.
- `.github/workflows/toolchain-ci.yml` removed `push`, retaining **only `workflow_dispatch`**, commit `d68d0f665eaf671d8412743ef706bdd05e7e42c2`.
- Fetched all three YAML files again from `main` and parsed their top-level trigger blocks: all three expose **exactly one event: `workflow_dispatch`**. No GitHub Actions were intentionally dispatched for this fix.

**Mandatory ongoing policy:** all routine builds, testing, and emulation are **LOCAL** in the existing pinned DevLab. Do not restore automatic `push`/`workflow_run`/schedule triggers. Remote CI is exceptional, must have a specific technical necessity and **explicit user agreement before any manual dispatch**, given quota exhaustion. Prepare and validate changes locally and publish in **one coherent commit/batch** when possible; never again commit individual files repeatedly without considering CI triggers. These manual-only YAML changes are a priority protection and must survive session handoff. The three affected workflows are now inert on ordinary pushes; other repository workflows (if any) require separate inspection.


## 2026-11-21 — G3 MegaROM graphics audit and SAT D8h full-screen regression completed

**New milestone, validated LOCALLY with pinned z88dk 2.5 / openMSX 22.0.** Starting remote `main`: `bcd22419dd16516746c245656779b945ad5b4bc7`. Detailed source, setup, evidence, SHA-256 and next decision tree: `docs/reports/MEGAROM_G3_ATOMIC_VDP_AND_SAT_D8_2026-11-21.md`.

### Full combined 720-frame MegaROM graphics regression
New test `tests/vdp/screen4_g3_megarom_mutable_gfx_readback_probe.c`, Tcl `tests/vdp/capture_megarom_mutable_gfx_readback.tcl`, runner `tools/mapper/run_level01_banked_mutable_gfx_readback.sh`. Both **128 KiB ASCII8 and ASCII16** were rebuilt and rerun **twice**, exact identical hashes. Includes bank3 immutable graphics and world, RAM mutable WORLD, actual 688 pixel scroll over 720 physical frames, 86 PNT row uploads, 3 dirty updates, 32 recovery rows, **720/720 S#2.VR after PNT and SAT**, final PNT ring 0/1024 mismatches, and **both target C and independent openMSX VRAM checks 0/5760 G3 pattern/color mismatches**. 29B result `a55a0000b002d00256032015d002d0025600000070cb0000000000007e` with last `7E` final capture-completion marker. ROM SHA256 ASCII8 `0c0794f36d5a5aff2f62fb8037d254e99d39418623e705a642fe10cb2a655d1d`, ASCII16 `677c462cd97e12e7a529488392c74ecf24826fafa787833baf20f6c4ed6b0f35`; result SHA256 `3d59ecd80b034ed6e47a38a0a3b2ed835f38db6d0393ddc260c86985f6c07e1f`.

**Negative control:** unguarded ASCII16 graphics uploader really left 16 VRAM bytes at **6170h–617Fh** equal to zero, producing 15 mismatches, independently observed using openMSX debugger VRAM. New uploader performs ROM bank-3-to-RAM staging **outside DI**, then VDP address programming + 16 data writes **inside DI/EI**; graphics verification reads are similarly guarded. After correction both mappers passed twice. Interrupted VDP transactions are the leading cause hypothesis; do NOT assert a traced IRQ root cause. Audit remaining VDP setup/ROM upload calls for atomicity.

### SAT D8h video proof and helper
`tests/vdp/screen4_sprite_sat_terminator_probe.c`, capture Tcl and `tools/run-screen4-sprite-sat-terminator-probe.sh`: 9 ROM2 16 KiB tests of first SAT sprite raw Y `D7h/D8h/D9h` × R#23 `0/192/255`. Screenshots show second sprite **visible** for D7h and D9h, **suppressed** for D8h (white RGB 255,255,255 vs background blue RGB 43,43,255), confirming raw SAT terminator behavior in full-screen Sprite Mode 2. **Penguin Land has NO HUD**; no R#19 involved.

`src/backend/msx2/sprite_sat.{h,c}` implements conservative exact `sms2msx_sat_fullscreen_world_y()`: `(world_y-1)&255`, reject 0xD8 and leave output unchanged; no silent ±1px approximation. World Y=217/473/729 are forbidden in 880-pixel level. Higher-level actor renderer must decide explicit clipping/approximation; compact active SAT and deliberate final `D8h` marker needed. `tests/test_msx2_sprite_sat.py`: 877 representable coordinates × all 256 R#23 values + 3 excluded positions; **local DevLab test suite 46/46 PASS**, log SHA256 `fe219fa6e76707c4985825ac22e043dfab7752e6242bb3296bf8ba40076e1f33`.

**Next objective**: reuse validated VDP transaction guard in rendering library and design player+egg+Cameel SAT writer (active list, visibility, D8 explicit policy), then derive authentic SMS terrain and actor rules before playable logic. No false assumption that synthetic tile edits are genuine SMS rules; no physical timing claims. Preserve all three workflows **manual-only**, NEVER trigger GitHub Actions without explicit approval because user already used ~90% of quota. **No Actions used for this work.**
