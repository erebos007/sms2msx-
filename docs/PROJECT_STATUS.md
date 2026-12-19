## 2026-12-19 — Ghouls’n Ghosts GNG14M / diagnostic cloud\n\nLa ROM GNG14L-dev privée SHA exact a démarré sous openMSX 22.0 ; victoire de zone05 reproduite à T1558. Trois variantes de pilotage zone07 ont terminé par retour zone00 (T831, T633, T1754). Ce sont des échecs de pilote, pas des divergences Z80 établies. Six victoires restantes. Ajout du lecteur de traces `analyze_boss_route.py` et [rapport GNG14M](../games/GhoulsNGhosts/GNG-14M-CLOUD-BOSS-DIAGNOSTIC.md). Pas de nouveau binaire produit, ni test framework complet faute de zcc.\n\n## 2026-12-08 — Socle C003 et candidat OnEgg vérifiés localement

Les ROM C003 et B017 ont été reconstruites sur leurs commits exacts. B017 a passé les replays naturels d’entrée, de sortie et de saut sous C-BIOS et Sony pour les deux mappers. Voir [le rapport](reports/LOCAL_C003_B017_20261208.md) pour les résultats, les ressources et la limite de la couverture H28.

# 2026-11-21 — First Level 1 interactive preview ROM produced

## 2026-11-25 — Current checkpoint (supersedes historical entries below)

PR53 and PR56 merged (0b20073, 3973bc1); egg fall/contact and scroll prototype integrated, not full gameplay acceptance. PR57 loss/lives/timer independently audited by A (6 identical ROM builds, 16 replays; forced/injected loss coverage), held pending P0. PR54 H32 component scaffold held for player-dependent integration. User reported wrong sprites, missing assets and inverted movement on 2929ea9. A established wall-jump regression on d142c22 and reproduced one VBlank overrun on both mappers; B014 source probes documented, B015 natural validation pending. No complete faithful playable level certified. Codex owns core gameplay repairs, A independent acceptance plus autonomous actors, B source contracts and validation, C integration/matrix. PR58 merged 05fc73e: source-first mandatory. See current coordination task files and COORDINATOR_HANDOFF.md; historical statuses below are not current. No Actions.


**Functional progress:** a 128-KiB MegaROM starts directly in real Level 1 SCREEN4/G3 and accepts MSX keyboard/joystick input. Temporary penguin moves left/right, jumps, lands on tiles, and causes vertical camera/PNT scrolling. The program uses existing engine modules rather than a standalone mock renderer. Two emulated mappers (ASCII8, ASCII16) passed input/jump/scroll capture-based tests with zero recorded VBlank overruns or scheduler errors. No HUD.

**Available ROMs (local validated reconstructed baseline):** ASCII8 SHA-256 `f17d692caa1a5cf6a30b6fcfaf16d03dd8fc539b6f6b9379f23a359549c3d02e`; ASCII16 `d1d8e4f370bc5334ed71c25a68f62f1e7f6b8ab8e716ff7ee036e0e38711a78e`. Bundle `SMS2MSX_PenguinLand_Level01_InteractivePreview_2026-11-21.zip` in Library `/SMS2MSX/PenguinLand/Runtime`, SHA-256 `89cfdfe3fc8a42efa5a6fde8ad13c617185532ba1e71c390082d5dd89d2db2fd`.

**Not yet authentic:** collision/physics numbers provisional, temporary silhouette, camera still follows player rather than secondary egg actor; no tile destruction, egg puzzle, Cameel or sound. This is an *interactive preview*, not complete vertical slice/game. Full emulator VRAM verification and exact latest `main` build still required (local sources were reconstructed from archival handoff due no Git DNS).

**Immediate priority:** compile/test exact committed `main` then replace provisional collision map and sprite/animation via SMS observations, implement brick mutations/egg, then Cameel. No GitHub Actions, five workflows manual only; preserve the strategic development directive and existing technical evidence. Report: `docs/reports/PENGUINLAND_LEVEL01_INTERACTIVE_PREVIEW_2026-11-21.md`.

---

# 2026-11-21 — Gameplay actor kernel avancé, premier vertical slice encore non livré

**État :** corrections fonctionnelles ciblées du noyau acteur existant, pas de jeu jouable. Le contact au sol au repos est maintenu et la poussée de l'œuf est annulée lorsque la destination joueur OU œuf heurte un obstacle. Test natif GCC UBSan et régression `tests/test_actor_floor_and_push.py` PASS. Rapport `docs/reports/PENGUINLAND_ACTOR_GROUND_PUSH_2026-11-21.md`; commits de code `3b4b36a` et test `0152c2f`.

**Blocage environnement observé :** outils du DevLab absents du conteneur actif, `git clone` bloqué par DNS ; dépôt GitHub lisible et modifiable uniquement par connecteur. Aucun build z88dk, aucune validation openMSX, aucune ROM ni SHA-256 ROM revendiqués.

**P0 inchangée :** premier programme de jeu SCREEN4/G3 contrôlable dans le vrai niveau 1, collisions, animations, SAT et scrolling; ensuite briques/œuf/Cameel. Ne pas sacrifier cette livraison à de nouvelles investigations VDP non bloquantes. Les 5 workflows sont manuels, zéro GitHub Action lancée.

---

# 2026-11-21 — Pilotage recentré sur le Penguin Land jouable

Directive de pilotage utilisateur intégrale ajoutée à `docs/STRATEGIC_DEVELOPMENT_DIRECTIVE.md` ; désormais cinquième lecture obligatoire à la reprise, après les quatre documents de suivi/DevLab. Elle complète les références techniques, sans les remplacer. Priorité P0 : clore au minimum nécessaire le risque visuel PNT partiellement écrit puis produire une ROM de niveau 1 avec pingouin réellement contrôlable, animations, collisions et scrolling sur le runtime existant. Jalons suivants : briques/œuf, Cameel et effets PSG ; mesurer alors les charges CPU réelles. Après deux jalons purement techniques, imposer une progression fonctionnelle sauf blocage critique. Commits sur main, aucune Action déclenchée. SHA-256 directive : `9a5f43ac910d132327fa566e4584344236393825c05dc4e853d4cd166ad3ea72`.

---

# 2026-11-21 — Slot rollover: openMSX capture corroborates C host invariant

The sparse PNT runtime's torn-ROW recovery at camera top 31 is now validated by independent openMSX VRAM capture: interrupted upload of incoming row 63 aliases outgoing physical slot 31; two selective 32-byte recovery commits restore the outgoing row and another concurrently edited resident row without prematurely showing row 63. The full 1024-byte VRAM ring matches expected WORLD data (four byte-identical snapshots, ASCII8/ASCII16 × two runs, SHA256 `e5d4f809c59c5aa0ff5836733488266121c3fc79ba4e495c4314dbf9bfae31d1`). Main MegaROM benchmark remains 694/694 positive S#2.VR on both mappers, all PNT/G3/SAT/color checks exact, host suite 50 PASS. This diagnostic does **not** establish that the *pre-abort mixed slot* is never displayed. Physical V9938 timing, PSG/AI/collision workload and authentic gameplay remain untested. Report `docs/reports/PNT_SLOT_ROLLOVER_OPENMSX_CAPTURE_2026-11-21.md`. Five GitHub Actions workflows manual-only.

---

# 2026-11-21 — Physical ring slot reuse verified at host level

50 local tests PASS. The latest test exercises all 86 camera row transitions with authoritative WORLD-to-1024B-ring comparison, including 31→0 physical slot wrap, offscreen edits, resident dirty writes, and controlled 8/32-byte ROW interruption at camera rows 30/31/62. Correct sparse recovery touches exactly two distinct physical slots and restores the outgoing row before retrying incoming streaming; no production module required modification. Existing ASCII8/ASCII16 sparse32 MegaROM benchmark remains 694/694 S#2.VR, VRAM PNT/G3/SAT/colors exact. Important distinction: **the new slot-race scenario has only been simulated with the real C modules on the host**, not yet executed in an openMSX ROM. Follow-up: machine-level intermediate capture at slot rollover, then sound/AI/collision CPU budgeting and gameplay. Report `docs/reports/PNT_SPARSE_SLOT_REUSE_2026-11-21.md`. All 5 Actions workflows manual-only.

---

# 2026-11-21 — PNT sparse recovery verified before affected rows leave VRAM

Independent mid-session openMSX debugger capture validates all 1024 physical ring bytes immediately after reconstructing three modified WORLD rows 45–47 (at camera tile row 39). 17 distributed edits recover in exactly three one-VBlank 32-byte row transactions, with 694/694 positive S#2.VR checks on ASCII8/ASCII16, two identical repetitions per mapper, 49 host tests PASS. The previous final-ring-only VRAM check cannot prove correctness for earlier evicted rows; this gap is now explicitly covered. Reusable flags: `SMS2MSX_MUTABLE_SAT_DISTRIBUTED=1`, `SPARSE=1`, `RECOVERY32=1`, and `CAPTURE_AFTER=1` for one-shot verification. Generic backend and legacy full-ring fallback remain. Hardware V9938 timing and future PSG/AI/gameplay CPU budget not yet validated. Report addendum: `docs/reports/PNT_SPARSE_WHOLE_ROW_RECOVERY_2026-11-21.md`. Actions manual-only.

---

# 2026-11-21 — PNT recovery accelerated by selective physical-slot tracking

The optional sparse recovery mode tracks 32 physical PNT row slots in a 4-byte bitmap, recording all queued/overflowed edits and interrupted ROW/RECOVERY transfers. Rather than always rewriting 32 rows, the diagnostic's 17 synthetic edits to one world row now require **one row**. Whole-row 32-byte VBlank recovery additionally eliminates the between-frame half-written row proven by an independent 16-byte intermediate VRAM snapshot. Repeated local emulator tests on ASCII8/ASCII16: 692 frames normal, 694 with a deliberate interrupted ROW, **zero negative VBlank checks** and exact independent PNT/G3/SAT/colour VRAM; 49 host tests PASS. Old full-ring fallback preserved; generic MSX2 default OTIR and G3 default OUTI×8 unchanged. **Still experimental:** physical V9938 pacing, real audio/IA/collision workload, distributed edits and general visual coherency are not yet validated. Report `docs/reports/PNT_SPARSE_WHOLE_ROW_RECOVERY_2026-11-21.md`. All five Actions workflows are manual-only; commit normally to main.

---

# 2026-11-21 — SCREEN4/G3 OUTI×8 default, per-backend compile-time policy

G3 fixed eight-byte RAM→VRAM transactions now select OUTI×8 by default through a dedicated header; generic MSX2 transfer API and SCREEN5 remain OTIR by default. Explicit `-DSMS2MSX_VDP_TRANSFER8_STRATEGY=0` retains OTIR fallback. Local ASCII8/ASCII16 MegaROM diagnostics on openMSX 22.0 with opt-in 16-byte recovery report 755/755 VBlank checks (no race) and 852/852 (concurrent WORLD edits), exact PNT 1024B / G3 5760B / SAT / colors. OTIR fallback still functionally correct but shows 1–2 negative VBlank checks. Host 48 tests PASS. This is not a hardware timing guarantee. Actual PSG/AI/collision workload remains unimplemented, and 64-frame ring recovery freeze remains the next P0 performance bottleneck. Report `docs/reports/SCREEN4_G3_OUTI8_DEFAULT_2026-11-21.md`. GitHub Actions manual-only; normal direct commits to main.

---

# 2026-11-21 — Selectable accelerated PNT recovery pacing

Framework now allows PNT 8- or 16-byte chunk transaction pacing, explicitly selected by the caller. A diagnostic opt-in uses 16 bytes per RECOVERY VBlank while leaving streaming ROW at 8, restoring full physical PNT ring in 64 instead of 128 frame transactions. Local ASCII8/ASCII16 MegaROM tests with synthetic actors, dirty edits and concurrent WORLD revision races show exact independent VRAM PNT/G3/SAT/colors. Overall completion improved 820→755 frames (no races) and 1012→852 (two races), without asserting accurate physical V9938 margins. VBlank checks: OUTI×8 755/755 and 852/852; OTIR 1–2 negative checks, VRAM exact. `OTIR` remains default, `OUTI×8` opt-in; 16-byte recovery also opt-in. Audio, AI, collisions and authentic Penguin Land gameplay are not included. The 64-frame camera freeze is still unsuitable for production. Detailed report: `docs/reports/PNT_RECOVERY_16BYTE_VBLANK_2026-11-21.md`. All five workflows manual-only.

---

# 2026-11-21 — Conservative recovery after mid-transfer tile mutations

The mutable PNT scheduler now has an explicit abort/resync path for a partially uploaded 32-byte ROW or RECOVERY that becomes stale after a WORLD revision change. The full 32x32 physical name-table ring is rebuilt before gameplay scrolling resumes; original dirty edits remain authoritative. Local tests: four 1012-frame race-injection MegaROM runs (ASCII8/ASCII16, OTIR/OUTI×8) and four unchanged 820-frame regressions PASS with independent PNT/G3/SAT/color VRAM readback; 45 host unit tests PASS. This safety mechanism does **not** solve the existing 128-frame stall; two injected races add 192 frames. Real audio, AI, collision, palette updates and future games remain unbudgeted. Capture intermediate ring state and optimize/avoid recovery before authentic Penguin Land gameplay. Report: `docs/reports/PNT_PARTIAL_REVISION_ABORT_RECOVERY_2026-11-21.md`. All five GitHub workflows manual-only; ordinary commits on main expected.

---

# 2026-11-21 — Jalon intégré MegaROM mutable/SAT/G3 validé

Intégration du streaming Level01 G3, 32×110 WORLD mutable, dirty queue, overflow et recovery PNT fractionné (8 octets/VBlank), trois sprites SAT synthétiques mobiles, couleurs Sprite Mode 2 et contrôle du terminateur D8h. Modules PNT de grande taille déplaçables en banque ROM 4 avec `PL_MUTABLE_BANKED`, sans coût de changement de banque dans DI. Les 8 validations ouvertes (ASCII8/ASCII16, OTIR/OUTI×8, deux répétitions) passent : 820 frames, 688 px, 86 lignes, 32 recovery, 3 dirty et 21 edits, zéro erreur de VRAM indépendante PNT (1024), G3 (5760), SAT/couleurs. OUTI×8 obtient 820/820 contrôles VBlank sur les deux mappers ; OTIR 818/820 sur ASCII8, 820/820 ASCII16. Les contrôles S#2 ne sont pas des mesures exactes de T-states. Rapport `docs/reports/MEGAROM_MUTABLE_SAT_CHUNKED_2026-11-21.md`.

