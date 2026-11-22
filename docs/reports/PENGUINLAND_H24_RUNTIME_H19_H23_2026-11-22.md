# Agent A — H24 gate runtime bridge and H19/H23 MegaROM integration

Date: 2026-11-22. Source reference: `main` H24 RE report `H24_BUTTON2_GEOMETRIC_GATES_0EB2_0F2A_2026-11-21.md`; PR #31 (Agent A). No changes to original ROM, Gearsystem inputs or BIOS.

## Scope

- H24 recreated as **ordered early exits**, not a universal solid/empty test: original SMS player **state 02h**, newly asserted Button2 edge and Button1 priority; `X&F0h` first name-table query; `A0/B0` early special path; ±4-byte neighboring high-attribute address with row-crossing compensation; `04..3B` column offset guard; `E0`-masked neighbor; original `07FFh` screen-Y skip threshold `C8h`; overhead `E0` exemption only if `C19C` nonzero; late `20/40/60/80` class dispatch. `06EFh`/input service and original actor-state transitions are **not** ported into the current MSX2 gameplay yet.
- `button2_h24_gate.c/.h`: ROM-directed decision procedure and exact `07FFh` screen-Y helper; accepts real original player state and logical class callback rather than deriving states from graphics.
- `button2_h24_world.c/.h`: resolves *mutable Level01 logical SMS classes* with matching software scroll epoch (`28` physical name-table rows) and maps the confirmed target into absolute 32×110 WORLD using the proven `terrain_c0_coordinates` anchor. Calls existing `pl_b2_request_natural20` or `pl_b2_request` only after the original H24 branch and explicit caller-owned subsequent gates. Refuses masked `90h/B0h` as new `80h/A0h` effects, refuses invalid mappings and state/input conditions.
- `button2_terrain_diagnostic.c/.h`: **opt-in** synthetic H24 state02/new Button2 edge at player X=122/Y=80, `C15B=0`, `field21=0`. Reads the verified class plane at SMS first `3A9Dh` and neighbor `3A99h`; overhead `3A59h` is `00`; source name block `3A98h` resolves to WORLD `(12,10)`. H24 outcome `CLASS20` starts the **existing independent H23 six-phase service machine**, then writes through the **existing mutable WORLD/PNT scheduler**. Original states are injected for the test, *not* inferred for gameplay.
- Existing H19 `40→60→00→40` actor state23/24/25 lifecycle and H23 `20→60→00` 6-phase machine remain intact, with no class-based global collision mapping.
- The synthetic camera sweep is reduced from 2 to 1 px/frame **only** in `PL_B2_H24_DIAGNOSTIC`: at 2 px/frame, row streaming starved queued DIRTY mutations until row10 eviction; the slow sweep allows original PNT edits to commit before eviction. This is diagnostic fixture pacing, **not** a general engine policy fix. Default binary unchanged.

## Local executed validation

