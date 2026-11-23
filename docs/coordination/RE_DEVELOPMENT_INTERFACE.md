# RE ↔ Development Interface — Penguin Land (2026-11-21)

**Status: H01/H02 integrated into `main` by [PR #2](https://github.com/erebos007/sms2msx-/pull/2).** Owner RE: Agent B, research branch `research/penguinland-sms-re`. Development owner: Agent A; integration/review: coordinator. This is the shared cross-team status interface; it does **not** replace `NEXT_SESSION.md`, `docs/SESSION_STATE.md`, or `docs/PROJECT_STATUS.md`. Future research commits remain unmerged until their own PRs are accepted.

## Request intake / deliverables contract

Each A request should specify: **target gameplay scenario, original SMS observable, required fidelity, test input and deadline/urgency** where available. Agent B replies with a short evidence card containing original ROM addresses, bytes/constants, Z80 branch pseudocode, actor/state conditions, static/dynamic proof, confidence and unresolved questions. Outcome: **READY FOR A / HYPOTHESIS / BLOCKED**. RE does not change MSX2 runtime.

| Priority | A's need (from main 2026-11-21 gameplay preview) | Available RE evidence | Status and next action |
|---|---|---|---|
| P0 | Replace provisional `solid_ids[i]=(i>4)` | Exact Level01 440-byte ROM record; code→high-attribute class mapping; `0744h` VDP query, 20 caller sites | **Partial / NOT READY AS SOLIDITY TABLE**. Derive different actor predicates and frame-test |
| P0 | Movement/ground and directional obstacles | `078Ah/07CBh` sample paired tile classes around actor; `0D52h/11D8h` player branches | **Partial**. Derive full conditions and probe geometry; compare observed contacts |
| P0 | Egg terrain physics / special passage | `1547h` C0 class event path, `16DAh` early-return cases; C440 egg actor from earlier project RE | **Partial**. Verify live velocity/position outcomes and E0/C19C gate |
| P0 | Brick destruction / mutable WORLD | Class C0 queues `C2A2=1` and `C2A3` target. Existing `3528h` animation queue RE | **Hypothesis only**. Trace exact VRAM modification, timing and resulting tile class |
| P1 | Camera focus on egg | Earlier source-flow analysis identifies C446 egg Y in SMS scrolling | **Earlier research exists**. Provide precise gameplay handoff when requested |
| P1 | Cameel anti-idle | Previous reports map `29E7h`, `C181/C182`, actor spawn 34h/35h, reset 0800h | **Documented previously**. Avoid duplicating RE; integrate after P0 |

## Verified handoff H01 — original level data, not yet solid flags

- **Source ROM** private `Penguin Land (USA, Europe).sms` (128 KiB), SHA256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Level 01 pointer `20E9h` indexed with `C10Bh=1` → `8000h` in mapper bank 4; physical `0x10000`. **440 bytes** 16×55 packed 4-bit macrocells, SHA256 `7b0a0e0323f1ff81e612e87e988dceb85b3bb96c93473377ebfdb6d22659b99f`.
- Descriptor pointers `242Bh + 2*code`; each expands to four two-byte SMS name entries. `0744h` reads `(name_word>>8)&0xF0` after `0766h` scroll-aware VRAM address calculation.
- Macrocode→class: `0→00;1→20;2→40;3→60;4→80;5→A0;6→C0;7→E0;8→00;9→70;A→00`. Code 0 display variant uses original dynamic selection; static class mapping should not be mistaken for all runtime states.
- Existing MSX2 packed WORLD retains pattern IDs, not these class bits. **Do not** equate any class to a universal solid boolean yet.
- Reproduce: `python3 tools/re/penguinland/extract_level01_classes_from_rom.py original.sms`; source hashes checked; no ROM/maps committed.
- Files: `games/PenguinLand/reverse-engineering/LEVEL01_DIRECT_ROM_CLASS_DECODER_2026-11-21.md`, `LEVEL01_ORIGINAL_TERRAIN_CLASSES_2026-11-21.md`.
- **Confidence:** high for source bytes/static decoding, unresolved for physical gameplay.

## Verified handoff H02 — attribute query semantics and branches

- `0744h`: Y>=C0 returns zero; otherwise read high byte of SMS VDP name entry, `AND F0`. E0 sets `C2A6` and may be masked to zero when `C19C!=0`.
- Calls at `0D52h` and `11D8h` test B0 in player path; `1547h` tests C0 and queues `C2A2/C2A3` event; `16DAh` tests zero / 90 in secondary/egg path; `107Fh` compares `AND E0` with 40.
- Twenty byte-pattern occurrences and their immediate post-call signatures are documented in `TERRAIN_CALLSITE_AUDIT_2026-11-21.md`. Static addresses not all dynamically proven reachable. **Confidence:** high for code bytes; interaction semantics remain incomplete.

## Blockers, acceptance, validation

1. **Blocker to authentic collisions:** exact actor-specific truth table (player versus egg, on-ground versus airborne, left/right and vertical probes) plus live original-ROM confirmation. Do not integrate a heuristic labeled as verified.
2. **Blocker to bricks:** identify class-changing tile mutation writer, its input semantics and queue timing. `C0` currently proves a gated event, not destruction.
3. **Validation protocol:** choose source level macrocell coordinates for codes 1/2/3/6/7, capture actor C400/C440, VRAM name words, `C19C`, `C2A2..C2A6`, input and resulting actor motion across multiple frames; document source ROM hash and fixed-point metrics.
4. No GitHub Actions. No external ROM publishing. No modifications to Agent A runtime or global status docs by RE.
5. Every RE milestone: atomic commit(s) + scoped PR, technical card + one-paragraph coordinator summary with **finding, proof, impact on A, outstanding risk**.

## Commit inventory (RE research branch)

- `b945f5f` initial P0 scope and hypotheses;
- `cb0ac0f` / `749be2f` byte-pattern verifier and terrain-query report;
- `6dc750c` / `04b56ec` caller audit + loss-of-attribute analysis;
- `fce851b` / `ca0d565` historical level 01 class provenance checks;
- `4afddcd` / `7a6c404` ROM-only level-class extractor and documentation.

**Review hint:** prioritize H01 source map decoding and H02 query semantics; audit source script output before accepting numeric gameplay assumptions. H01/H02 integrated by [PR #2](https://github.com/erebos007/sms2msx-/pull/2); future research results require their own integration review.

## Mise à jour relève B — 2026-11-23 : priorité à la ROM jouable

**Décision de coordination** : B se concentre sur les divergences/blocages concrets de l'agent A ; reverse engineering exploratoire = P2. Référence opératoire : [relève Agent B du 23 novembre](../../games/PenguinLand/reverse-engineering/AGENT_B_HANDOFF_2026-11-23.md). H31 [PR #44](https://github.com/erebos007/sms2msx-/pull/44) et H32 [PR #45](https://github.com/erebos007/sms2msx-/pull/45) sont présents sur `main`, selon décision C.

**READY FOR A (H32, scénario unique naturel)** : saut Button1 à4981 + gauche à4983, terrain classe40 macro(9,9) → acteur rocher C4C0 état22 à5003, quatre name-words classe00 à5004, translation gauche de 1px/frame, état25/chute à5018, collision rocher–Gangow C600 à5032 (writer `2984`, IX rocher/IY ours), puis +200 BCD `C117:00→02` et libération Gangow à5164 (`1EAB`/`1B40`). Contrefactuels du même checkpoint confirment la causalité. **Ce n'est PAS le chemin Button2 classe40 `0F57` / états23→24→25 / restauration H19**.

**À demander à B uniquement si A en a besoin** : gardes d'entrée de `C4C1=22` à5003 ; conditions exactes de transition22→25 ; prédicat d'impact avant writer2984 ; condition du délai de libération/score à5164. Reproduire par le replay H32 déjà disponible, sans scan général ni refabrication de traces. Contrat de preuve : PC/registre, actor state, 8.8 X/Y, classe logique, frame + comparaison originale/adaptée, SHA et confiance.

**P2 tant que non bloquants** : contact naturel Button2 `0F57`, 80 `0F8E`, A0 `0F6D`, C0, E0, Cameel. Les anciens tableaux de priorités dans cette interface sont historiques ; **la règle de ce paragraphe prime pour la file de travail B à partir du 2026-11-23**, sans modifier l'autorité de la gouvernance ou des instructions globales. GitHub Actions interdites sans autorisation ; pas de ROM/état privé publié.