Points ouverts : gel de récupération trop long (128 frames) ; édition WORLD en cours de transfert à éprouver et sécuriser ; son/IA/collisions absents ; acteurs synthétiques ; pas de garantie OUTI×8 matérielle. La régression initiale mutable 720 frames reste disponible. Conservation des choix SCREEN4/G3 et SCREEN5 par jeu, Penguin Land sans HUD. CI exclusivement manuelle ; commits ordinaires sur `main` sans GitHub Actions.

---

# 2026-11-21 — Prepared PNT chunk upload for mutable MegaROM scheduler

A small reusable PNT upload slicer is added to Penguin Land runtime; it snapshots 1- or 8/16/24/32-byte uploads and yields at most 8 bytes per acknowledgement. Host test PASS, 44 local tests PASS, z88dk object compilation PASS. It does not itself update the scheduler, camera, IRQ state or VRAM. This is a preparatory, **not a completed 720-frame MegaROM+SAT integration**; existing regression remains authoritative. Next: integrate PNT chunk commit/revision/recovery paths into the mutable 720-frame test and verify independently in openMSX ASCII8/ASCII16, preserving budget for unimplemented sound and enemy logic. Reference: `docs/reports/PNT_MUTABLE_CHUNKED_INTEGRATION_PLAN_2026-11-21.md`. GitHub Actions manual only.

---

# 2026-11-21 — Framework SAT/VDP opt-in transfer strategies published

Framework components published: multi-actor SAT packing (`sprite_sat_writer`), Z80 RAM-to-VRAM prepared uploads (`vdp_burst`), and compile-time fixed-8-byte policy (`vdp_transfer_policy`: `OTIR` default, `OUTI×8` opt-in). MegaROM ASCII8/ASCII16 synthetic-VBlank benchmark and reproducible runner published alongside report `docs/reports/V9938_OUTI8_VBLANK_HEADROOM_2026-11-21.md`.

Local emulator measurements: 691/691 positive checks at zero extra load; at +2178 synthetic T-states OTIR has 1 (ASCII8) / 2 (ASCII16) negative checks while OUTI×8 has zero; at +2586 T, respectively 7/6 vs 3/4. No PNT/SAT/colour/G3 VRAM mismatches in tested runs. The checks are NOT missed-frame counts and no hardware timing is claimed. Sound/AI/collisions are not yet implemented or budgeted. Original mutable MegaROM 720-frame scheduler is NOT yet integrated with SAT writer. Gameplay remains the priority.

Keep SCREEN4/G3 and SCREEN5 backends separate. Penguin Land has no HUD. All three workflows remain manual-only; no Actions required for normal commits.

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

 

## GAMEPLAY CAPTURE INPUT AVAILABLE FROM USER

The user can provide Chimera project archives with frame-indexed input sequences and a frame counter, paired with the MP4 recording of the same gameplay segment. The Chimera archive supplies deterministic input/frame evidence; the MP4 supplies the corresponding visual evidence for event correlation.

For any investigation that would benefit from a controlled scenario, successors should ask the user for a targeted capture. Give a reproducible specification (starting state, exact controls, frame/hold duration, idle period and event to observe) and request both the Chimera project and its matching MP4. This is an available recurring workflow, not limited to the existing START captures.

Preserve and hash originals, verify the Chimera core/schema before decoding inputs, correlate frame indices with MP4 frames, and reuse the repository's existing inspection/conversion tools.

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

## Latest update — 2026-11-19 (DDAD live activation and stream cursor confirmed)

The [DDAD runtime initialization report](../games/PenguinLand/reverse-engineering/DDAD_CURSOR_INITIALIZATION_2026-11-19.md) replaces the previous static-only conclusion. Gearsystem 3.9.25 now runs in the current sandbox using user-supplied SDL3 packages extracted to a temporary library prefix; headless MCP initialization and ROM load pass.

A live startup selected `DD00=01`, `DD02=81` and copied the sixth record of template `5CCDh` (source `5CFBh`) to `DDADh`. The copied record sets `DDAD=80h` and initializes the stream cursor at `5B7Fh`. The service loop tests bit 7 at `50FBh`, calls `5396h`, and the parser loads `DE=5B7Fh` from IX+03/+04. The first stream byte `F3h` is read at `53C4h`.

This runtime trace exposed an arithmetic error in the previous static simulator. The copier writes five trailer bytes through offset +13, then adds `12h` and increments DE; because DE still points at +13, the net stride is `20h`, not `21h`. The simulator is corrected. Both selector-81 families place their final template record at DDAD, active with cursor 5B7F. The supposed template/service stride discrepancy is withdrawn.

The first stream byte is F3h; whether the stream later reaches FEh and activates the DD01h gate remains open. No Actions run. Full local DevLab validation remains unrun because the workspace has no Git checkout; Gearsystem's SDL3 resolution is temporary rather than a system-wide installation.

Next: continue the live parser from `53E2h`, follow the stream cursor from `5B7Fh`, and establish whether/when FEh is processed and which selector follows it.

---

## Latest update — 2026-11-19 (DDAD cursor initialization and DevLab partial recovery)

The [DDAD cursor initialization report](../games/PenguinLand/reverse-engineering/DDAD_CURSOR_INITIALIZATION_2026-11-19.md) and portable simulator `tools/analyze_ddad_cursor_layout.py` document the selector-81 memory layout. With the family-A copy destination DD4D, the template's final entry begins at DDB0, exactly DDAD+03, producing cursor word E080h while DDAD+00 remains inactive. With the family-B destination DD0D, DDB0/DDB1 are in the zero-filled gap and remain 0000h. This makes the 21h/20h discrepancy structurally significant but does not prove the copied templates and service records are the same structure.

The DDAD active-bit writer and actual live selector/cursor remain unresolved. No emulator or Actions run was made.

DevLab recovery: z88dk 2.5 smoke compile and openMSX 22.0 C-BIOS_MSX2 startup passed locally. Gearsystem 3.9.25 is blocked by missing libSDL3.so.0. The DevLab doctor now checks actual runtime dependencies and command execution; the Gearsystem installer now preserves the full release payload and reports SDL3 failures. Full local validation remains unrun because there is no local Git checkout.

Next: inspect the offered Gearsystem MCPB for a Linux headless runtime; otherwise resolve SDL3, then capture DDAD activation and cursor provenance with targeted breakpoints/watchpoints.

## Latest reverse-engineering update — 2026-11-19 (FE event dispatch caller)

[FE event dispatch caller report](../games/PenguinLand/reverse-engineering/FE_EVENT_DISPATCH_CALLER_2026-11-19.md) traces the FE event from both DD00 service configurations. The six-record DD4D loop (DD00=0) and nine-record DD0D loop (DD00!=0) each branch to a special handler at a different loop count, but both resolve to the same absolute record DDADh. The 58A4h call is a special case in the same loop, not a second full pass.

Both special parsers load DE from IX+03h/+04h, read the event byte, increment DE, and dispatch values >=E0h. FEh selects handler 569Ah. If DD01h is nonzero, that handler reads the byte immediately after FEh into DD02h and enters selector 51D2h. DD01h is therefore an enable gate; its writer and higher-level meaning remain unresolved. Selector 96h maps to special routine 51FFh in both table families, but the actual post-FE selector value has not been observed.

The same analysis corrects the 5D04h fourth record cursor to 5B7Fh (not 4D81h). The local verifier checks 18 signatures/conditions against the original ROM SHA-256 and passes 21/21. Static analysis only; no emulator or Actions run.

Next: trace the initializer/writer of the live DDADh record (+03h/+04h) and reconcile the 21h template-copy versus 20h service-loop stride. The apparent F7 at 5CDCh is template data and FE at 806Eh is not a proven event. Follow the live cursor only after its source is established; if static analysis cannot resolve it, design a targeted emulator trace after DevLab recovery.

## Latest reverse-engineering update — 2026-11-19 (runtime template selector)

The [event-template selection report](../games/PenguinLand/reverse-engineering/EVENT_TEMPLATE_SELECTION_2026-11-19.md) now traces the runtime gate beginning at 569Ah (56A3h is its final JP): when DD01h is nonzero, it reads the byte at (DE), stores it in DD02h and jumps to selector 51D2h. DD02h is therefore a runtime event/template selector. The main initialization path also calls 51D2h from 50D5h.

The 535Fh copy loop advances its destination by 21h per template entry; this differs from the 20h stride used by the service pools. Helpers 54E3h/5A4Ch do not alter DE. Dispatcher 5649h routes event FEh through slot 14 at 567Fh to the runtime gate at 569Ah. A raw-ROM scan found no absolute DD01h writer; indirect/indexed writes remain possible. The relationship between template destination records and service records remains open. No emulator or Actions run.

Next: inspect the FE dispatch caller to establish what DE points to and whether DD01h is a mode gate; then inspect only the selected setup routine after 51D2h.

## Latest reverse-engineering update — 2026-11-19 (event template selector and stride corrections)

The [event-template selection report](../games/PenguinLand/reverse-engineering/EVENT_TEMPLATE_SELECTION_2026-11-19.md) has been corrected: selector code begins at 51D2h, DD02h accepts 81h..96h (97h exclusive), and the parallel setup-pointer table begins at base +2Ah. The 535Fh template-copy loop copies nine bytes, writes five more bytes, then advances DE by a net 21h per entry. The helpers 54E3h and 5A4Ch do not modify DE; they perform IX-relative reads and VDP port writes.

This exposes an unresolved structural discrepancy: the template-copy stride is 21h, while the event service arrays at DD4D/DD0D are traversed at 20h. It is not yet established that the templates initialize those service records. Static ROM analysis only; no emulator or Actions run.

Next: cross-reference readers and writers of the 535Fh destination structures, distinguish them from the 20h-stride service arrays, then continue setup/stream decoding.

## Latest reverse-engineering update — 2026-11-19 (event template selection)

[Event-template selection report](../games/PenguinLand/reverse-engineering/EVENT_TEMPLATE_SELECTION_2026-11-19.md) decodes the selector at 51D0h and the paired pointer tables at 522Ah/5280h. DD02h selects an index in 81h..97h; DD00h chooses a table family. Each index supplies both a ROM template pointer and a setup-routine pointer. Shared copy entry 535Fh reads a count and copies nine-byte records. Template 5D04h contains four records with selectors 80h/A0h/C0h/E0h and initial stream cursors 4BB3h/4C49h/4CE5h/4D81h. Template 5CCDh contains six records of the same width. The setup routine chooses the destination pool/base; exact DE progression and +0Eh/+0Fh initialization remain unresolved because helper calls 54E3h/5A4Ch may alter registers. Static local ROM analysis only; no emulator/Actions run.

Next: trace setup routine variants and helper register effects, then map initial VDP address fields and decode selected event streams.

# Project Status

## Latest reverse-engineering update — 2026-11-19 (event-record service chain)

[Event-record service-chain report](../games/PenguinLand/reverse-engineering/EVENT_RECORD_SERVICE_CHAIN_2026-11-19.md) documents the per-frame event engine. The DD4D pool contains six 0x20-byte records, serviced by 5946h and then 58A4h; a separate DD0D pool contains nine records serviced by 53ECh. Routine 5946h increments the record timer (+0Bh) and evolves +0Eh using direction/sign (+12h) and overflow compensation (+0Fh), confirming DD7B/DD9B are dynamic VDP-address state. Routine 58CDh consumes a mutable event-stream cursor (+03h/+04h), recognizes E0h/80h markers and reloads +0Ah from +15h before entering common transition code at 55CFh. Initial templates, exact selector values, full stream grammar and final VRAM output remain open. Static ROM analysis only; no emulator or Actions run.

Next: decode initialization at 51A0h–5390h and recover the six DD4D record templates and initial +01/+03/+04/+0Eh values, then map the event stream and VDP writes.


## Latest reverse-engineering update — 2026-11-19 (event record fields)

DD7B/DD9B are now identified as RAM VDP-address high-byte fields at +0Eh in event records DD6Dh/DD8Dh; DD6E/DD8E are address selectors at +01h. F2 handler 5757h combines these with actor IX+23 and calls 59FFh to program the VDP write address. The event service at 5104h iterates six 0x20-byte records and calls 5946h for active entries; this routine updates record +0Eh. The B=3 special-case branch invokes 58A4h for DDADh. The record templates, exact selectors and final VDP pattern data are still under investigation.



## Latest reverse-engineering update — 2026-11-19 (F2 response dispatch)

The `5757h` IX+23 response handler is selected by event code `F2h`: dispatcher `5649h` subtracts F0h and uses slot 2 at `5667h`. It is reached through the conditional jump at `5579h`. The readers at `5787h/57B1h` use event-record fields DD7B/DD9B and selectors DD6E/DD8E to build VDP addresses via `59FFh`. DD7B/DD9B are VDP address high-byte fields at offset +0Eh, while DD6E/DD8E are selectors at +01h in records DD6Dh/DD8Dh. Their update paths through `5946h` and `58A4h` are the next target. The F2 pointer/jump signatures pass locally.



## Latest reverse-engineering update — 2026-11-19 (point test and subtype VDP response)

