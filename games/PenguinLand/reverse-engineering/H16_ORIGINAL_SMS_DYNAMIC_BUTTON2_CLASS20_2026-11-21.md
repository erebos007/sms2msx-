# H16 — FIRST LOCAL DYNAMIC SMS: verified Button-2 class 20h branch and actor transition

Date 2026-11-21 | Agent B | Issues #3/#4 | **Actual original-SMS emulator execution, not synthetic-only**.

## Dependency resolution and authenticity

- Original user-provided `Penguin Land (USA, Europe).sms` 131072 bytes SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Gearsystem 3.9.25 ELF SHA-256 `f68cfbcf75d34be8ec7b4cdedbb91e510ba7666be8b82aa5aff5cd53a9b9f1b3`. MCP `get_media_info` reported SMS, ROM CRC `F97E9875`, 8 ROM banks, no softpatch.
- Installed **no** system packages: extracted user-supplied `libsdl3-0_3.2.10_ds-1_amd64.deb` and `libsndio7.0_1.10.0-0.1_amd64.deb` into private local folders; set `LD_LIBRARY_PATH`. Both ELF dependencies resolved. Audio tests are not part of this milestone.
- MCP initialize succeeded, `tools/list` advertised **77** tools; `debug_step_frame(mode=sync)` actually advanced frames. No GitHub Actions.

## Deterministic START01 replay: original ROM

Follow `games/PenguinLand/scenarios/start01-chimera-replay.json` exactly:

1. Boot 686 emulated frames, press Button 1 for 12; release and step 111;
2. press Button 1 for 12; release and step 344;
3. press Button 1 for 8; release and step 324;
4. at frame boundary **1497** original gameplay has `C110=01h`, `C400+1=02h`, `C400` integer `(X=136,Y=80)`, complete X `8800h`, Y `5000h`, `C440+1=12h` and integer `(184,80)`, X `B800h`, Y `5000h`, `C19C=1`. `C29C=C29D=0`.

Memory region `read_memory(area=7)` maps logical `C000h` to physical area offset 0; accordingly C400/C440 are offsets 0400h/0440h. Multiple earlier preliminary attempts incorrectly used Start rather than Button 1 and therefore remained on title `C110=10h`; those are **not gameplay contacts**.

## Button-2 contact at first gameplay spawn

At frame boundary 1497, press Button 2, step one frame synchronously.

**Independent ordinary run (no breakpoints)**:

| Boundary | C114 (new input edge) | Player state C401 | Egg state C441 | C29C / C29D |
|---|---|---|---|---|
| 1497 before input | 00h | 02h | 12h | 00 / 00 |
| 1498 after 1 frame | **20h** | **04h** | 12h | 00 / 00 |
| 1538 after release+40 frames | 00h | **02h** | 12h | 00 / 00 |

The player X/Y stayed `8800h/5000h` in these snapshots. This result corroborates the expected Button-2 edge bit 5 and confirms a real 02h→04h→02h actor-state cycle for this contact. It does NOT demonstrate a 90h/B0h overlay; those timers remained zero.

**Breakpoint run, same exact 1497 starting state:** set four execution breakpoints `0F42h,0F57h,0F6Dh,0F8Eh`; press Button 2, request one sync frame. Gearsystem interrupts before completion, `frames_executed=0`, `at_breakpoint=true`, `PC=0F42h`. Z80 `A=20h`, `BC=3A9Ch` (`B=3Ah,C=9Ch`), `IY=C400h`, `IX=C580h`, `AF=2062h`, `C114=20h`, `C401=02h`. The last two match pre-handler state; following the instruction in the unbroken run establishes its downstream state change.

Thus **the actual 20h class branch is dynamically exercised at least once**; H10's corrected 0F42h branch target is strongly corroborated. The simultaneous four breakpoints cannot establish that the others would never fire under different contacts.

## Trace reproducibility

- Private local extracted actors/flags JSON for full START01 replay + Button2: SHA-256 `84b93c0521ccabbfce7c7006750b473f78d30ccc78a249155281503289ae5af8`.
- Private local breakpoint replay JSON: SHA-256 `2e9d96990034ee180173ca1096b84d7e1445b2a2ad00f2fc57447ab290fdfdff`; full breakpoint Z80 state additionally recorded in the terminal run log.
- Include actual tools' advertised schemas and frame stepping semantics in new script `tools/re/penguinland/replay_h16_button2.py`; **do not publish original ROM or emulator binaries**.

## Critical remaining P0 tests (NOT completed)

1. **90h**: reach original class80h macrocell `(11,36)`, cause 80→90→80 and prove egg state13 path 16DAh before/during/after actual overlay. Do not infer from no-action initial 20h contact.
2. **B0h**: reach classA0h macrocell `(9,36)`, cause A0→B0→A0 and observe player states 02/03 at right-side `0744` X+5 sample; actual frame and 32 service counts.
3. Class40h actor23→24→25 delayed clear, C0h egg 2×2 animation service timing and C15A scroll pausing, E0/C19C suppression, per-actor ordinary colliders. None discarded.
4. Acquire at least three **genuinely observed**, same-save-state controlled contact vectors with VRAM name words + actor states and positions; current one contact is only the class20h baseline.

**Status:** Gearsystem **READY**, deterministic original-SMS replay **PASS**, one authentic Button-2 class20h contact + state transition **DYNAMIC PASS**, 90/B0 live contact and physics **PENDING**. Confidence HIGH for observed PC/values, UNKNOWN for untested classes. Agent C handles review/merge.
