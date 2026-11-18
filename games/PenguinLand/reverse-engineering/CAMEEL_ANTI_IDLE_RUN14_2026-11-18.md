# Cameel anti-idle investigation — Gearsystem run #14 (2026-11-18)

## Provenance

- Workflow run: [#14](https://github.com/erebos007/sms2msx-/actions/runs/44311786150)
- Run ID: `44311786150`; job ID: `134827502225` (completed successfully).
- Source commit: `7b5610a41da56e7d645f7a9ab3a390e6be89601f`.
- Scenario: `.github/poc/penguinland-cameel-single-egg-push-probe-v1.json`, scenario ID `penguinland-cameel-single-egg-push-probe-v3`, version 3.
- Artifact: `penguinland-gameplay-probe-14`, artifact ID `14430778419`, SHA-256 `4e5812eb14e9d683116bceec175f9dde5fa1d23ea0c57ae89067cf48f0aa7a7d` (retention expiry reported as 2026-12-18).
- ROM: USA/Europe Penguin Land, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`, verified by staging step.
- Gearsystem: 3.9.25. Report status `execution_completed`; `gameplay_validation=not_evaluated`; `assertions=[]`. This is exploratory evidence, not an assertion-backed gameplay test.

## Protocol actually executed

The deterministic Round 01 startup is followed by 1,800 frames (nominal 30 s at 60 Hz) with no input. Overbite and the egg are sampled. Right is then held for 60 frames (nominal 1 s) and released. The complete actor pool is sampled immediately, then at +20, +25, +30, +35, +40, +45, +50, +55 and +60 seconds after release. Screenshots are captured at the same checkpoints. All individual `debug_step_frame` requests are at most 900 frames.

The runner reports 6,125 emulated frames stepped. The scenario's nominal elapsed times use 60 frames/s; treat seconds as nominal Gearsystem-frame conversions, not a measured wall-clock rate.

## Direct observations

### Egg movement — intervention is valid

Actor record `C440h` (slot 01h) is the egg candidate. Its X coordinate is represented by the fractional/integer bytes at record offsets +7/+8 in the current actor-layout interpretation; the raw bytes are preserved below.

| Checkpoint | C440 raw bytes +5..+8 | Interpreted X | Interpreted Y |
|---|---|---:|---:|
| Initial active gameplay | `00 50 00 B8` | 184.0 | 80.0 |
| Before intervention (~30 s) | `00 50 00 B8` | 184.0 | 80.0 |
| Immediately after Right 60f | `00 50 00 CB` | 203.0 | 80.0 |
| +20 s after release | `00 50 D0 D9` | 217.8125 | 80.0 |
| +25 s | `00 50 D0 D9` | 217.8125 | 80.0 |
| +30 s | `00 50 D0 D9` | 217.8125 | 80.0 |
| +35 s | `00 50 D0 D9` | 217.8125 | 80.0 |
| +40 s | `00 50 D0 D9` | 217.8125 | 80.0 |
| +45 s | record inactive / cleared | — | — |

The immediate X change 184 → 203 validates physical egg movement. The egg continues to roll to X≈217.8125 by the +20 s sample, then remains unchanged through +40 s. Because there are no intermediate egg snapshots between release and +20 s, the exact last-motion frame is unknown; do not claim that the egg stopped immediately after the 60-frame input.

Overbite (`C400h`) moved from X=136 to X=188 during the same intervention. This is a confound: player movement and egg movement were changed together.

### Cameel / associated actor activity

The candidate records `C740h` (slot 0Dh) and `C780h` (slot 0Eh) are inactive at +30 s after release. Both are populated at +35 s and remain populated at +40 s. They are inactive again at +45 s, when the round has restarted and the screenshot displays `EGG 02`.

At +35 s, the two records begin with:

- `C740h`: `0D 34 01 97 2C 00 10 00 EE 04 0C 01 04 00 00 60 FF ...`
- `C780h`: `0E 35 01 9F 2C 00 18 00 EE 00 00 00 00 40 00 60 FF ...`

The screenshot at +35 s shows the flying sprite at the right edge of the upper playfield; at +40 s the flying sprite has traversed toward the left. The matching record pair is also populated in the stationary baseline at 85/90 s. This strongly correlates C740h/C780h with the Cameel flight and its associated object, but their exact individual identities (Cameel vs brick/projectile) remain unproven by code tracing.

At +45 s the round has restarted and the visible egg count is 02. This is temporally consistent with the known Cameel egg-destruction mechanic and the user-provided Chimera observation; this probe alone does not isolate the exact impact frame or prove the precise causal collision.

## Comparison with stationary-egg baseline

The stationary probe #10 (`44298059623`, artifact `14425122208`) sampled the same deterministic Round 01 with no input:

- C740h/C780h inactive at 80 s.
- Both populated and the flying sprite visible at 85 s and 90 s.
- Both inactive at 120 s.

Run #14:

- Egg moved during the Right intervention after 30 s of stationary play.
- C740h/C780h inactive at +30 s after release, populated by +35 s.
- Since the 60-frame intervention itself takes nominally 1 s, this brackets the first sampled activity at approximately (61 s, 66 s] after active gameplay began, compared with (80 s, 85 s] in the stationary baseline.

This is an important discrepancy: the Cameel-associated pair appears roughly 14–24 seconds earlier in the movement run than in the stationary baseline. A simple absolute-round-age trigger at 80–85 s is therefore not sufficient to explain both runs (assuming the nominal active-gameplay time origins are comparable). Conversely, this does **not** prove a simple resettable egg-idle timer: the event occurs much earlier than the stationary baseline, the exact last egg-motion time is only bounded by the +20 s sample, and Overbite also moved substantially. The Right input may have changed player position, egg position, proximity, collision state, or another gate.

## Interpretation / confidence

- **High confidence:** the intervention physically moved the egg; C440h changed from X=184 to X=203 and then rolled to ≈217.8125.
- **High confidence:** the C740h/C780h actor pair transitions from inactive to populated between the +30 s and +35 s samples; the screenshots show a flying object in the corresponding interval.
- **Medium-high confidence:** this pair is Cameel plus an associated actor, based on the matching stationary baseline records and visual flight sequence; individual actor identity remains provisional.
- **High confidence:** the movement-run event is sampled substantially earlier in active-round time than the stationary-run event.
- **Low confidence:** the underlying trigger semantics. The data do not yet distinguish egg-idle reset, player/egg proximity, movement-triggered state, or a compound condition.

## Next work — no new Actions run until local analysis is exhausted

1. Inspect the complete local repository and all already-downloaded reports before another Gearsystem run. The user supplied `sms2msx--main.zip`; use this local snapshot as the working tree and verify it matches run #14's scenario v3/commit before editing.
2. Trace the code that allocates/updates actor records C740h/C780h. Search the ROM disassembly/symbols and existing Gearsystem traces first. Do not assume C8C2h or C11Ch is the Cameel anti-idle timer; the previously disassembled 2B96h routine is a separate countdown path and its 2BE5h branch is entered when C8C2h is zero, not when the countdown reaches zero.
3. Design a discriminating control for the confound: move Overbite without touching the egg, then compare with a verified egg push. Ideally keep final Overbite position/proximity comparable. If the trigger follows egg movement only, the egg-idle model gains support; if it follows player movement/proximity, revise the model.
4. If another emulator experiment is required, sample C440h more densely during the first 20 s after release to identify the last egg-motion frame, and sample C740h/C780h at 1–2 s intervals around the observed 61–66 s active-age window. Reuse the same deterministic startup and cap each `debug_step_frame` call at 900 frames.
5. Only after local scenario/report validation, launch one consolidated GitHub Actions run. Do not spend Actions minutes on JSON/script fixes that can be checked locally.

## Evidence files / screenshots

The authoritative screenshots and raw `report.json` are in GitHub Actions artifact `14430778419`. Locally, the extracted artifact was inspected at `/mnt/data/probe14/` during this session. Key screenshots: `screenshot-5.png` (+30 s, no candidate pair), `screenshot-6.png` (+35 s, pair/flying sprite), `screenshot-7.png` (+40 s, flight continues), `screenshot-8.png` (+45 s, round restart / EGG 02). Do not rely on sandbox paths in future sessions; retrieve the artifact by ID while it is retained.