The [interaction response report](../games/PenguinLand/reverse-engineering/ACTOR_INTERACTION_RESPONSE_0C37_IX23_2026-11-19.md) decodes `0C37h` as a point-in-rectangle test against IX=C580h in its caller at `1069h). It also identifies IX+23 readers at `5787h` and `57B1h`; they use the subtype/index in table-derived VDP address construction and call `59FFh`. This suggests a subtype-dependent visual response associated with actor interaction, but the exact VDP effect and whether it is directly gated by IX+22 are not yet proven. Five new ROM signatures pass locally; no emulator/Actions run.



## Latest reverse-engineering update — 2026-11-19 (pairwise interaction and animation phase)

The [actor-pair report](../games/PenguinLand/reverse-engineering/ACTOR_PAIR_INTERACTION_0BEE_AND_C28C_2026-11-19.md) establishes that `0BEEh` performs a vertical point-in-interval test and a horizontal interval-overlap test between actor records. It sets IX+22 and records the IY subtype/index in IX+23 only when both axes pass. This is separate from the `07CBh` movement/range gate.

C28Ch/C28Dh is a fixed-point horizontal anchor initialized from fractional X and integer X−8, then advanced by horizontal velocity. The state-13 updater derives IY+20 from the horizontal coordinate phase; animation service `3E56h` consumes that field as a frame index (wrap at 12, lookup table `3EEEh`, output pattern bytes C646/C648). The exact reason for position-based phase seeding remains open. Static signatures for the pair helpers, tracker and animation consumer pass locally; no emulator/Actions run was required.



## Latest reverse-engineering update — 2026-11-19 (pairwise actor interaction)

[Actor-pair interaction report](../games/PenguinLand/reverse-engineering/ACTOR_PAIR_INTERACTION_0BEE_AND_C28C_2026-11-19.md) decodes `0BEEh` as a two-axis geometric interaction test: vertical point-in-interval followed by horizontal interval overlap. It sets `(IX+22h)` and records the other actor subtype/index in `(IX+23h)` only when both tests pass. This is separate from the coarse `07CBh` movement/range limiter used before movement integration.

The report also identifies C28Ch/C28Dh as a fixed-point horizontal anchor initialized from fractional X and integer X−8, then advanced by horizontal velocity at `17DEh`. The semantic role of the derived actor field +20 remains open. Static byte checks were extended for the pair helper, its comparison/bounds routines and C28C updater; 11 affected/new signatures pass against the local ROM. No new emulator/Actions run.



## Latest reverse-engineering update — 2026-11-19 (actor-specific movement gates)

The new [state-context report](../games/PenguinLand/reverse-engineering/COORDINATE_CALLER_STATE_CONTEXT_1234_162B_2026-11-19.md) establishes that `1234h` is C400 state 04 and tests only the X candidate C281, while `162Bh` is C440 state 13 and tests C281 OR C282 before stopping horizontal velocity. Both paths then integrate movement and invoke the pair interaction with the other actor. This is an actor/state-specific movement gate, not yet a proven generic collision test.

The [078Eh entry report](../games/PenguinLand/reverse-engineering/COORDINATE_HELPER_ENTRY_078E_AND_CALLER_106E_2026-11-19.md) corrects a previous reachability error: the callable prefix begins at 078Eh (not 078Ch) and has a direct caller at 106Eh. It conditionally subtracts 16 from Y based on vertical velocity sign, then falls through into 07A6h. Static verifier includes the new byte signatures; no emulator/Actions run was required.



## Latest reverse-engineering update — 2026-11-19 (C15A lifecycle and coordinate data flow)

[C15A/C15D lifecycle report](../games/PenguinLand/reverse-engineering/C15A_SCROLL_FLAG_LIFECYCLE_2026-11-19.md) identifies the active scroll-window clear at `21A0h` and camera-stop clear at `2310h`. The `216Ah` clear block has no direct absolute/relative branch target and is probably orphaned, though computed flow is not ruled out. The `0828h` subtype lookup was corrected to bytes `FA F7 3E` for indices 0/1/2 (−6/−9/+62); the previous byte alignment was wrong. Nineteen independent local ROM byte signatures pass. Existing run #15/#24 artifacts were reused; no new Actions/emulator run.

[Coordinate caller report](../games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_CALLERS_2026-11-19.md) maps all six direct `07CBh` call sites and identifies `0AD9h` as a horizontal-velocity stop helper (`IY+0Fh/IY+10h`). The `1234h` and `162Bh` paths invoke it conditionally based on coordinate-range results. This establishes movement/range gating, not a full collision geometry model. Static checks were added for the six call sites and velocity-stop helper; no additional emulator/Actions execution was required.



## Latest reverse-engineering update — 2026-11-19 (coordinate helper family)

Three new reports document the shared coordinate helper family:
- [07E5 shared-tail analysis](../games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_GATE_07E5_2026-11-19.md)
- [07A6 direct helper analysis](../games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_GATE_07A6_2026-11-19.md)
- [0828 subtype lookup analysis](../games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_LOOKUP_0828_2026-11-19.md)

Findings:
- `07A6h` direct callers clamp Y into C281/C282, return B=X+5, and use `AND E0h` to test Y in `20h..BFh`.
- `07CBh` indexes `0828h` using actor-record byte +0. The first entries are −6, −9 and +62 (bytes FAh, F7h, 3Eh); existing Gearsystem run #15 actor-pool captures show corresponding subtype indices 0, 1 and 2 in C400/C440/C480.
- `07CBh` derives a direction-dependent X reference point and Y−13; `07E5h` enters its common tail at DEC C and derives Y−1/Y−13.
- These predicates are coordinate/range checks, not collision bitfields. Exact game-level geometric meaning remains under investigation.
- Static verifier updated with exact ROM signatures. Existing run #15 artifact hash and original ROM hash were verified locally. No new emulator or Actions execution was needed.



## Latest reverse-engineering update — 2026-11-19

The Cameel-related coordinate helper has been decoded at byte level. See [Cameel coordinate gate 07E5 analysis](../games/PenguinLand/reverse-engineering/CAMEEL_COORDINATE_GATE_07E5_2026-11-19.md).

- `07CBh` is the complete coordinate helper; `07E5h` is an interior entry at `DEC C`.
- Clamp helper `0744h`: unsigned input below `C0h` is returned unchanged; input at/above `C0h` returns zero.
- The `1408h` state-12 path derives `clamp(Y-1)` and `clamp(Y-13)` from `C440h), then tests their OR with `E0h`. Exhaustive evaluation gives true for Y=`21h..CCh`.
- This is an arithmetic coordinate-range test, not a collision bitfield. Its exact gameplay purpose remains unconfirmed.
- The static Cameel verifier now checks the helper and call-site byte signatures. No new emulator or Actions run was needed; no DevLab validation is claimed.



Last updated: 2026-11-17 (HMMM atlas v5 runtime validation passed on generic C-BIOS MSX2 64K and Sony HB-F1 in openMSX 21.0)

## Reproducible DevLab

Tracked local-first session environment: `devlab/README.md`. Use `sh devlab/doctor.sh` and `sh devlab/validate-local.sh` before remote emulator tests. Pinned installers are under `environment/`; local binaries/caches in ignored `.tools/`, generated files in ignored `build/`. Actions are reserved for hosted emulator/private-ROM workflows. Current sandbox static validation: 25 Python files compile, 43 JSON files parse, 8 active Gearsystem scenarios obey the <=900-frame request limit and 24 emulator-independent unit tests pass. No local emulator build is claimed.

## Reference environment

- **Normative target:** MSX2, 64 KiB main RAM, Yamaha V9938 and 128 KiB VRAM.
- **Generic emulator profile:** `C-BIOS_MSX2_64K`, derived from the upstream openMSX C-BIOS MSX2 machine description with its memory mapper set to 64 KiB. The profile is defined in `tests/openmsx/machines/C-BIOS_MSX2_64K.xml`.
- **Secondary compatibility profile:** Sony HB-F1 with its OEM BIOS/firmware.
- Toolchain: z88dk 2.5.
- Emulator in current CI: openMSX 22.0.
- Generic profile boot/configuration validation: PASS in openMSX 22.0 CI, ROM Build #23 / Diagnostics #24.
- Existing Sony-specific page-3 slot probe remains a compatibility test, not a platform requirement.

The generic profile configuration statically declares a 64 KiB MemoryMapper, V9938 and 128 KiB VRAM. CI now verifies the C-BIOS ROM hashes, boots the profile with a ROM2 cartridge, and passes SCREEN 5 CPU addressing, HMMM copy and VRAM bank-isolation probes. Sony HB-F1 page-3 RAM remapping also passes as a separate OEM test. These are openMSX 22.0 results, not physical hardware validation. Full methods, run IDs, captures and hashes: [Generic MSX2 reference profile validation](research/GENERIC_MSX2_REFERENCE_PROFILE_VALIDATION_2026-11-14.md).

## Philips NMS 8250 memory characterization\n\nA non-destructive ROM2 mapper probe has been added under `tests/memory/`. It reads the current page-2 slot identity through RSLREG/EXPTBL/SLTTBL, tests eight page-2 mapper segments through port FEh with byte save/restore, and captures a 16-byte result block. The probe and runner are implemented but **have not yet been built or executed**. Run `sh tools/run-mapper-probe.sh` (or `make mapper-probe`) in the configured z88dk/openMSX environment. Method and limitations: [Philips NMS 8250 mapper probe](research/PHILIPS_NMS8250_MAPPER_PROBE.md).\n\n## Development environment recovery (2026-11-13)

openMSX 21.0 and the user-provided Philips NMS 8250 / Sony HB-F1 ROM sets have been recovered from the shared SMS2MSX Library. The official openMSX archive SHA-256 matches `53cc1e9d...92284a`; `ldd` reports no missing libraries. Headless startup under Xvfb passed for both `Philips_NMS_8250` and `Sony_HB-F1`. These are machine-startup checks, not functional mapper or VDP tests.

The z88dk 2.5 source archive and Bison/Flex/Modern::Perl Debian packages are present in the shared Library root. They have not yet been materialized into this execution environment; archive hashes, package dependency closure and a fresh z88dk build remain unverified. The earlier statement that the source archive was absent was incorrect. Full recovery details: [environment recovery report](research/ENVIRONMENT_RECOVERY_2026-11-13.md).

## V9938 backend

The first direct-port C backend is operational for the tested SCREEN 5 and VRAM bank operations in openMSX. The bank-isolation failure was traced to an incorrect R#8 configuration, not to the C port wrappers.

### Root cause: R#8.VR

The original SCREEN 5 register table wrote R#8=00h. R#8 bit 3 (`VR`) selects the installed VRAM organization:
- VR=0: 16K × 1-bit / 16K × 4-bit organization.
- VR=1: 64K × 1-bit / 64K × 4-bit organization.

The Sony HB-F1 BIOS configuration uses R#8=08h. Clearing VR caused R#14 bank 0 and bank 2 to alias in openMSX. Restoring R#8=08h makes the banks independent in both direct assembly and the C backend API.

Primary reference: Yamaha/ASCII *V9938 MSX-VIDEO Technical Data Book*, Part 1, Register Functions, R#8, printed page 4:
https://www.bitsavers.org/pdf/yamaha/Yamaha_V9938_MSX-Video_Technical_Data_Book_Aug85.pdf

Full controlled experiment: [VRAM bank-isolation root-cause report v2](research/VRAM_BANK_ISOLATION_C_PROBE_v2.md).

### Validation results

**Toolchain: PASS**
- Z80 assembler byte comparison.
- MSX2 C compile/link.
- V9938 backend and diagnostic ROM builds.
- 16 KiB ROM2 image size checks.
- openMSX Sony HB-F1 initialization and ROM2 cartridge load.

**SCREEN 5 coordinate/HMMM probe: PASS in openMSX 21.0**
- CPU source readback: 8/8 signatures exact.
- HMMM destination readback: 8/8 signatures exact.
- X coordinates: 0, 2, 4, 6, 8, 10, 240, 248.
- Source Y=256, destination Y=32, NX=2 dots, NY=1.
- This test now runs with the corrected R#8.VR setting.
- Physical Sony HB-F1 validation: not performed.

Full method and hashes: [SCREEN 5 coordinate probe v1](research/SCREEN5_COORDINATE_PROBE_v1.md).

**C backend VRAM bank isolation: PASS in openMSX 21.0**
- Bank 0 address 0100h: 10h..17h exact.
- Bank 2 address 8100h: 80h..87h exact.
- The test uses the production C address/data API and verifies a 34-byte RAM result block.
- ROM SHA-256: `a70b7dd54fc4fa9fdc003fac08c463e13509b649540c18de566ff25234c3f2ca`.
- Result-block SHA-256: `9855649ad46850054b8a1d1f588e04e90bd5c42a26d4b9f208a69e48b5217ea7`.

Reproduce with `tools/run-bank-isolation-probe.sh`. Raw output and metadata are in [vram_bank_isolation_result_openmsx21.txt](research/vram_bank_isolation_result_openmsx21.txt) and [v2 report](research/VRAM_BANK_ISOLATION_C_PROBE_v2.md).

## Atlas upload and HMMM

**Direct atlas upload/readback: PASS in openMSX**
- 6144 bytes uploaded to R#14 bank 2, address 0000h.
- Full readback is byte-identical to the source atlas.
- Source and readback SHA-256: `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b`.

**Direct-upload HMMM cross-page copy: PASS in openMSX**
- Source: bank 2, address 0004h, corresponding to SX=8, SY=256.
- Destination: bank 0, address 1000h, corresponding to DX=0, DY=32.
- 8×8 dots; 4 bytes per row; 0x80 row stride.
- Source and destination: 32/32 bytes identical.

**Full band0 HMMM validation: PASS in openMSX 21.0**
- 64 HMMM commands executed.
- All 2048 page-0 destination bytes compared against an independently generated reference.
- Mismatches: 0.
- The six tiles that failed in v1 (commands 30–33 and 62–63) now pass with R#8=08h.
- Expected and actual SHA-256: `dd40090c0f75242006aa005bc22256ba55a64286b65dc466f92b398be67e11b2`.
- Patched ROM SHA-256: `cc302d56c00bdc3b9349ef9fa9811e7213b9ab9ab2e5536e69c727ddfea3cc4a`.

Method, limitations, and hashes: [Band0 HMMM validation v2](../games/PenguinLand/research/BAND0_HMMM_VALIDATION_v2.md).


## Isolated HMMM atlas runtime validation — 2026-11-17

**PASS — HMMM atlas test v5 in openMSX 21.0:**
- Generic `C-BIOS_MSX2_64K`: 64 KiB RAM, V9938, 128 KiB VRAM.
- Sony HB-F1: 64 KiB RAM, V9938, 128 KiB VRAM.
- 90/90 HMMM commands observed in native `vdpcmdtrace`.
- Final stage marker C200h=`0Ah`; remaining count C201h:C202h=`0000h`.
- R#1=`40h`; S#2=`0Ch` (CE=0).
- Physical VRAM page 0 and page 1 were each read back for 6,144 bytes. Both hashes match the source atlas exactly:
  `d11cd2b167b7b2e74bf5b53bbdb9b49d2e9b18c9f1ca35cf5d531775cc6ed61b`.

The earlier HMMM test v2 runtime attempt did not complete: only 16 HMMM commands were traced and the display remained disabled. v5 adds stage/count markers, keeps VBlank interrupts disabled around status-register-2 polling, writes key VDP registers directly, and enables display by a direct R#1 update. The exact v2 stop cause has not been isolated.

The Sony HB-F1 run also validates the bank-aware alternative BIOS LDIRVM branch in this test context: FCAFh=`05h`, FAFCh=`04h`, FAF6h=`00h` select the 079Ch branch; R#14=`02h` and page-1 readback matches the atlas. This does not validate the FAF6h-nonzero case or all BIOS states. See [HMMM atlas runtime validation](../games/PenguinLand/research/HMMM_ATLAS_RUNTIME_VALIDATION_2026-11-17.md) and [alternative LDIRVM path](research/BIOS_LDIRVM_ALTERNATE_PATH.md).

This is openMSX evidence only. The test does not validate 55-band streaming, complete game rendering, or physical MSX2 hardware.

## BIOS LDIRVM banking limitation

The Sony HB-F1 BIOS LDIRVM vector 005Ch jumps to 0780h. In the normal transfer path, 0780h calls 07F4h, which explicitly writes R#14=0 before programming the 14-bit VRAM address. Runtime values FCAFh=00h and FAFCh=00h select this path.