1. **Original ROM**: user-supplied 131072-byte ROM, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`; manually verified the eight exact source-code spans from B's H24 verifier. Source-derived opcode targets remain authoritative.
2. **Host tests**: GCC C99 `-Wall -Wextra -Werror` with undefined/bounds sanitizers: `test_button2_h24_gate.c`, `test_button2_h24_world.c`, `test_button2_terrain.c`, `test_button2_world.c` **4/4 PASS**. H24 guard branching and source-aligned WORLD→H23 callback produce six phase writes and no double allocation.
3. **z88dk 2.5**: `zcc +msx -c -DPL_MUTABLE_BANKED` both H24 modules **PASS**. 128KiB MegaROMs **ASCII8 and ASCII16 link PASS**; conservative fixed-code bound `<5F00h` remains unchanged under non-H24 builds and holds in H24 diagnostic (`5EEFh` ASCII8, `5ED0h` ASCII16). Graphical atlas remains 110 patterns; no additional graphics or private assets published.
4. **openMSX 22.0**, `C-BIOS_MSX2_64K` (64KiB RAM, 128KiB VRAM), both mappers, synthetic H24/H19/H23 diagnostic: **PASS** with RAM `D800=C7h`, R#23=88, WORLD scroll top43, H24 result `D823=02h`, H24 phase count `D824=06h`, final logical class `D825=00h`, final visual tile `D826=19h` (decimal25). Existing H19 reports 3 transitions and restored class40; existing H23 test at WORLD (4,50) reports six phases and final00; failures and sampled VBlank overrun counters remain zero.
5. **Early physical PNT check**: separate openMSX Tcl script waits until the six H24 phase writes have completed and the dirty queue drained *before row10 eviction* (WORLD top≤10). Both mappers show VRAM `814Ch,814Dh,816Ch,816Dh` = decimal **25,26,27,28**, matched to the source-derived MSX2 graphic IDs. No Tcl VRAM mutation; observational only.
6. **Non-regression control**: removing `SMS2MSX_B2_H24_DIAGNOSTIC` yields the same previously validated PR31 MegaROM diagnostic ROM SHA-256: ASCII8 `b2ca6d152ec03a1d10d4abcc6997286913064cbcf1c2736e396b4dbc21e2a4d1`, ASCII16 `20b0afd67fbdbe7e70904a8947a219d544b30183dcef946e513bb0af34977f2a`. Existing full PR25 no-H24 route remains untouched by compile-time guards.

## ROM acceptance hashes (final camera 1 px/frame)
- ASCII8 SHA-256: `e9d52bb9f864926ce5f470f41d53d32219ddcb89008a5c71fe3fa944d45804b4`
- ASCII16 SHA-256: `c0762b465d354159db84495996c59e6433acce7af2c8fadf5460e79066409354`

## Reproduction on exact PR checkout

```sh
export SMS2MSX_ORIGINAL_SMS_ROM=/private/Penguin-Land.sms
export Z88DK_HOME=/path/to/z88dk-2.5
export OPENMSX_SYSTEM_DATA=/path/to/openmsx/share
export OPENMSX_BIN=/path/to/openmsx
sh tests/validate_button2_h24_local.sh
sh tests/openmsx/validate_penguinland_b2_h24.sh
```

The MegaROM validator launches both 30-second emulated tests and extra early-eviction PNT readbacks and checks expected RAM, VRAM, scheduler and mapper parity. Existing `PL_B2_H24_DIAGNOSTIC` is disabled unless the environment switch is set; original ROM is SHA-gated before derived assets. No GitHub Actions invoked.

## Explicit remaining fidelity work

- **Not yet a natural Button2 input replay on MSX2.** The current prototype player uses provisional physics/solid tile IDs and has no source-authentic SMS C400 `state02`/`IY+21` state machine. To enable the H24 runtime bridge in the normal game, implement those actual state/input conditions and the remaining action-specific C292/C29C/C29D/C28D gates using original Z80 evidence.
- H19 state25 restoration remains conditional on original geometry/actor checks. The exercised true branch is modeled, not assumed universal. H23's egg transition is correlated with frame2859, not proven causally triggered by the class20 change.
- Under continuous 2px/frame synthetic camera motion, priority ROW streaming can defer DIRTY PNT edits until source row eviction. Current H24 diagnostic avoids it by camera pacing; if natural gameplay produces this load, a separate measured scheduler policy change must be designed and validated. Do not use this test as proof there is no visual delay at arbitrary scroll speeds.
## Checkout provenance qualification
The full emulator tests above were executed in a **locally reconstructed source tree**, originally extracted from the user-provided PR #25 branch ZIP and incrementally updated with PR #31 and H24 sources; not from a fresh byte-for-byte clone of GitHub PR #37. Relevant runtime/build files from PR #31 were compared against current `main` through the GitHub connector and matched before this branch was created. Exact final-branch checkout and build should be repeated during coordinator review to rule out changes to unrelated dependencies in `main`. No GitHub Actions are authorized for this purpose.
