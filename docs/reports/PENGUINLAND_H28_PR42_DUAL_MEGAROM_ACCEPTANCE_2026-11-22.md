# Agent A — PR #42 acceptance: H08/H25/H28 dual MegaROM under openMSX

Date: 2026-11-22. Scope: Agent C P0 review conditions; local-only, no GitHub Actions.

## Acceptance matrix — observed, not inferred

| Check | ASCII8 | ASCII16 |
|---|---|---|
| z88dk 2.5 compile + link, ROM exactly 131072 B | PASS | PASS |
| fixed head below 0x5F00 | `0x4519` PASS | `0x44FA` PASS |
| actual linked bank4 code section | `0x0626` (1574B) | `0x0626` (1574B) |
| openMSX 22.0 C-BIOS MSX2 64KiB, V9938 | PASS | PASS |
| `STAY`: two H28 terrain classes 60h | result 0, egg 12h | result 0, egg 12h |
| `ENTER13`: terrain classes 00h, actor pool certified clear | result 1, egg 13h | result 1, egg 13h |
| `UNRESOLVED`: actor pool not certified | result 3, egg 12h | result 3, egg 12h |
| known original-style active actor overlap | result 0, egg 12h | result 0, egg 12h |
| final assertion marker at `D80Dh` | 5Ah | 5Ah |

## Raw observed memory D800..D80F

`A5 00 12 60 60 01 13 40 5F 03 12 00 12 5A 00 00`

Same 16 bytes in both mapper types, independently read from emulator machine RAM at 5 emulated seconds. In order: success marker; STAY result, egg state and both 60h samples; ENTER13 result/state/C28C (little-endian `5F40h`); UNRESOLVED result/state; overlap STAY result/state; assertion marker `5Ah`.

## Reproduction

From a complete source checkout of PR #42 with local z88dk 2.5 and openMSX 22.0:

```sh
export Z88DK_HOME=/absolute/path/z88dk
export OPENMSX_BIN=/absolute/path/openmsx/bin/openmsx
export OPENMSX_SYSTEM_DATA=/absolute/path/openmsx/share
sh tests/openmsx/validate_egg_h28_megarom.sh
```

The script builds a separate **test cartridge** for each mapper by linking the unmodified production modules `egg_state12.c`, `egg_state12_world.c`, `egg_state12_prefilter.c`, `egg_state12_step.c` into **bank4**, with a small fixed-head entrypoint in `tests/test_egg_h28_megarom.c`. Six placeholder bank sources supply the other cartridges. The dedicated entrypoint exercises H28 observed counterfactual, known-clear and unknown actor pools, and overlap. It does not infer collision from tile IDs or from Button2.

The Tcl probe `tests/openmsx/egg_h28_megarom_probe.tcl` reads physical RAM at `D800..D80F`. The validator asserts exactly the expected bytes, 128-KiB sizes, actual bank4 linked code, fixed-code limit, and identical outcomes across both mappers. The ROM, linker map, traces and logs are retained in `build/egg-h28-megarom/` (ignored build data, not committed).

## Source and artifact identity

Original SMS ROM used independently in the H28 host source-byte verifier: 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. No original SMS ROM data was linked or committed. The four runtime C sources were verified byte-for-byte against current PR #42 GitHub content SHA before the final cartridge rebuild (SHA-1 Git blob `a7e97d83a2a49ce0c395d7bf9f50781abc95f779`, `904163e9a5b5f84a150356b4c79ffd90de439fb1`, `2422cd27f644cdcf2a6aa92aff3a96397e004433`, `ed3feec7b618751abc025541626d0fa7c3a5092d`, respectively).

- ASCII8 ROM SHA256: `7d51c222de52726cd4143be58584edea0e985903a5b2ec1c5139477ec369b471`
- ASCII16 ROM SHA256: `0a6da1b6e3303cf437617c1fdb51b32b758c7230150c8fda158e72a2355cf543`

Local host crosscheck also executed: `sh tests/validate_egg_h28_local.sh` with private original ROM: H28 counterfactual, H23→H28 six-phase coupling and source opcode signatures all PASS.

## Important scope and limitations

**This fulfills the coordinator's test cartridge criterion**, not a runtime gameplay activation. The existing `level01_playable.c` is unchanged by PR #42. No actor pool is invented in Penguin Land runtime, no egg transition is triggered by Button2, and the SAT/egg FSM are outside this cartridge test. The real CPU test harness supplies explicit overlap witnesses and known/unknown flags; this validates the conditional kernel on target Z80 with the correct banked ABI, **not original in-game actor overlap detection**. The two test ROMs boot as cartridge programs; they do not render the Penguin Land level. Final merge remains the coordinator's decision.

The original H28 Gearsystem 2858→2859 causal experiment was carried out by Agent B; Agent A did not re-run it. The local development checkout was reconstructed from the user-supplied older PR25 ZIP, with the PR42 source files independently matched to their exact current GitHub blobs. Full repo checkout parity (including unrelated code) is not claimed; the test's linked code is limited to these four matched production modules plus new test entrypoint and bank stubs.