Passing DE=8000h therefore does not select bank 2 in this path. The alternative branch at 079Ch appears to derive R#14 from the destination address, but has not yet been functionally tested; see [alternative LDIRVM path analysis](research/BIOS_LDIRVM_ALTERNATE_PATH.md). Use the direct VDP backend for banked transfers until that path is validated. Full disassembly and evidence: [BIOS LDIRVM banking analysis](research/BIOS_LDIRVM_VRAM_BANKING.md).

## Penguin Land code analysis

Research journal v28 identifies:
- C115h as previous input state, C113h as current input state, and C114h as the intersection/held state.
- C17Dh as a software restart/return-to-initialization request.
- Routine 2B96h as a conditional countdown-to-decimal-display service; the counter's semantic unit and exact cadence are not yet established.

Remaining analysis includes input-mask consumers, C2A7h writers, the consumers of C90Bh/C94Bh, and the conditions controlling C110h.

The 45E2h CRAM upload call at 4573h is statically guarded by C10Eh!=0 and
C1B2h==0. C1B2h/C1B3h form a latch/countdown pattern; the exact semantics and
runtime values remain unknown. Gearsystem run 43990771808 did not reach 4573h
during the tested 12-second Round 01 window, while the 00D8h control breakpoint
was hit on the first poll. See [45E2h call-site gating analysis](../games/PenguinLand/research/PALETTE_45E2_CALLSITE_GATING_2026-11-17.md).


## Immediate priorities

1. Inspect the alternative BIOS LDIRVM path at 079Ch.
2. Apply the validated page-2/page-3 RAM mapping sequence to the 55-band runtime ROM, then extend the band0 regression to the remaining level bands and verify the 55-band streaming/ring-buffer schedule.
3. Continue the ROM control/input trace and add regression tests.
4. Audit status-register selection and interrupt concurrency in the VDP backend.


## Library inventory correction — 2026-11-13

The z88dk 2.5 source archive is present in the user Library at `/SMS2MSX/z88dk-src-2.5.tgz` (58,950,343 bytes), contrary to the earlier recovery paragraph above. The prior search was incomplete. Raw-byte materialization is currently blocked by the Files interface, so archive checksum, source contents and a fresh build remain unverified. The existing “z88dk unavailable” statement should be read as “not restored into this execution environment”, not “absent from Library”. See [next-session handoff](../NEXT_SESSION.md).


## Sony HB-F1 page-3 RAM remap diagnostic

A standalone diagnostic now validates the Sony HB-F1 page-3 RAM mapping on openMSX 22.0. The first attempt exposed that page 2 was mapped to primary slot 0 (FCC7h=00h), so moving SP to BFF0h there corrupted the ENASLT return address. The corrected sequence first maps page 2 to expanded slot 3.3 using ENASLT (A=8Fh, HL=8000h) while the original stack remains in page-3 RAM, then moves SP to BFF0h and maps page 3 to slot 3.3 (HL=C000h). The probe verifies two complementary 8-byte patterns and publishes a 21-byte result block.

**PASS — openMSX 22.0 / Sony_HB-F1:** ROM Build #15 (run 43617937989) and Diagnostics #16 (run 43618023233). Result block: `a55af4f013273b4d5f617589ecd8c4b2a09e8a765a`; SHA-256: `434240033d0572cbd7ed0274710dd88a570ff2d7f403de726767cd8128317f4c`. RSLREG=F4h; SLTTBL[3] shadow FCC8h=F0h. This is emulator-only evidence and does not yet validate the 55-band HMMM runtime. See [Sony HB-F1 page-3 slot remap diagnostic](research/SONY_HB_F1_PAGE3_SLOT_REMAP.md).


## Generic MSX2 and Sony HB-F1 CI validation — 2026-11-14

**PASS — ROM Build #23** (`43621816768`) and **PASS — openMSX Diagnostics #24** (`43622335641`), source commit `3770283794c15fba5d023492d10a63923ae61822`.

Generic `C-BIOS_MSX2_64K` profile under openMSX 22.0:
- 64 KiB main RAM, V9938, 128 KiB VRAM profile guard: PASS.
- C-BIOS main/logo/sub-ROM SHA-1 verification: PASS.
- ROM2 boot/load: PASS.
- SCREEN 5 CPU readback and HMMM destination readback: both `31425364758697a8`, PASS.
- VRAM bank 0 signature `1011121314151617` and bank 2 signature `8081828384858687`, independent and exact: PASS.

Sony HB-F1 page-3 RAM remap probe in the same diagnostics run: PASS; RSLREG=F4h, FCC8h=F0h, expected primary 3 / secondary 3.

Evidence artifacts: generic profile `sms2msx-msx2-reference-profile-24` (ID `14124343156`); Sony diagnostics `sms2msx-openmsx-diagnostic-24` (ID `14123829855`). Emulator-only evidence; no physical machine test. The Philips NMS 8250 is not in the immediate test sequence.

Detailed report: [Generic MSX2 reference profile validation](research/GENERIC_MSX2_REFERENCE_PROFILE_VALIDATION_2026-11-14.md).


## Generic RAM slot discovery regression — 2026-11-14

**PASS** — ROM Build #25 (`43622854418`), Diagnostics #26 (`43622923232`), source `922035d0e6a869603849fbbc33f71683941870b6`.

The generic probe derives the active page-3 RAM slot from `RSLREG`, `EXPTBL` and `SLTTBL`; no Sony-specific slot ID is compiled into the probe. On `C-BIOS_MSX2_64K`, it detected slot `8Bh` (primary 3 / secondary 2), remapped page 2 from `01h` to `8Bh` via `ENASLT`, preserved page 3, and moved the stack to `BFF0h`. RAM write/read/restore and signature checks passed.

Evidence artifact: `sms2msx-msx2-reference-profile-26` (ID `14125101904`). Detailed result and limitations: [validation report](research/GENERIC_MSX2_REFERENCE_PROFILE_VALIDATION_2026-11-14.md).

This probe trusts the BIOS-selected page-3 slot as the RAM candidate and verifies it; it does not scan arbitrary slots. A cross-profile attempt on Sony HB-F1 did not produce the result marker and has been removed from Sony CI. The dedicated OEM page-3 remap test remains the Sony check; a general RDSLT/WRSLT RAM search is future work if needed.


## Clean CI matrix rerun — 2026-11-14

**PASS — ROM Build #28** (`43623508863`) and **openMSX Diagnostics #29** (`43623575079`).

- Generic MSX2 reference job `132534387431`: PASS (boot, SCREEN 5/HMMM, VRAM bank isolation, generic page-3 RAM candidate detection).
- Sony HB-F1 dedicated OEM job `132534387189`: PASS (page-3 remap).
- Artifacts: generic `sms2msx-msx2-reference-profile-29` (ID `14125013522`); Sony `sms2msx-openmsx-diagnostic-29` (ID `14125103075`).

Diagnostics #28's experimental attempt to run the generic page-3 probe on Sony failed and was removed from that job; the supported matrix is green again with the generic probe restricted to the reference profile and the dedicated Sony OEM probe retained. Details and limitations are in the [validation report](research/GENERIC_MSX2_REFERENCE_PROFILE_VALIDATION_2026-11-14.md).


## HMMM command generator structural tests — 2026-11-14

Added a host-side Python regression suite for `tools/generate-hmmm-command-band.py`, invoked by the ROM Build toolchain validation. ROM Build #29 (`43623779765`) passed: 5 tests in 0.060 s, covering all 55 bands, 3,520 records, 52,800 bytes, atlas bounds, exact per-band destination coverage, ring wrap, metadata masking and invalid inputs.

openMSX Diagnostics #30 (`43623875367`) also passed on both supported profiles: generic MSX2 reference and Sony HB-F1 dedicated OEM probe.

This is structural host validation using synthetic tilemap data, not a re-run of the real archived Penguin Land assets and not runtime HMMM execution. The real 55-band runtime remains the next major task and is blocked on the original asset/checkpoint archives.


## Penguin Land assets located — 2026-11-14

The previous statement that the Penguin Land archives were absent was incorrect. A Library audit found the exact files:
- `/SMS2MSX/SMS2MSX_PenguinLand_CHECKPOINT_v15_2026-11-12.zip` (31,062,358 bytes).
- `/SMS2MSX/BAND0_DIRECT_UPLOAD_VALIDATION_v1.zip` (10,059 bytes).

Files currently denies raw-byte materialization for these two Project files. This does not mean the files are missing. A raw-accessible checkpoint v10 and the separate runtime asset/command-plan archives were recovered.

From checkpoint v10, the 6,144-byte atlas, 7,040-byte compact tilemap, 2,880-byte pattern pack and 52,800-byte 55-band command stream were extracted. Re-generation from the real compact tilemap reproduces the full archived command stream byte-for-byte (SHA-256 `210a213b68477c8d879f43aee563edec4c3b35995a6015ef275fb81964e6cc44`); band 0 slice SHA-256 `a2f39457c7cf0e89a94d4101a5299eb38f276457d5df9ab84037d3f067dd04da`.

GitHub stores the generator and validation reports, not the copyrighted game binary assets. The repository's v2 band0 report records 64/64 commands and 2,048/2,048 bytes exact; the Library v1 report records the earlier 184-byte mismatch and is superseded by v2.

The actual 55-band Z80/V9938 runtime test is still outstanding, but the core input assets are available from checkpoint v10; implementation can proceed without waiting for the inaccessible v15 raw archive.


## Penguin Land Level 1 — real 55-band V9938 runtime — 2026-11-14

**PASS — actual Library assets executed on the generic MSX2 reference profile.**

ROM Build #64 (run 43629993472) and openMSX Diagnostics #65 (run 43630083948), source commit 622fb0f862febc689f751ee0092f02c9446fefb4.

The private Library archive Level1_V9938_runtime_assets_v1.zip is preserved byte-for-byte as a base64 fixture at games/PenguinLand/assets/Level1_V9938_runtime_assets_v1.zip.b64. The build creates a second ROM containing the actual 90-pattern bank and 32×110 compact tilemap; the generic openMSX job runs this ROM.

Runtime result on C-BIOS_MSX2_64K / openMSX 22.0:
- 55 bands / 3,520 HMMM commands executed.
- 112,640 destination bytes read back through the VDP CPU port.
- 0 mismatches; no first bad band or tile.
- ROM SHA-256: 2b5ae096aef12d6b79fd651c323051e40d37aed86ba61bb2c5207dea2fc02b0c.
- Result block SHA-256: 10113c91d2c30b53bc8ec6ff7a9f7ea38eae153b956211f3b8dc2330053991e9.

The probe derives the page-3 RAM slot from RSLREG/EXPTBL/SLTTBL, maps page 2 to that slot with ENASLT only when needed, and relocates SP to BFF0h before entering C. S#2 is selected once and CE is polled directly, following the previously validated V9938 command path.

The same diagnostics run passed SCREEN 5/HMMM readback, VRAM bank isolation, generic page-3 RAM discovery, and the dedicated Sony HB-F1 OEM page-3 remap job. Evidence artifacts: generic sms2msx-msx2-reference-profile-65 (ID 14127208988), Sony sms2msx-openmsx-diagnostic-65 (ID 14127577285).

This supersedes the earlier statements above that the real 55-band runtime was outstanding or blocked on unavailable assets. The v15 checkpoint and historical band0 archive remain found in the Library but are not needed for this runtime test.

**Remaining scope:** the test validates the actual atlas/tilemap HMMM copy path and ring geometry, not the live scrolling scheduler, frame-by-frame preload/update timing, the 8-commands/frame budget, sprites, palette integration, complete game runtime, or physical MSX2 hardware. Next: integrate the corrected 16-band preload/update schedule into the game runtime and measure HMMM timing.


## Penguin Land Level 1 — corrected 55-band streaming scheduler — 2026-11-14

**PASS — corrected real-asset mapping and four-command VBlank budget.**

The earlier 55-band runtime section above is superseded. Its verifier used a tilemap byte offset of band × 2 × 32 instead of band × 2 × 32 × 2. That made the comparison for bands after band 0 reference the wrong tilemap rows. The previous zero-mismatch claim must not be used as proof of correct 55-band mapping.

A reusable scheduler is now implemented:
- games/PenguinLand/runtime/level01_stream.h
- games/PenguinLand/runtime/level01_stream.c
- games/PenguinLand/runtime/README.md

It queues preload bands 0..15, then accepts sequential scroll-step requests n=1..39, loading world band 15+n into slot (15+n)&15. It bounds each pump call to the caller-specified command budget and polls VDP S#2 CE.

The corrected verifier now uses the full two-byte tilemap-entry stride. It also synchronizes on V9938 S#0 bit 7 for VBlank and checks the HMMM batch deadline before diagnostic VRAM readback.

### Measured result

ROM Build #89 (43632385213) and openMSX Diagnostics #90 (43632484155) passed on source commit ff03b1412c9436a2496637bff21433b7456a44f4.

- Generic C-BIOS_MSX2_64K / openMSX 22.0: PASS.
- Sony HB-F1 dedicated OEM compatibility job: PASS.
- 55 bands, 3,520 HMMM commands.
- 112,640 destination bytes compared; 0 mismatches.
- Initial preload: 16 bands.
- Four HMMM commands per VBlank-synchronized pump call.
- 880 scheduler pump calls.
- 0 HMMM-batch VBlank overruns.
- ROM SHA-256 9b38e5e69caeed7fb527debe986d2db3bd8383aea1673a52f42390692a35b4c5.
- Result-block SHA-256 e39969b7d42d521dda614628c91beeb32733d54f00cb3196e190669c72c4a55c.

An eight-command budget was also measured: 184 VBlank overruns in 440 pump calls. Keep four commands as the current measured safe baseline; do not assume eight is viable.

The 880 count is pump invocations, not total elapsed frames, because the diagnostic readback phase can consume additional frames between pump calls. The deadline check measures only the HMMM batch.

Generic artifact: sms2msx-msx2-reference-profile-90 (ID 14129076365).
Sony artifact: sms2msx-openmsx-diagnostic-90 (ID 14128886524).

### Remaining scope

The V9938 atlas/tilemap copy path, 16-slot ring preload and sequential band update requests are validated in openMSX. The repository still lacks the complete game engine/scroll renderer. Integration with the actual scroll-position state machine, prefetch distance versus game scroll speed, sprite/palette integration and physical MSX2 validation remain open.


## Penguin Land Level 1 — independent live vertical-scroll benchmark — 2026-11-15

**PASS — both generic MSX2 and Sony HB-F1 profiles.** The scheduler module
was consumed unchanged by a new independent scrolling ROM. Full report:
`docs/research/PENGUINLAND_VERTICAL_SCROLL_BENCHMARK_2026-11-15.md`.

ROM Build #95 (run 43653750454) and openMSX Diagnostics #96 (run 43653821646)
passed on source commit `8de506abdcfdb662eec5b84b5f4a69d040bc8a9d`.

