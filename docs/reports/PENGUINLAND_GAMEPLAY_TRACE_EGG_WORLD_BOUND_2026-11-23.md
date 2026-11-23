# Penguin Land — optional gameplay trace + 16-bit egg WORLD Y (Agent A, 2026-11-23)

## Scope and provenance

Base: integrated `main` commit `ae9650a539f26bc39930d2f3c8116017d2b058a5` (PR #46 already merged). No renderer, mapper or VBlank rewrite. Opt-in trace is deliberately not an alternative gameplay engine. The H28 state12→13 gate remains the source-backed original adapter; state13 movement and class-mask contact are **provisional**.

## Gameplay change: correct the preview egg's world-coordinate bounds

The old `pl_preview_egg_y` was `uint8_t`. The test `foot>=880` could never be true (`foot<=264`) and Y wrapped to zero beyond 255. The 32×110 class plane could therefore be sampled at incorrect rows, and egg SAT was fed an 8-bit WORLD Y.

The preview now maintains `pl_preview_egg_world_y` as `uint16_t`, tests `foot<880` before indexing the class plane, clips both probe X coordinates to 0..255, and latches `pl_preview_egg_grounded` on terrain contact or world boundary. SAT uses this 16-bit WORLD Y. `pl_preview_egg_y` remains **legacy low-byte telemetry only** for backwards compatibility with the PR46 D800 test. The real H28 branch and the existing successful Y80→Y103 slice are unchanged; no claim of original SMS state13 gravity/solidity is made.

## Optional telemetry

Enable `SMS2MSX_GAMEPLAY_TRACE=1` together with `SMS2MSX_B2_LIVE=1` and `SMS2MSX_EGG_PLAYABLE=1`. If absent, `playable_trace.c` is not compiled and no trace call exists. No BIOS, VRAM, disk or serial writes in telemetry. All writes occur in gameplay preparation outside the VBlank critical section. A bounded 64-byte volatile snapshot and 16×12-byte circular event buffer are allocated in ordinary MSX RAM. Obtain their linker-map symbols `_pl_trace_snapshot` and `_pl_trace_events` instead of assuming fixed RAM addresses. The consumer must reject snapshots with odd sequence byte `[2]` or torn sequence.

### Snapshot wire schema version 1

Offsets are byte indexes in `pl_trace_snapshot[64]`, little endian. The player uses its **actual** signed 8.8 from `actor_sim`; its existing signed integer velocities are exactly converted to signed 8.8 by `vx*256` / `vy*256` and explicitly tagged provisional. Egg X 8.8 is actual source-format H28 data. Egg WORLD Y is integer pixels; egg Y 8.8 and velocities are **not available**, represented as `null` in JSON.

| Offset | Data |
|---|---|
| 0..4 | Magic A7, version 1, even snapshot sequence, gameplay `tick` u16 |
| 5..10 | Consumed stick, Button1, Button2, scroll pixels u16, event bitmask |
| 11..15 | H24 accept count, H23 phases, egg state/outcome, grounded preview |
| 16..34 | Player ID/type/state=FF unavailable, signed x_fp/y_fp (32-bit), vx_fp/vy_fp (16-bit), world_x/y (16-bit) |
| 35..43 | Egg ID/type/state, x_fp u16, WORLD y pixels u16, unavailable velocity sentinel FF FF |
| 44..50 | H28/foot left and right returned WORLD classes (FF unknown), left probe X, probe WORLD Y, H24 action/H23 status |
| 51..52 | Event ring next-write index and committed scroll top row |

Each event entry is 12 bytes: tick u16, event code (1=H24 accepted, 2=H23 WORLD mutation, 3=H28 egg state change, 4=preview egg WORLD contact), actor ID, `from`, `to`, returned class (FF unavailable), world X, world Y u16, auxiliary event value and A7 validity marker. H24/H23 event world_x/world_y identify the actual class20 macrocell origin, not the player position. Six H23 phase classes are 60h for phases1–4, 00h for phases5–6. A class or actor state absent in the original runtime is explicitly marked unavailable, never inferred from an art tile ID.

## Reproduction

From a complete verified checkout and pinned DevLab:

```sh
export SMS2MSX_ORIGINAL_SMS_ROM=/private/PenguinLand.sms
SMS2MSX_PLAYABLE_MAPPERS='ASCII8 ASCII16' SMS2MSX_B2_LIVE=1 \
 SMS2MSX_EGG_PLAYABLE=1 SMS2MSX_GAMEPLAY_TRACE=1 \
 sh tools/mapper/build_level01_playable.sh
```

Read exact addresses of `_pl_trace_snapshot` and `_pl_trace_events` from each mapper `.map`. Export `TRACE_SNAPSHOT_ADDR`, `TRACE_EVENTS_ADDR`, `TRACE_SNAPSHOT_OUT`, `TRACE_EVENTS_OUT`, `SMS2MSX_ROOT`, `PROBE_OUT`, `PROBE_SCENARIO` and run `tests/openmsx/trace_penguinland_egg_playable_replay.tcl` under openMSX 22.0 using the existing position-guarded PR46 replay on C-BIOS or Sony HB-F1. Decode with `python3 tools/mapper/decode_playable_trace.py snapshot.hex events.hex msx.json`. Compare to *real* B-supplied SMS events with `python3 tests/compare_gameplay_events.py sms.json msx.json --sync-event H24_BUTTON2_ACCEPT`. The first shared H24 event is the synchronization anchor; each emulator's tick remains independent. A different SMS event naming convention requires an explicit `--sync-event` selection and compatible event schemas.

## Evidence, test scope and limitations

Native `gcc -std=c99 -Wall -Wextra -Werror -fsanitize=undefined` test exercises an H28 **stub**, trace layout, H24/H23 events, egg Y passing 255 without wrapping, bottom-of-WORLD contact and terrain contact. Python comparator and decoder have tests. This is **not** evidence of a new SMS-equivalent egg physics law. openMSX compilation and actual trace capture are to be recorded separately and must not be marked PASS until performed. The previous PR #46 ASCII8/ASCII16 ROMs remain the last emulator-validated binaries. No original SMS ROM or Sony system ROM is tracked in GitHub.

## RE follow-up for Agent B, only if it blocks gameplay

For state13 gravity/contact: provide original SMS C440 egg state13 tick samples of world Y (with scroll C15B), collision probe addresses/classes, collision-stop condition, and source Z80 branch/velocity values. This will allow replacement of provisional 1 px/3 updates and class-mask solidity without speculative constants. No H32 exploratory campaign requested.

## Current local acceptance status — 2026-11-23

This session's isolated Linux environment was rebuilt from the Library's offline PATHFIX bundle. Dependency preflight completed successfully (all pinned archive checksums and Bison parser generation), and MSX z88dk tools were restored. The host's `TARGET` variable must be unset when invoking z88dk's own Makefiles. A full repository checkout is unavailable via ordinary Git DNS, hence full-game ROM output remains unverified for this PR despite the connector-backed source and a committed PR branch.

| Actual test | Result | Evidence |
|---|---|---|
| Python comparator deterministic tests | PASS 4/4 | `python3 tests/test_gameplay_comparator.py` |
| Python binary-event JSON decoder tests | PASS 2/2 | `python3 tests/test_decode_playable_trace.py` |
| GCC 14.2.0 host C boundary/trace harness, `-fsanitize=undefined -Wall -Wextra -Werror` | PASS | H28 decision isolated by a test stub; no SMS original behavior claim |
| z88dk 2.5 `zcc +msx -c` with trace enabled, `egg_preview.c` and `playable_trace.c` | PASS both | Stub headers allow isolated compilation only; full cross-bank link untested |
| MSX toolchain independent 16K smoke ROM | PASS | 16,384 bytes SHA-256 `6683d229fc9d086ccbdcd20940c44a67ada230d701bc9708f6acfce1d5a93f12` |
| Build script POSIX shell syntax | PASS | `sh -n tools/mapper/build_level01_playable.sh` |
| Full Penguin Land ASCII8/ASCII16 build with trace | NOT RUN | Clean verified complete HEAD source set and link still required |
| New-gameplay openMSX replays and real RAM trace | NOT RUN | Requires newly linked game ROMs |
| No-option ROM SHA regression and bank4 limit | NOT RUN | Requires newly linked game ROMs |

Toolchain: Debian 13 x86_64, GCC 14.2.0, Python 3.13.5, pinned z88dk 2.5 (`v26997-37960a1a59-20261111`). Intermediate z88dk objects are not ROM deliverables. SHA-256 egg object `3053ed479578786cb83318b34a447cba15dbfef13aff1002d637d909162fd63c`; trace object `45157827fa583d249dbcda9cbe1561e72c6236e4783b6e64ec4bbf7b38677637` (host-stub build artifacts). The pre-existing PR #46 reference emulator data is not misrepresented as a new live trace.

B has been asked for the minimum original SMS egg state13 velocity/probe/contact evidence under Issue #3, with H28 event as the synchronization point; no extended H32 study is requested.
## Addendum acceptance — 2026-11-23 — validation finale Agent A

**Ce compte rendu remplace les états `NOT RUN` antérieurs ci-dessus.** Les sources communes de compilation (65/65) et les 16 fichiers modifiés par la PR ont été vérifiés par SHA de blob Git au HEAD de branche ; il s'agit d'un environnement local reconstruit, **pas** d'un clone complet `.git`. Le seul correctif de test post-compilation est le plafond de garde Tcl `230→500` (X126 vérifié par RAM), et la mise en cohérence du script de capture Tcl. **Le code gameplay compilé est inchangé par ces deux correctifs.**

- **Environnement réellement testé :** Debian 13 x86_64, z88dk 2.5 (`v26997-37960a1a59-20261111`), openMSX 22.0, ROM SMS utilisateur privée SHA256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. Sony HB-F1 (5 BIOS SHA1 conformes au profil) et C-BIOS MSX2 64K (3 BIOS SHA1 conformes à la référence du dépôt). Aucun BIOS ni ROM SMS publié.
- **Avec `SMS2MSX_B2_LIVE=1 SMS2MSX_EGG_PLAYABLE=1 SMS2MSX_GAMEPLAY_TRACE=1`** : ASCII8 131072 octets, SHA256 `4e5f2aee229882bc0a94e4f1250b39b3368bb05545ce1903e269f1807ba80d63`, CODE fixe `5BF3h`; ASCII16 SHA256 `6a40c347addc2282a6bcceeb2b819f94a97460a43a94e11f5a6e4b7b7b1190e4`, CODE fixe `5BD4h`. Banque4 totale CODE+RODATA `3CD9h` dans les deux cas (**807 octets libres** sur `4000h`).
- **Gameplay sans trace :** ASCII8 SHA256 `ce1531ac293143f33ddd41196aa748901104de0e7d5e190a8bec0579021c07ad`, fixed `5BCAh` ; ASCII16 SHA256 `8c30993df617164ed872cee470ebfa90ffe342b12a0c3a4b3902b4815e23438c`, fixed `5BABh`. Banque4 `3783h`. Le validateur officiel `tests/openmsx/validate_penguinland_egg_playable.sh` a été exécuté avec cette variante et retourne **EXIT 0, 4/4 PASS C-BIOS**.
- **Sans options** (ni ROM SMS, ni B2, ni œuf, ni trace) : ASCII8 SHA256 `cffd773d361035fc1b3e88f6814d6e2b911d4a1e495b4c96cdcfe2279c3afe57`, CODE fixe `5D45h`; ASCII16 SHA256 `df92664402ee15bdb5d72639b88cc365d7b443205e8e5a5d9cd65c50ace39b38`, CODE fixe `5D26h`. **Les deux ROM sont bit-identiques aux empreintes de référence PR #46 sans options.**
- **8/8 scénarios instrumentés PASS :** 2 mappers × (action/contrôle) × (Sony HB-F1/C-BIOS MSX2). D800=C7h, SAT=2 sprites, aucun échec scheduler/overrun. Action : Button2 accepté=1, six mutations H23, œuf `13h` à Y monde 103, PNT VRAM `25,26,27,28`. Contrôle : Button2=0, œuf `12h` à Y80, PNT `1,2,3,4`. 8 captures PNG, 8 traces RAM/VRAM, 8 snapshots RAM + ring de 192 octets et 8 JSON effectivement capturés/décodés ; aucun avertissement de timeout Tcl après correctif.
- **Exemple véritable MSX2 (HB-F1 ASCII8) :** H24 accept tick83, H23 mutation tick85, transition H28 state12→13 tick133, contact provisoire WORLD tick205, snapshot tick211 ; sondes œuf (98,112), (108,112), classe20. Sur C-BIOS les mêmes événements surviennent aux ticks ~100/102/150/222 ; pas de comparaison naïve des ticks BIOS/SMS.
- **Tests hôtes :** comparateur 4/4, décodeur 2/2, C GCC UBSan 1/1 PASS ; les stubs du test C ne prouvent pas les mécanismes originaux SMS.

**Limites restantes :** la gravité et le contact état13 sont provisoires ; aucune trace SMS équivalente n'est disponible pour prouver la première divergence SMS/MSX2 ; pas de test V9938 physique. Banque4 tracée proche de la limite (807 octets disponibles). Aucun workflow GitHub Actions exécuté.

**Preuves archivées localement :** `SMS2MSX_PR48_ExactHEAD_Acceptance_20261123.zip`, SHA256 `7d1ac3fb7f7eaaad5c0bbd5540c399ea828d6a0dd7aae7393c004e7a38a62730`. Contient résultats, maps, ROM MSX2 générées, traces/captures et un manifeste SHA256, sans ROM SMS originale ni BIOS.