- Generic `C-BIOS_MSX2_64K` (64 KiB RAM / V9938 / 128 KiB VRAM): PASS.
- Sony `Sony_HB-F1`: PASS.
- Both profiles: 55 bands / 3,520 HMMM commands in every speed scenario.
- Both profiles: zero VBlank overruns and zero scheduler faults.
- Sustainable rates: 0.5 and 1.0 pixels/frame.
- Unsustainable rates: 1.25, 1.5 and 2.0 pixels/frame, with first exposed
  world bands 19, 17 and 16 respectively.
- Minimum ready ring slots during scrolling: 15.

The benchmark uses V9938 R#23 for vertical display scrolling, checks the
generation of every visible ring-buffer band each frame, and refuses to
overwrite a slot while it is visible. It is an isolated scheduler-consumer
test, not the full game renderer.

The current four-HMMM/frame budget therefore supports at most 1 pixel/frame
sustained scrolling. At that rate it uses all four HMMM commands every frame;
there is no spare HMMM budget for sprites or other VDP work. If the original
game scrolls faster, optimize the per-band transfer plan rather than simply
raising the command budget: eight commands/frame previously caused 184
VBlank overruns in 440 calls.

CI evidence:
- Generic artifact `sms2msx-msx2-reference-profile-96` (ID 14137850831).
- Sony artifact `sms2msx-openmsx-diagnostic-96` (ID 14137870401).
- Scrolling ROM SHA-256 `915627766c89352428bb49989fd183f0c0298db4f0c348380a0595f57cdb2356`.
- Result block SHA-256 `785b60a750ab8926933870a422295a9326818a1d5b13fb8b7ad39eb076d3b483`.

This supersedes the prior next-step notes that the live scrolling benchmark
was still outstanding. Physical hardware validation remains open.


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

## CPU-stream scanline renderer — 2026-11-15

The Level 1 CPU-stream path has been measured separately from the HMMM band scheduler. It synthesizes one 128-byte SCREEN 5 scanline from the compact tilemap/packed pattern data and transfers it to the V9938 with OTIR into a 256-line page-0 ring.

**Baseline result: PASS — openMSX 22.0, Diagnostics #110, run `43673946366`, source commit `75a3b360f3cb4d10d9fcb3c808e220b4fb07f2ea`.** Both the generic `C-BIOS_MSX2_64K` profile and Sony `HB-F1` completed:
- 2 px/frame: 334 frames, zero deadline misses, zero overruns, zero final-ring byte mismatches.
- 4 px/frame: 167 frames, zero deadline misses, zero overruns, zero final-ring byte mismatches.
- Both profiles produced the same 40-byte result-block SHA-256: `b7f9333f62dce8b6816ca9cade6cb51138eef7af2286c0d3d6432316a2289867`.

The scanline generator, OTIR routine, ring prefill, VBlank synchronization, R#23 update and active-display upload have now been extracted into `games/PenguinLand/runtime/level01_cpu_stream.c/.h`. The CPU-stream benchmark now calls this runtime module; the build script links it, and the runner asserts both speeds. The extraction/refactor commits are on `main`. **Post-extraction validation: PASS** — ROM Build #123 (`43702747030`) and Diagnostics #124 (`43702828951`), source commit `45e64120943d2b61013ae9e3333f6a1f4a632cf0`. Both generic `C-BIOS_MSX2_64K` and Sony `HB-F1` jobs passed at 2 and 4 px/frame. Both profiles produced ROM SHA-256 `dc1cf91e1a8b555886c135c2ea5eaa60dd3bac8d0123bf5ea32dcf3f840ad869` and identical 40-byte result-block SHA-256 `b7f9333f62dce8b6816ca9cade6cb51138eef7af2286c0d3d6432316a2289867`; zero overruns, deadline misses and pixel-byte mismatches in both scenarios.

The CPU-stream module is an alternative to the existing HMMM band scheduler. It is synchronous and owns the VDP timing window; the caller must prevent concurrent VDP access/status-register changes during a step. It is not yet connected to a complete playable game loop. No physical MSX2 validation is claimed. Detailed measurements, API and limitations: [CPU-stream validation report](../games/PenguinLand/research/CPU_STREAM_SCROLLING_VALIDATION_2026-11-15.md).


## Penguin Land CPU-stream runtime extraction — post-extraction validation PASS (2026-11-15)

The extracted `games/PenguinLand/runtime/level01_cpu_stream.c/.h` has passed its own compiled ROM and openMSX regression; this supersedes the earlier pending-validation note above.

- ROM Build #123: run `43702747030`, success.
- openMSX Diagnostics #124: run `43702828951`, success.
- Tested profiles: generic `C-BIOS_MSX2_64K` (64 KiB RAM / V9938 / 128 KiB VRAM) and secondary Sony `HB-F1`.
- Source commit tested: `45e64120943d2b61013ae9e3333f6a1f4a632cf0`.
- CPU-stream ROM SHA-256 on both profiles: `dc1cf91e1a8b555886c135c2ea5eaa60dd3bac8d0123bf5ea32dcf3f840ad869`.
- Identical 40-byte result-block SHA-256: `b7f9333f62dce8b6816ca9cade6cb51138eef7af2286c0d3d6432316a2289867`.
- 2 px/frame: 334 frames, 256 bytes uploaded per streaming frame; zero overruns, deadline misses and pixel-byte mismatches.
- 4 px/frame: 167 frames, 512 bytes uploaded per streaming frame; zero overruns, deadline misses and pixel-byte mismatches.
- The independent HMMM scrolling benchmark also passed on both profiles.

The validation is openMSX evidence only. No claim is made about physical V9938 timing margins.

### Current integration boundary

The repository contains the standalone HMMM and CPU-stream rendering modules and their benchmark consumers, but no complete playable Penguin Land game loop or player/camera implementation to connect them to. The integration task therefore cannot be implemented as a simple call-site patch: first add or recover the game-loop/player/camera layer, then define VDP ownership and frame ordering around the synchronous CPU-stream call. Do not fabricate game state or use benchmark code as a substitute for the real game.

Next: inspect/recover the original Penguin Land game-loop and scroll-state behavior from the SMS ROM/disassembly, then design the MSX2 game adapter around that evidence. Keep HMMM intact as an alternative. Physical MSX2 validation remains outstanding.

Evidence report: [CPU-stream scrolling validation](../games/PenguinLand/research/CPU_STREAM_SCROLLING_VALIDATION_2026-11-15.md).


### Original SMS scroll behavior — control-flow analysis completed

Static analysis of the original Penguin Land SMS ROM now establishes:
- Normal camera-follow path: **2 px per main-loop frame**, gated by the Y coordinate at `C440h+6 >= 51h`.
- Separate transition/streaming path: **1 px per frame while Down is held**, selected by `C15Dh=2`.
- Input state `C113h` is derived from the active-low SMS controller port `DCh`; bit 1 is Down.
- The main-loop scroll update occurs after the frame ISR writes the current scroll value to SMS VDP R9, producing a one-frame pipeline offset.

The anchor record's exact actor identity remains under investigation. The `C186h` area is a five-slot timed VRAM/tile-animation queue serviced by the frame ISR; the `0131h` transition predicate checks only its first four entries. The fifth-slot exclusion and the meaning of `C15Dh=2` remain unresolved. This is static ROM analysis, not live-emulator or physical MSX2 validation.

Report: [Original SMS scroll-control flow](../games/PenguinLand/research/ORIGINAL_SMS_SCROLL_CONTROL_FLOW_2026-11-15.md).


### Automated investigation pipeline and corrected actor model — 2026-11-15

The original ROM analysis now has a repeatable local validator: `tools/validate_penguinland_sms.py` (61/61 checks pass on the external ROM; a deliberate mutation is detected). The ROM itself is not stored in Git.

Actor dispatch has been corrected: `C400h` state 1 -> `0CC0h`, state 2 -> `0D05h` (player/input candidate); `C440h` states 11h–14h -> `1491h/14F0h/162Bh/1734h`. State 13h checks collision against C400h. Therefore C440h is a distinct secondary object, and the camera scroll gate reads its Y coordinate at C446h. Its most likely the movable egg objective; high-confidence hypothesis pending visual confirmation.

The existing openMSX Diagnostics #134 run (43715217695) passed on both generic MSX2 and Sony HB-F1 profiles, including 2/4 px/frame CPU-stream and HMMM tests. No SMS ROM runtime trace is claimed: a scriptable SMS emulator is still needed. See [investigation pipeline](../games/PenguinLand/research/INVESTIGATION_PIPELINE_2026-11-15.md) and [corrected ROM control-flow report](../games/PenguinLand/research/ORIGINAL_SMS_SCROLL_CONTROL_FLOW_2026-11-15.md).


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

## Projection bar: clarified behavior from second user clip (2026-11-15)

The second user clip and explicit clarification establish:
- Egg/bar vertical separation is approximately constant during normal egg movement.
- The separation varies during the egg's fall.
- After landing, the bar moves vertically to restore the normal separation.

This supersedes the earlier tentative idea that the bar is merely a marker fixed near a lower receiving surface. Treat it as a distinct visual subsystem with state-dependent vertical positioning. The implementation (sprite/SAT, tile/VDP overlay, or computed effect) and exact motion law remain unproven. Next investigation: frame-level Y tracking, X/blink correlation, and runtime correlation of marker writes with egg fall/impact.

## Framework direction — dual objective

SMS2MSX has two concurrent objectives: deliver faithful individual SMS-to-MSX2 ports and extract a reusable framework that makes later ports easier. Penguin Land is the first real-world pilot, not the universal model for all games. Keep game-specific state machines, physics, actor semantics, level data and quirks in its adapter; keep only proven reusable services in the shared core; isolate V9938/MSX2-specific implementation in the backend. See [FRAMEWORK_ARCHITECTURE.md](FRAMEWORK_ARCHITECTURE.md).

The projection bar investigation must therefore produce both a Penguin Land behavior specification and an explicit framework assessment. Do not promote a generic landing-projection feature until the original behavior and its implementation are understood and a reusable primitive is justified.


## Shared SMS analysis environment — Gearsystem (2026-11-15)

Gearsystem 3.9.25 is now provisioned in GitHub Actions through the shared SDL3/Gearsystem composite action. The ROM registry and staging tool are generic across games; the default fixture is a redistributable 32 KiB SMS ROM. The dedicated Gearsystem MCP Lab and general Toolchain CI both pass.

The strengthened smoke test verifies more than MCP command acceptance: Right held/released produces `$F7/$FF` at SMS port `$DC` and RAM `$C000`; Button 1 held/released produces `$EF/$FF`. `get_input_state`, input trace entries and WRAM reads agree. This validates scripted player input and its observable effect on the emulated Z80 program. It is a synthetic-fixture result, not yet a Penguin Land gameplay result. See [Gearsystem integration](GEARSYSTEM_INTEGRATION.md).

## Latest generic openMSX profile revalidation

A later openMSX Diagnostics run (`43754058685`) exposed a defect in the generic profile boot script: its delayed Tcl callback passed screenshot and exit as one command name. The script has been changed to schedule the screenshot and exit separately and to use SDL's dummy audio driver. The fix is committed as `338528f177e46c259be94f9df8dd78f33859b17a`. The subsequent Diagnostics run `43754496509` passed the generic profile boot step; SCREEN 5 HMMM/VRAM regressions and scrolling benchmarks remain in progress. The earlier SCREEN 5/HMMM and VRAM bank probes remain separate prior results.

 
## Final validation update — 2026-11-15

Run [`43754496509`](https://github.com/erebos007/sms2msx-/actions/runs/43754496509) completed with success for both diagnostic jobs:
- Generic MSX2 64 KiB RAM / 128 KiB VRAM: boot, SCREEN 5 HMMM and VRAM-bank regressions, page-3 RAM slot/stack test, vertical scrolling benchmark, CPU-stream scrolling benchmark, evidence publication.
- Sony HB-F1: BIOS setup, page-3 probe, vertical scrolling benchmark, CPU-stream scrolling benchmark, evidence publication.
- Artifacts: `sms2msx-openmsx-diagnostic-193` and `sms2msx-msx2-reference-profile-193`.

This closes the immediate regression caused by the boot-script fix. The next step should inspect the actual benchmark reports/artifacts for numerical results and compare the generic profile with HB-F1, rather than relying only on job success. Then resume Gearsystem MCP capability inventory and build the reusable Scenario Engine before starting game-specific Penguin Land scenarios.

The guide audit is durable at `docs/research/PENGUIN_LAND_PORTING_GUIDE_REVIEW_2026-11-15.md`; its key decisions are preserved above. No code from the guide should be integrated wholesale.

## Gearsystem / Chimera dynamic reference workflow — 2026-11-16

Chimera Nightly 2026-11-15 with the Gearsystem core is operational on the user's Windows x86-64 machine. The user can load Penguin Land and record keyboard gameplay after enabling TAStudio **Mode enregistrement**. This was the cause of the apparent input lock; the existing keyboard bindings were not the fault.

First startup movie and MP4 were received and inspected. The project pins Gearsystem core commit `fbd5a45f9737955bfceb209f56d8d33408698a18`, SMS system, BIOS disabled and ROM SHA-1 `8762239C339A084DFB8443CC38515301476BDE28`. The MP4 is 1496 frames at 59.9227 fps (~24.965 s). Title/menu, transition and gameplay are visible. The TAS input stream contains three pulses in one player-1 button column; exact semantic mapping still requires validation. Details and hashes: [Chimera TAS START01 capture](../games/PenguinLand/research/CHIMERA_TAS_START01_2026-11-16.md).

**Status:** Chimera capture path demonstrated; movie-to-CI scenario conversion and semantic input decoding are not yet implemented. This is exploratory evidence, not a regression test.

## Chimera TAS / START01 formal decode (2026-11-16)

- Both uploaded START01 files were still accessible; their SHA-256 values match the existing report.
- Inspected official Chimera project/parser source and the exact pinned core package commit \`fbd5a45f9737955bfceb209f56d8d33408698a18\`, with Gearsystem submodule \`40b8eebab53007c976eb29755b1ef7925140c37f\`.
- Three recorded input pulses are P1 Button 1: frames 686–697, 809–820, 1165–1172. Adapter mapping: Button 1 → Gearsystem Key_1/SMS bit \`0x10\`; Button 2 → Key_2/\`0x20\`.
- The project has \`port1=pad\`, \`port2=pad\`; its analog device paths are inactive. Preserve the axes, do not interpret them as player movement.
- Input stream: 1,497 rows (0..1496); MP4: 1,496 frames (0..1495). The first two press transitions visually align at identical indexes; row 1496 has no video frame. First sampled gameplay frame is 1222.
- Added \`tools/chimera_input_inspect.py\` and four unit tests; all pass.

**Open discrepancy:** prior gameplay notes say Button 2 opens Round Select, but START01 records Button 1 there. Keep the conflict and use an isolated A/B test.

**Not done:** no generic converter, no START01 Gearsystem replay, no gameplay regression and no CI change/run in this pass. Full decode: [START01 research](../games/PenguinLand/research/CHIMERA_TAS_START01_2026-11-16.md).

## Chimera → Gearsystem compiler and START01 scenario (2026-11-16)

- Added generic \`tools/chimera_to_gearsystem.py\`. It requires the matching core config, supports SMS P1/P2 pad directions and Buttons 1/2, preserves raw analog samples in a sidecar, and rejects active unsupported console/analog inputs.
- Added four compiler tests. Combined Chimera parser + compiler suite: 8 tests passing locally.
- Compiled START01 to \`games/PenguinLand/scenarios/start01-chimera-replay.json\`: 20 scenario steps, exactly 1,497 emulated frames, with screenshots at the boundaries around all three input pulses and after the terminal frame.
- Registered the new replay as the Penguin Land scenario profile. The private ROM Release asset exists and matches the registered 131,072-byte SHA-256.
- Updated the scenario runner result vocabulary: \`execution_completed\` means the MCP scenario steps ran; \`gameplay_validation=not_evaluated\` and \`assertions=[]\` make clear that no gameplay behavior is proven.
- Frame-zero alignment after \`debug_reset\` remains an assumption until the first actual replay confirms frame counters and visual checkpoints.

**Next:** inspect the Actions run triggered by this commit; review all seven screenshot checkpoints against Chimera; verify the frame alignment; then run the isolated Button 1/Button 2 A/B probe. Do not call the replay a gameplay regression PASS.

## START01 Gearsystem replay result (2026-11-16)

- CI run [43874542797](https://github.com/erebos007/sms2msx-/actions/runs/43874542797) completed successfully. Gearsystem 3.9.25 provisioned, private ROM hash verified, MCP smoke passed, START01 scenario completed, artifact uploaded and ROM removed.
- Scenario report: \`execution_completed\`, 1,497 frames, seven PNGs, \`gameplay_validation=not_evaluated\`, no assertions.
- Reviewed all seven screenshots. Pre-input capture at boundary N displays MP4 frame N-1: 686→685, 698→697, 809→808, 821→820, 1165→1164, 1173→1172. Final boundary1497 has no MP4 counterpart.
- This supports frame alignment and the input schedule; it does not establish gameplay correctness or first controllable frame.
- Artifact ID \`14228544429\`.

**Follow-up fix:** screenshot PNGs were saved but SHA-256 list was empty due to set/list mismatch. Runner now uses set insertion and records frame boundary/video frame index. A new CI run will verify the fix.

## Final START01 CI replay / artifact verification (2026-11-16)

Run [43875730113](https://github.com/erebos007/sms2msx-/actions/runs/43875730113) completed successfully on commit \`adcf1587e24be378135d7fe83fa58024d19cba91\`.

- Gearsystem 3.9.25 provisioning, private ROM staging and SHA-256 verification, MCP smoke, START01 replay, artifact upload and ROM cleanup all succeeded.
- 20 scenario steps; 1,497 emulated frames; seven PNG captures.
- Report: \`execution_completed\`; \`gameplay_validation=not_evaluated\`; no assertions.
- Downloaded artifact \`gearsystem-mcp-43875730113-1\` (ID \`14229636683\`). All seven per-file SHA-256 entries match the seven PNG files exactly. One duplicate digest is expected: the boundary-698 and boundary-809 screenshots show the same Round Select state.
- Frame-boundary/video mapping is recorded and visually corroborated: 686→685, 698→697, 809→808, 821→820, 1165→1164, 1173→1172; final boundary1497 has no MP4 frame.

**Next:** isolated Button 1/Button 2 A/B test, then internal state inspection for gameplay control handoff. This is still not a gameplay correctness PASS.

## Penguin Land multi-scenario CI profile (2026-11-16)

- Added manifest \`scenario_profiles[]\` support and generic workflow iteration. Each scenario writes to its own artifact subdirectory; legacy \`scenario_profile\` remains supported.
- Penguin Land now runs both the Chimera START01 replay and the isolated Round Select input matrix on each Gearsystem MCP Lab execution.
- The attempted temporary manifest switch for an A/B-only run was cancelled before execution; the multi-profile workflow replaces that workaround and restores a stable default manifest.
- Neither scenario is currently a gameplay assertion suite. Their outputs are evidence for later classification and explicit assertions.

## Gearsystem multi-scenario CI — 2026-11-16

The Penguin Land ROM registry contains two scenario profiles:
- START01 Chimera replay (1,497 input rows; replay execution, no gameplay
  assertions).
- Round Select isolated input probe (baseline plus Up, Down, Left, Right,
  Button 1, Button 2 and Start captures; exploratory, no gameplay assertions).

A staging defect that dropped `scenario_profiles[]` before the workflow runner
was corrected in `b30e3b4526800228f19c6f367140fa7db50e90ef`. The staging metadata
now carries both the legacy singular field and the plural list. The workflow
already iterates over the plural list and writes each scenario into a separate
artifact directory. A scenario evidence contract is documented in
`games/PenguinLand/scenarios/README.md`.

**Post-fix Actions validation remains unconfirmed.** The last inspected run
`43876356247` contained only START01 and predates the staging fix. The
available GitHub connector did not expose push-triggered run listing in this
session, and the queried commit status had no entries. Do not claim the
two-scenario CI test passed until a post-fix artifact contains both
`start01-chimera-replay` and `round-select-input-probe` reports. Even then,
the reports' `gameplay_validation=not_evaluated` and empty assertions mean
only scenario execution is established, not gameplay correctness.

## Penguin Land ROM asset provenance — 2026-11-16

The checked-in `games/PenguinLand/ASSET_INVENTORY.md` records initial ROM-to-SMS-VDP transfers, palette tables, historical Library asset families and extraction gaps. The initial VDP blocks and all six CRAM source tables have now been regenerated byte-exactly from the pinned ROM. Five CRAM tables are in fixed bank 0; the 45E2h table is mapped to bank 1 by high-confidence static inference, with runtime confirmation pending.

The 6,144-byte HMMM atlas and 2,880-byte compact CPU-stream pack are now proven to contain identical 90 patterns after unpacking the atlas with a 128-byte SCREEN 5 scanline stride. The 6,144-byte size is explained by full-width scanline layout plus zero-filled right-half/unused slots. The packer and layout manifest are checked in. Library journal v28 has been recovered; checkpoint v15 exists but raw-byte materialization is not authorized in the current Project context.

## Penguin Land initial ROM-to-VDP extraction — 2026-11-16

The original USA/Europe ROM was recovered from the Library and its size and
SHA-256 were checked against the pinned reference. The deterministic extractor
`tools/extract/penguinland_initial_vdp.py` now reproduces three initial VRAM
transfer blocks, five fixed-bank 32-byte CRAM upload tables, and the 96-byte
level-indexed palette triplet table. The tool refuses a ROM with a
different size/hash and emits per-block provenance and SHA-256 values.

Local validation:
- Nine host-side unit tests (5 initial-VDP + 4 HMMM-atlas packer): PASS.
- Full extraction against the pinned ROM: PASS.
- Initial name table: 768 entries, 171 unique pattern IDs (256–426), 74 H-flips,
  5 V-flips, no palette or priority flags.
- Generated partial 16 KiB VRAM image SHA-256:
  `7409420efbe56ab219e50eecf2ac62074f14eb0d35c64aaaa29c30ffe38fd95d`.

Expected hashes and provenance are recorded in
`games/PenguinLand/assets/initial_vdp_extraction_manifest.json`. The source
ROM and extracted binary payloads remain outside Git. The partial VRAM image
zero-fills unpopulated ranges; it is not a full runtime VRAM snapshot.

The 45E2h CRAM source is now mapped to physical offset 045E2h in bank 1 by high-confidence static inference: the load/call sequence resides in bank 1, which is the initial page-1 mapping, and no direct FFFEh mapper write was found. Runtime confirmation remains pending. Frame-by-frame CRAM mutation timing and runtime VDP upload correlation remain outstanding.

The initial VDP extractor is also integrated into the Gearsystem MCP Lab:
for Penguin Land, the runner verifies all extracted block hashes and
name-table/partial-VRAM statistics against the checked-in manifest before
starting the emulator scenarios. Only the JSON provenance report is retained
as an Actions artifact; ROM bytes and extracted binary slices are not
uploaded. Nine host-side tests (five initial-VDP and four HMMM-atlas packer) are now included in toolchain validation.
The post-change Actions run has not yet been inspected, so this CI integration
is implemented but not yet reported as CI-PASS.

The CRAM audit now resolves all six 32-byte source tables loaded via
`CALL 05C8h`. Five are in fixed bank 0; 45E2h is mapped to bank 1 by
high-confidence static inference because its `LD HL,45E2h / CALL 05C8h`
sequence is at physical 4570h in bank 1, the initial page-1 mapping. No direct
FFFEh mapper write was found. Runtime confirmation remains pending. The
extractor and expected manifest include all six tables and the mapping note.

## HMMM atlas layout proof — 2026-11-16

The earlier 6,144-byte versus 2,880-byte discrepancy is resolved. The
2,880-byte compact pack is tile-major; the 6,144-byte HMMM atlas is a
48-scanline SCREEN 5 slab with a 128-byte row stride. All 90 patterns were
extracted from the atlas using that stride and matched the compact pack
byte-for-byte. The 3,264-byte difference is exactly 3,072 bytes of zero-filled
right half plus 192 bytes for six unused slots.

The reverse packer is checked in at
`tools/extract/pack_level01_hmmm_atlas.py`; its expected hashes and layout
are pinned in `games/PenguinLand/assets/level01_hmmm_atlas_layout_manifest.json`.
The 6,144-byte atlas is also embedded byte-for-byte in the HMMM test v2 ROM
at offset 188. Its command table hash was independently verified.

The HMMM test v2 archive fixes the R#17 auto-increment setup to 20h (AII=0),
but its README explicitly says the ROM was not runtime-tested. This work
establishes static asset/layout correctness only. Runtime validation of the
test ROM and physical V9938 behavior remains open.

The ROM Build and Gearsystem MCP Lab results are now retrieved and inspected;
see the verified run records below. The workflow path filters were narrowed
in commit `7568ce95521aba7f448528f43a1c8206abbec246` so Markdown documentation
changes no longer trigger emulator/build runs. Relevant code, assets,
manifests and scenarios still trigger the appropriate workflows.

The 90 HMMM test v2 descriptors were independently decoded and all match the
expected source/destination tile-grid coordinates, 8×8 dimensions, R#45=00h
and R#46=D0h. The command table and embedded ROM payload hashes match the
archive manifest. No runtime HMMM execution has been performed in this
continuation.

## GitHub Actions evidence — 2026-11-16

The generic GitHub REST endpoint for repository workflow runs was used to
retrieve push-triggered runs; the earlier specialized wrapper limitation was
not a repository/Actions failure.

Verified run pair for commit `7aa600b2`:
- ROM Build run [43969833438](https://github.com/erebos007/sms2msx-/actions/runs/43969833438): SUCCESS. Job completed successfully; all five initial-VDP tests, all four atlas-packer tests, and five existing HMMM-band tests passed. Toolchain validation, Z80/MSX2 compilation and diagnostic ROM builds also passed.
- Gearsystem MCP Lab run [43969833433](https://github.com/erebos007/sms2msx-/actions/runs/43969833433): SUCCESS. Gearsystem 3.9.25 initialized, the pinned Penguin Land ROM hash was verified, the initial VDP extraction manifest was generated, and both registered scenario directories were present in artifact `gearsystem-mcp-43969833433-1`.

Artifact inspection confirmed:
- START01: 1,497 frames, 20 steps, 7 captures.
- Round Select Input Probe: 2,196 frames, 38 steps, 8 captures.
- Both reports say `execution_completed`, `gameplay_validation=not_evaluated`, and `assertions=[]`. These are infrastructure/execution PASS results, not gameplay PASS.

The host-side HMMM geometry probe also passed its 55-band/3,520-command model and 112,640-byte comparison. Its report explicitly scopes this as host-side geometry modelling, not V9938 execution. The test output includes both a synthetic fixture and the real Penguin Land assets; their reconstructed atlas hashes differ as expected because they are different inputs.

A later confirmation probe was added in commit `a1c14212`; its Gearsystem run is pending/in progress and must be inspected separately.

## openMSX runtime evidence — diagnostic run 262

The ROM Build success triggered
[SMS2MSX openMSX Diagnostics #262](https://github.com/erebos007/sms2msx-/actions/runs/43970079267).
Both jobs completed successfully on openMSX 22.0:

- Sony HB-F1 profile: page-3 slot probe PASS; Penguin Land HMMM scrolling
  benchmark PASS; CPU-stream scrolling benchmark PASS.
- Generic `C-BIOS_MSX2_64K` profile (64 KiB main RAM / 128 KiB VRAM): MSX2
  boot PASS; SCREEN 5 HMMM/VRAM bank regressions PASS; page-3 RAM slot probe
  PASS; HMMM scrolling benchmark PASS; CPU-stream scrolling benchmark PASS.

Sony HB-F1 HMMM ring-buffer benchmark, 3,520 HMMM commands:
- 0.5 px/frame and 1.0 px/frame: sustainable, zero unloaded-band exposures,
  zero VBlank overruns, maximum request wait 0.
- 1.25, 1.5 and 2.0 px/frame: correctly classified unsustainable; the test
  exposes unloaded bands, but reports zero VBlank overruns.

Sony HB-F1 CPU-stream benchmark:
- 2 px/frame for 334 frames / 668 px: sustainable, zero deadline misses,
  zero pixel-byte mismatches.
- 4 px/frame for 167 frames: same zero-miss/zero-mismatch result.

The generic MSX2 job independently passed the same HMMM and CPU-stream
scrolling benchmark suites. These are actual openMSX runtime validations of
the benchmark ROMs and 128 KiB VRAM profile. They do **not** mean the separate
HMMM atlas test v2 cartridge has been executed, nor that Penguin Land gameplay
has been ported/validated.


## Latest verified CI and dynamic input findings — 2026-11-16

- ROM Build [43976743959](https://github.com/erebos007/sms2msx-/actions/runs/43976743959), commit `a72d1471`: SUCCESS. The host validation ran 19 unit tests: five existing HMMM-band generator tests, five initial-VDP extractor tests, four HMMM atlas packer tests and five Gearsystem palette-trace analyzer tests. Toolchain verification, diagnostic ROM compilation, artifact staging and publication all passed.
- The preceding failure [43975587232](https://github.com/erebos007/sms2msx-/actions/runs/43975587232) was caused by one stale unit-test expectation (`high_static_inference`) after the manifest was upgraded to `high_runtime_mapping_confirmed`. The test was updated to assert the runtime mapper evidence; the subsequent ROM Build passed.
- Gearsystem MCP Lab [43976353057](https://github.com/erebos007/sms2msx-/actions/runs/43976353057), commit `f5245d5e`: SUCCESS. Artifact `gearsystem-mcp-43976353057-1` contains all six scenario reports: START01, Round Select input, Round Select confirmation, gameplay Button 1/Button 2, gameplay direction and palette/mapper trace. All six report `execution_completed`, `gameplay_validation=not_evaluated`, and empty assertions.

### Confirmed controller behavior from Gearsystem captures

- Round Select: Up advances 01→02; Down wraps 01→30; Left/Right and Start show no visible selection change.
- Button 1 and Button 2 both validate Round 01 and enter the level-presentation sequence. After the long presentation, either button as the third input starts gameplay; the 4-frame capture is black and the 30-frame capture is the actual level screen. The two resulting gameplay screenshots were pixel-identical.
- Once active gameplay has begun, Button 1 produces the jump animation; Button 2 produces the digging animation. This reverses the old working note, which had these assignments swapped. The observation agrees with the published game guide.
- Left and Right move Penguin in the expected directions. A 30-frame hold moves the sprite center approximately 24 pixels; a further 30-frame release interval shows roughly 6–7 pixels of additional travel, consistent with momentum/coasting.
- These are visual/dynamic observations, not yet assertion-backed gameplay PASS.

### Runtime CRAM and mapper trace

Gearsystem trace run [43974637675](https://github.com/erebos007/sms2msx-/actions/runs/43974637675) matched four extracted 32-byte CRAM tables by SHA-256: 0492h (twice), 1CB0h, 1E6Eh and 209Ah. The 3B67h and 45E2h tables remain unobserved.

The same trace records six-segment 8 KiB mapper layouts. Across all observed mapper writes, segments 002/003 for CPU window 4000h–7FFFh remained constant; writes to FFFFh changed the 8000h–BFFFh window. This dynamically confirms that Sega 16 KiB bank 1 remained mapped in the source window during the captured startup/level-entry sequence. The exact call at 4573h and upload of palette_45E2.bin are not yet confirmed.

The reusable report parser is `tools/analyze_gearsystem_palette_trace.py`, covered by five unit tests in ROM Build. A Gearsystem post-scenario step now emits `palette-trace-analysis.json`; its first artifact is pending inspection.

## Penguin Land SMS reference analysis — Gearsystem checkpoint 2026-11-17

Gearsystem MCP Lab #43991799130 and ROM Build #43991799127 both pass on commit `fd9e48eb9f60c5b4bbbbc7a99e94079962050c37`. Runtime gameplay sprite assertions remain partial: six pass; Button 2 terrain mutation is not evaluated.

The 45E2h palette call-site probe does not reach 4573h in the tested Round 01 window (118 polls); the 00D8h control breakpoint is hit on the first poll. Static gate analysis is recorded in `games/PenguinLand/research/PALETTE_45E2_CALLSITE_GATING_2026-11-17.md`: C10Eh nonzero and C1B2h zero are required. Runtime variable reads and continuous-startup breakpoint coverage remain pending. See `NEXT_SESSION.md` for the ordered recovery procedure.

This does not change the verified isolated HMMM atlas result and does not validate the complete 55-band streaming renderer.


## Environment authority correction — openMSX 22.0 (2026-11-17)

The authoritative pinned emulator is **openMSX 22.0**, not 21.0. This was integrated on 2026-11-14 and is confirmed by:
- `environment/manifest.json`: version 22.0, archive `openmsx-22.0-linux-x86_64-bin.zip`, SHA-256 `25b3ac129a98dc522537100b188f4cea6d494195ce40c9b4321636458e36c26e`;
- `environment/install-openmsx.sh`: official RELEASE_22_0 download and SHA-256 verification;
- `tools/env.sh`: default `OPENMSX_HOME=.tools/openmsx-22.0`;
- `.github/workflows/toolchain-ci.yml` and `.github/workflows/openmsx-diagnostics.yml`: cache key `sms2msx-openmsx-22.0-linux-v1` and installation/version verification;
- CI evidence recorded above for openMSX Diagnostics #262 (run 43970079267), PASS on generic `C-BIOS_MSX2_64K` and Sony HB-F1.

The isolated HMMM atlas v5 runtime report dated 2026-11-17 used openMSX 21.0. This is retained as exploratory evidence only and is not current-toolchain parity evidence. A repeat under 22.0 on both profiles is required before closing that validation. See `games/PenguinLand/research/HMMM_ATLAS_RUNTIME_VALIDATION_2026-11-17.md`.

## Gearsystem runner checkpoint — 2026-11-17

The shared scenario runner now supports asynchronous `continue_until_breakpoint` with bounded `debug_get_status` polling, PC/optional register checks, optional step-over, and timed controller press/release actions while polling. `docs/GEARSYSTEM_INTEGRATION.md` describes the contract. Penguin Land probe v4 reached its known control breakpoint 00D8h on poll 1 but did not reach target 4573h in 118 polls / 12 s. This validates the probe mechanism, not global unreachability of the target. Next: continuous run from reset with breakpoint preinstalled and timed controller input; inspect VRAM/name-table mutation for Button 2 separately.


## Latest Penguin Land reference analysis — 2026-11-17

Build and runtime regression:
- ROM Build #44077034873: PASS.
- Toolchain CI #44077034902: PASS.
- openMSX Diagnostics #44077210066: PASS on generic `C-BIOS_MSX2_64K` and Sony HB-F1, including SCREEN 5/HMMM/VRAM bank tests, page-3 RAM tests and Penguin Land vertical/CPU-stream scroll benchmarks.
- Gearsystem MCP Lab #44077034865: scenario suite PASS; artifact includes VRAM snapshots and C10Eh write-watchpoint disassembly.

Button 2: matched no-input VRAM comparison shows four name-table entries change at 3A9Ch, 3A9Eh, 3ADCh and 3ADEh (rows 10/11, columns 14/15), exactly the player's 2×2 tile footprint. Control run leaves them unchanged. Pattern IDs advance across tap/hold/release and screenshots show player pose changes. This supports tile-based digging animation; terrain destruction remains unproven.

45E2h palette gate: C10Eh is the Japanese-region flag from the standard TH-line detector. Gearsystem selected export and cleared C10Eh, so the 454Ah gate correctly skips the Japanese-only 4573h call. A forced C10Eh=1 diagnostic will validate the branch only; it is not native Japanese hardware emulation. Details: [region gate analysis](research/PALETTE_45E2_REGION_GATE_ANALYSIS_2026-11-17.md).


### Region-gate I/O trace — 2026-11-17

The Gearsystem native I/O trace confirms the export TH-line signature: DDh reads FFh under 3Fh=F5h and 3Fh under 3Fh=55h; the C0h masks are C0h and 00h. C10Eh is cleared to 00h. A late forced C10Eh=1 after gameplay did not hit 4573h, because that window does not execute the call-site. A v2 probe now forces the flag immediately after the region detector returns, before title/Round 01. It remains explicitly diagnostic-only.


## Latest reference-side findings — 2026-11-17

**45E2h palette gate — runtime confirmed under isolated forced-state diagnostic.** Gearsystem run #44080293687 reached PC 4573h with HL=45E2h after C10Eh was diagnostically forced to 01h immediately after the export detector returned. Step-over executed CALL 05C8h, advanced HL to 4602h, and the trace recorded 32 CRAM writes to addresses 00h–1Fh. Values: 00h=32h, 01h=3Fh, 10h=32h, 11h=3Fh; all remaining entries zero. This confirms the call-site and 32-byte transfer under the forced diagnostic, not native Japanese-region emulation. The normal export path remains unchanged.

**Button 2 — START02 Chimera action replay registered.** The user-provided movie contains Button 2 at frames 1101–1108 (8 frames), following Left at 925–969. The MP4 covers frames 970–1220. Matched Gearsystem scenarios replay the identical input prefix through frame 1100 and compare the target Button 2 pulse with a no-input control at frame boundaries 1101, 1105, 1109 and 1173. Terrain mutation remains unproven until the artifact confirms a persistent name-table map change outside the player footprint.

Latest verified run pair on commit `943270a194f0a769ff9a5e8605ab38de9562b17e`:
- Gearsystem MCP Lab #44080293687: SUCCESS.
- openMSX Diagnostics #44080489237: SUCCESS, generic C-BIOS MSX2 64K and Sony HB-F1.


## Button 2 START02 matched replay — 2026-11-17

Gearsystem MCP Lab #44088036187 passed on commit 5f3d17ecb14f8a496ff23b95de08ffb94a5ebeb3. Action and no-input runs have identical full-VRAM baselines. Button 2 causes four action-only name-table cell changes at 3A90h, 3A92h, 3AD0h and 3AD2h (rows 10–11, columns 8–9), exactly a 2×2 footprint; no other active name-table cell changes. The same cells change to further pattern IDs after release, while control remains unchanged. This is consistent with player tile animation, not terrain destruction. No persistent terrain-map mutation outside the player footprint was observed. Verdict: BUTTON2_ANIMATES_2X2_NAME_TABLE_FOOTPRINT_NO_TERRAIN_PROOF.

## openMSX visual capture

openMSX Diagnostics #313 passed on both generic C-BIOS MSX2 64K and Sony HB-F1. Its existing benchmark screenshots are blank because the benchmark intentionally blanks the display before capture. A separate generic MSX2 SCREEN 2 tile/sprite visual smoke ROM is now integrated into ROM Build and openMSX Diagnostics; its screenshot is captured while the display is active. This is a VDP visual smoke test, not a Penguin Land runtime screenshot.


## 2026-11-17 — Visual smoke and scrolling observations

**SCREEN 2 visual smoke: PASS in openMSX 22.0 on the project-owned C-BIOS MSX2 64K profile.** The ROM build matches the existing run #317 artifact byte-for-byte. The previous black screenshot was captured too early: the fixed ten-second delay expired while the ROM was still populating its pattern/color tables and keeping the display blanked. A state-based capture prototype now waits for final VDP register values and name/sprite VRAM markers; the resulting screenshot shows the expected full-screen mosaic. The repository capture script still needs this correction.

**WebMSX visual observations supplied by the user:**
- SCREEN 2 smoke: renders.
- Grouped HMMM scrolling ROM: renders and vertical scrolling reported smooth.
- CPU scanline/OTIR scrolling ROM: renders but vertical scrolling reported uneven.
- SCREEN 5 probe: renders its diagnostic screen.

The two scrolling methods are not equivalent. Grouped HMMM merges contiguous atlas patterns into VDP commands (maximum four commands/frame). CPU-stream synthesizes 128-byte scanlines in C and uploads them with OTIR during active display (256 bytes/frame at 2 px/frame). Existing openMSX #317 data validates CPU-stream deadlines and VRAM contents at 2 and 4 px/frame, but does not quantify WebMSX frame pacing. The grouped benchmark runner is present but is not yet invoked by the Diagnostics workflow.

Toolchain note: the user-supplied z88dk 2.5 archive and Bison/Flex packages passed their SHA/version checks. z88dk host tools and MSX libraries were built locally in the sandbox. The exact build workaround and checksums are documented in `docs/research/OPENMSX_VISUAL_SMOKE_DIAGNOSIS_2026-11-17.md`. No GitHub Actions were triggered during this investigation.


## 2026-11-17 — Grouped HMMM benchmark qualification

The grouped HMMM benchmark ROM from ROM Build #316 was run locally with openMSX 22.0 on the normative `C-BIOS_MSX2_64K` profile. It completed 1,794 commands without scheduler faults, but the strict timing result is **FAIL** (`A5 E3 05 04`). VBlank-overrun counters saturated at 255 for nominal 1.0, 1.5 and 2.0 px/frame; nominal 2.25 and 2.5 recorded one visible band exposure each and 40/23 overruns. No Actions were run. Full metrics and interpretation: `docs/research/GROUPED_HMMM_RUNTIME_BENCHMARK_2026-11-17.md`.

Do not claim grouped scrolling is validated at 2 px/frame. The zero exposure counts at nominal 1–2 px/frame are insufficient because the HMMM pump overruns VBlank and logical frame_step cadence may be slower than physical VDP frame cadence. Next work: instrument actual VBlank edges and per-pump command throughput, then test smaller command budgets and lower scroll rates locally. The user's WebMSX observation of visually smooth grouped scrolling remains a separate visual result.


The independent R#23/actual-frame trace further qualifies this result: nominal 1.0, 1.5 and 2.0 logical-step rates measured only 0.681, 0.880 and 1.026 px per actual VDP frame. The nominal 2.0 zero-exposure result therefore does not establish 2 px/frame throughput. The grouped path appears near 1 px/VDP-frame for this workload; command-engine and register-setup costs need profiling before changing the production scheduler.


## 2026-11-17 — Experimental grouped HMMM atlas reordering

A host-side weighted path-cover layout reorders the 45 Level 1 patterns used by the tilemap, reducing grouped HMMM commands from 1,794 to 1,524 (−15.05%) while preserving pixel-identical output. An exploratory ROM patch improves band-deadline behavior: no exposure through nominal 2.25 (baseline exposed band20), and first exposure at 2.5 moves from band18 to23. VBlank-overrun counters still saturate through 2.25, so this does not establish 2 px per physical VDP frame. Full details: `docs/research/GROUPED_HMMM_ATLAS_REORDER_EXPERIMENT_2026-11-17.md`. No production source or CI workflow changed; no Actions were run.


## 2026-11-18 — First playable Penguin Land POC initiated

A dedicated POC scope/behavior contract is now in `games/PenguinLand/poc/POC_SCOPE_AND_GAMEPLAY_CONTRACT_2026-11-18.md`. The first implementation gate is deterministic capture of original SMS gameplay state: actor RAM C400h–C47Fh, OAM, horizontal movement/coasting, Button 1 vertical response, Button 2 map/name-table effects and a matched no-input control. The isolated Gearsystem probe workflow run is `44200099356` on commit `c62868f804efacc29604dea918f3b8c8a5d670ec`.

No game-logic implementation is claimed yet. Next: inspect the probe artifact, derive player/secondary actor movement and collision rules, identify a valid diggable terrain case, then implement a direct-to-Level-1 playable vertical slice. Keep the game simulation renderer-independent; preserve the option to compare CPU-stream and grouped-HMMM backends. Palette remains provisional.

## 2026-11-18 — Gameplay model and renderer decision

The POC now explicitly models Penguin Land as an egg-delivery physics puzzle. Overbite and the egg are separate actors; Gangow and Cameel are distinct hazards with different trigger/AI models. Manual-confirmed mechanics include Button 2 contextual actions, egg safety indicator, clock pickups, remaining-time scoring (seconds × 50), temporary egg shield, spring and control-reversing ghost. Exact timer duration/expiry, enemy state machines and bonus lifetimes remain to be recovered from the original ROM. See `games/PenguinLand/poc/POC_SCOPE_AND_GAMEPLAY_CONTRACT_2026-11-18.md`.

SCREEN 5 is a provisional rendering backend, selected because the current implementation already has SCREEN 5 bitmap assets, HMMM atlas and R#23 ring scrolling. SCREEN 4/G3 pattern mode is a credible alternative for a cell-based game. The game adapter/core must remain renderer-neutral; a controlled SCREEN 4 vs SCREEN 5 gameplay slice benchmark is now a decision gate before locking the mode.

Gearsystem probe run #44200099356 failed before ROM execution because the new workflow had escaped GitHub expression syntax in GH_TOKEN/GITHUB_REPOSITORY, resulting in HTTP 401 from GitHub CLI. Fixed in commit 5d23bc1e0d35f4a2a24d794f40f20fc6c47a84f2; corrected run #44201233877 is in progress. No game behavior should be inferred from the failed run.

## 2026-11-18 — Original-game dynamic model progress

Player movement and jump are now measured at deterministic checkpoints (Gearsystem #44201233877): horizontal acceleration/coasting and a roughly 60-frame jump arc. Button 2 produces a persistent four-word/2×2 name-table mutation; a matched no-input run shows no map mutation. Exact terrain semantics and target selection remain open.

Enemy/object correlation from #44202557132: actor slot C600h is a strong Gangow candidate (24×24 pale sprite group, slow horizontal motion toward stationary Overbite); C580h is a moving dark-gold 16×16 object (likely rock); C5C0h is a moving stone-block candidate. Egg C440h remained stationary. Cameel has not appeared by60 seconds of stationary egg state.

Timer is not yet decoded: visible TIME values are 99 at start, 85 at30s, 94 at60s. C11Dh correlates exactly with these visible values; the 85→94 increase is consistent with a time extension/clock event or another timer adjustment. C11Ch is a subcounter candidate. A C11Dh write-watchpoint run #44203051667 is now queued to identify the writer and semantics.

SCREEN 5 remains provisional; compare with SCREEN 4 only after the renderer-neutral game model and first playable mechanics are underway.

### Timer semantics — initial code-level confirmation

C11Ch:C11Dh is confirmed as a 16-bit countdown accumulator by Gearsystem write-watchpoint run #44203051667. Routine 2B96h subtracts 2 from the word when its C110h frame gate expires and C8C2h is nonzero; it returns when the word is zero. C11Dh correlates with the visible TIME value. 128 update calls reduce the high byte by one, so the display unit is 128 emulated frames, not one real second. The 99-unit starting value is therefore roughly 211 seconds at 60 Hz before extensions, pending region/frame-rate confirmation. Zero-time consequence and the timer extension writer are still unresolved.

Gangow candidate C600h does not continuously track Overbite horizontally at long range: matched left/right player positions yielded identical 15-second enemy movement (run #44203154946). A proximity/vertical threshold or patrol state machine is more likely; close-range attack behavior remains to test.

Pending diagnostics: #44203266457 disassembles the timer's 2BE5h path; #44203677497 extends stationary-egg observation to120s for Cameel. Do not assert timer-expiry consequence or Cameel trigger threshold until these artifacts are inspected.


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

## Cameel anti-idle intervention — Gearsystem run #14 (2026-11-18)

**Exploratory probe completed; trigger semantics remain unresolved.**

Run #14: [GitHub Actions](https://github.com/erebos007/sms2msx-/actions/runs/44311786150), commit `7b5610a41da56e7d645f7a9ab3a390e6be89601f`, artifact `penguinland-gameplay-probe-14` ID `14430778419`. Gearsystem 3.9.25; ROM SHA-256 verified as `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. Report status is `execution_completed`, but `gameplay_validation=not_evaluated` and no assertions are present.

### Measured results

- After 30 s stationary play, Right held for 60 frames moves Overbite C400h X=136→188 and egg C440h X=184→203. This validates actual egg movement, unlike run #13.
- The egg continues rolling to X≈217.8125 by +20 s after release, then remains at that coordinate through +40 s. Its exact last-motion frame is unknown because there are no samples between release and +20 s.
- C740h/C780h are inactive at +30 s after release, active at +35/+40 s, and inactive after round restart at +45 s. The +35/+40 screenshots show a flying sprite; +45 screenshot shows `EGG 02` and Round 01 restarted.
- Stationary baseline #10: same actor pair inactive at 80 s, active at 85/90 s. Therefore the movement-run pair appears around 61–66 s of active-round age (30 s idle + 1 s input + 30–35 s post-release), about 14–24 s earlier than the baseline window.

### Interpretation

A single fixed absolute-round-age trigger at 80–85 s cannot explain both runs. However, this does **not** prove a simple resettable egg-idle timer: last egg movement is only bounded by the +20 s snapshot, and the same input also moved Overbite and changed player/egg proximity/collision state. A movement-triggered condition or compound state remains possible. C740h/C780h are strongly correlated with Cameel and an associated actor, but exact individual identities are not yet proven by tracing their allocator/update code.

Detailed evidence and raw byte snapshots: [Cameel run #14 analysis](games/PenguinLand/reverse-engineering/CAMEEL_ANTI_IDLE_RUN14_2026-11-18.md). Current hypotheses and next decision steps: [Cameel anti-idle decision tree](games/PenguinLand/reverse-engineering/CAMEEL_ANTI_IDLE_DECISION_TREE_2026-11-18.md).

**Next action:** no new GitHub Actions run yet. Inspect local source, symbols and existing artifacts; trace writes/allocations to C740h/C780h; design a control separating egg movement from player movement/proximity. Validate scripts/scenarios locally and batch any necessary emulator work into one Actions run. Artifact `14430778419` was reported to expire on 2026-12-18.

 
## Code-level confirmation of Cameel anti-idle behavior — 2026-11-18

The original USA/Europe ROM (SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`) contains the anti-idle routine at `29E7h`. It decrements the 16-bit little-endian counter `C181:C182` while `C44F:C450 == 0` and `C741 == 0`; if either gate is active it reloads `0800h`. When the counter reaches zero it initializes C740h/C780h with type bytes 34h/35h.

The dispatch table at `1BC4h` maps type 34h to handler `2A81h` (Cameel) and type 35h to `2AB9h` (dropped brick). Handler 2A81h sets `C7B0h` to trigger the drop; handler 2AB9h applies vertical motion and checks collision against egg actor C440h, writing 80h to C110h on the terminal collision path.

The reload value `0800h` is 2,048 frames (34.13 s at 60 Hz). Gearsystem runs #10 and #14 show the counter dropping by 300 over 300 frames in sampled windows. Run #14 values `0374h → 0248h → 011Ch → 0800h` predict expiry between +30 and +35 s, matching the actor activation. The C44F:C450 gate clears about 0.6 s after the verified egg push, conditional on one decrement/frame. This confirms a resettable horizontal-inactivity delay rather than a fixed timer from round start. The timer gate checks horizontal velocity C44F:C450 only; vertical velocity C44D:C44E is not tested.

Static verifier: `tools/analyze_cameel_timer_static.py`; output: `games/PenguinLand/reverse-engineering/cameel_timer_static_validation_2026-11-18.json`. Full run evidence: [Cameel run #14 analysis](games/PenguinLand/reverse-engineering/CAMEEL_ANTI_IDLE_RUN14_2026-11-18.md).

Local validation also found and fixed two literal `\\n` syntax errors in `tools/chimera_to_gearsystem.py`; the targeted suite passed (15 tests). No GitHub Actions run was required. Remaining reverse-engineering work: identify the caller/cadence of 29E7h, map all C44F:C450 writers/consumers, and trace secondary Cameel/brick states.


The timer update caller is the main game-mode loop at `026Ah`: it executes `CALL 29E7h` at `0274h` immediately after actor round-robin dispatch. This confirms the counter is updated once per gameplay-loop iteration; existing Gearsystem reports show 300 decrements over 300 emulated frames.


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

## Penguin Land — Cameel startup timer gate (2026-11-19)

**Verified from Gearsystem run #24 and ROM static analysis.** The 16-bit Cameel counter at `C181:C182` is loaded to `0800h` during startup, but the main game loop does not call its update routine immediately. At `026Ah`, the loop tests `C15A`; when nonzero it branches to `214Fh` and skips both actor dispatch and the timer call at `0274h`. Startup code at `2017h–2024h` initializes `C15D=1` and `C15A=1`. Run #24 measured both flags high on frames 2–14, both clear on frame 15, and the first counter decrement (`0800h→07FFh`) on frame 16. Egg horizontal velocity was already zero from frame 2, so it cannot explain this startup delay.

The timer routine's own conditions remain unchanged: it reloads while `C44F:C450 != 0` or `C741 != 0`, and otherwise decrements. `C15A` is an outer invocation gate, not an additional condition inside `29E7h`.

Evidence: [Cameel startup timer gate — run #24](../games/PenguinLand/reverse-engineering/CAMEEL_STARTUP_TIMER_GATE_RUN24_2026-11-19.md). Run #24 artifact ID `14478543883`; ROM SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. The exploratory run completed, but gameplay assertions were not evaluated.

**Remaining:** close the C15A/C15D writer and transition lifecycle; then decode the `07E5h` collision helper and `AND E0h` branch in `1400h`. No additional Actions run is justified until static analysis is exhausted.



## SCREEN 4 R#19 HUD split — 2026-11-19

The R#19 line-interrupt path and a fixed 24-line HUD / scrolling SCREEN 4 playfield were validated in openMSX 22.0 using C-BIOS MSX2. H.KEYI detects S#1.FH and restores R#15=0 before returning to the BIOS; H.TIMI is called on VBlank and re-arms the next line event. The synthetic playfield scrolls by one pixel per frame while the HUD origin is reset at each VBlank.

Evidence and limitations: `docs/reports/SCREEN4_R19_HUD_SPLIT_DIAGNOSTIC_2026-11-19.md`. ROM SHA-256 `775bfb2a2aefaf15e5f19642388317229f4ff33ff4bf2e719f6e83942ee00ac0`; screenshot SHA-256 `63593c1be1eee7de584a259293d15b98dacaf8e2a5b8a266737584ab39ceddba`. Validation: openMSX 22.0 / C-BIOS MSX2 PASS; user-reported physical Panasonic A1-WSX PASS (2026-11-19). BIOS revision, memory configuration, duration and detailed observations were not supplied. Hook chaining, vendor BIOS compatibility beyond this tested machine, and PNT/sprite workload stress remain pending. Retain full-screen R#23 scrolling as fallback until the latter tests pass.


## R#19 continuation — 2026-11-20

The R#19 split is accepted as validated for the current milestone: openMSX 22.0 / C-BIOS MSX2 and user-reported physical Panasonic A1-WSX. The user explicitly does not want broad cross-model validation. Remaining engineering tasks are narrowly scoped: preserve and chain the prior H.KEYI/H.TIMI hook targets, then validate the split under bounded PNT/tile/sprite updates. The current diagnostic overwrites hook slots and is not production-safe.

The attempted chain and workload captures from the interrupted 2026-11-20 session are inconclusive, not PASS. Their hashes and interpretation, plus a step-by-step continuation plan, are recorded at the top of `NEXT_SESSION.md`. Do not repeat baseline tests or initiate GitHub Actions without a technical need.


## Scope clarification — 2026-11-20

PenguinLand does not have a HUD. The 24-line HUD used in the SCREEN 4 R#19 diagnostic is synthetic test content only. It validates the V9938 R#19/FH interrupt mechanism and is not part of the game's design. The production PenguinLand renderer must not reserve 24 rows or assume a fixed HUD/playfield split. Treat R#19/FH as an optional low-level capability; the game target remains full-screen rendering and scrolling.


## 2026-11-20 — Sprite Mode 2 emulator validation

Sprite Mode 2 has passed the openMSX 22.0 probe. A 16×16 checkerboard sprite is rendered from pattern table A000h (R#6=14h), color table A800h and SAT AA00h. Pattern/color/SAT bytewise readback is zero-error, signature A5 5A 00 00 00 14.

R#23 offsets 0, 8, 64 and 192 were tested with the sprite enabled. The sprite remains present and follows the 256-line ring: visible Y positions 80, 72, 16 and 144, consistent with screen_y=(world_y-R#23) mod 256. This establishes Sprite Mode 2 coexistence for the tested static offsets, not tear-free per-frame updates or general actor throughput.

The pinned DevLab is reconstructed and usable. devlab/doctor.sh, devlab/validate-local.sh (37 tests), and tools/validate-toolchain.sh pass. Detailed hashes and reproduction commands: docs/reports/SCREEN4_G3_SPRITE_MODE2_VALIDATION_2026-11-20.md.

Next engineering objective: implement the 32×110 world-row streamer and a controlled per-frame scroll/sprite update test. No broad MSX2 hardware campaign.


## 2026-11-20 — 32×110 world-row streamer

The packer now emits a complete 32×110 PNT world map (3,520 bytes). The emulator probe advances R#23 one pixel per VBlank for 688 frames and streams 86 tile rows into a 32×32 PNT ring. It updates R#23 before replacing the outgoing row; world rows 110..117 are blank-filled. The final 1,024-byte ring readback has zero mismatches (signature A5 5A 00 00 56 B0 FF FF 00 00 00).

The experiment also established that VDP control-port sequences must be protected against BIOS interrupt interleaving. DI/EI is applied around the R#23 write and PNT upload; VBlank polling masks interrupts to prevent the BIOS handler from consuming the status flag.

Validation: 39 local tests; the target toolchain validation now compiles both Sprite Mode 2 and row-streamer ROM2 probes. Full report: docs/reports/SCREEN4_G3_WORLD_ROW_STREAM_VALIDATION_2026-11-20.md.

Next: targeted physical validation on Panasonic A1-WSX, measure VBlank timing margin, then integrate world-space actor coordinates and gameplay.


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


## 2026-11-20 — provisional gameplay kernel status

SCREEN4/G3 streamer and Sprite Mode 2 validated baseline unchanged. A new, isolated 8.8 actor collision/egg push kernel has passed native host tests; it is neither integrated into an openMSX ROM nor known to match original SMS gameplay physics. Real VBlank budget measurements and actor integration are next; Cameel timing remains unknown. Refer to `docs/reports/ACTOR_KERNEL_AND_VBLANK_BUDGET_2026-11-20.md` for evidence, hashes, blockers, and decision tree.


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
