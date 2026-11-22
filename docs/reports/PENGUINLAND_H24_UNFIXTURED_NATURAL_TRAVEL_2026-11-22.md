# Agent A — Unfixtured real-control MSX2 Button 2 contact, H24 → H23

Date 2026-11-22. This supplements stacked PR #41 (depends on #37); it does **not** assert that the authentic SMS player/egg FSM has been ported.

## Question / acceptance

Can the existing *unfixtured* Level01 MSX2 playable runtime, initially at X176/Y96, reach a source-verified class20 block by **real player movement and jump**, press the emulated **MSX keyboard CTRL** Button2, execute H24 and finish the H23 six-phase destruction, without position hacks/VRAM writes/debugger injections? Does a byte-identical input sequence *without CTRL* leave the physical PNT unchanged?

## Actual evidence and provenance

- Genuine user-supplied original SMS ROM, 131072 bytes, SHA256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`; loaded and hashed locally. The 440-byte packed Level01 record at 0x10000 yields macrocell **(6,5) code1/class20**, corresponding to MSX WORLD 2×2 tile origin **(12,10)**. This is the *same block* H22/H23 report at source name word `3A98h`, not merely a neighboring class20 cell.
- Unmodified compiled ROMs recovered from previous Agent A PR #41 deliverable `SMS2MSX_AgentA_H24_Live_Button2_20261122.zip` / `live-unfixtured`, verified SHA256 **ASCII8** `585560639ef1b67096d0248cc6fdc54321683f2bd01436021e691ef3c59733b7`; **ASCII16** `bb01716967f2ec2ca00a678551823261ddafa9c58ae0851f5be3199134c684b4`. These binaries were **not recompiled in this follow-on session**. They were built without `PL_B2_LIVE_TEST_POSITION` (normal start X176/Y80, settling to Y96).
- openMSX 22.0 binary restored from locally hashed reusable DevLab; C-BIOS_MSX2_64K machine, `-romtype ASCII8/ASCII16`, original MSX keyboard matrix (no memory, ROM or VRAM intervention). Host Tcl `after time` uses simulated-time events with speed500, throttle off.

## Deterministic input-only replay

| Simulated time | Genuine keyboard input | Purpose |
|---|---|---|
| 9.60–10.00s | LEFT (`keymatrixdown 8 16`) | Approach an existing wall; x reaches ~162 |
| 10.10–10.20s | SPACE jump (`keymatrixdown 8 1`) | Jump over wall |
| 10.10–10.50s | LEFT | Cross into the next corridor |
| 11.40–12.11s | LEFT again | Player advances naturally from X152 to the **original H22 X122** |
| 12.40s | Record RAM and physical PNT | Player at **X122/Y80, grounded1**, no B2 edges |
| 12.50–12.70s | **CTRL** (`keymatrixdown 6 2`) action only | Genuine B2 rising edge, not a synthetic bit |
| 20.00s | RAM/PNT readback | Full event completion / non-regression |

Control run repeats **every movement/jump event** with only CTRL omitted. Independent runs for ASCII8 and ASCII16 => **4 fresh openMSX sessions**.

## Results — all PASS

- `sh tests/openmsx/validate_penguinland_b2_natural_travel.sh` returns exit code **0**.
- All four runs: boot marker `D800=C7`, player X122/Y80, `grounded=1`, `pending_failures=0`, sampled VBlank overrun counter 0, scroll=0.
- Action only: `D828` edges **1**, `D829` accepted **1**, `D82A` phases **6**, `D82B` action **2** (H24 class20), `D82C` dropped **0**, `D82D` unsupported **0**, `D82E` pending **0**. No second spurious press or duplicate event.
- In both mapper types, **before CTRL** four physical PNT bytes at VRAM **814Ch,814Dh,816Ch,816Dh** were **1,2,3,4**. After CTRL they were **25,26,27,28**. Same four bytes in control runs **remain 1,2,3,4**.
- The full text traces for ASCII8 and ASCII16 are byte-for-byte identical for each scenario, proving no mapper-specific divergence of sampled fields.
- Change is in the **same 2×2 macrocell** at WORLD (12,10) implicated by B's original SMS H22/H23 natural contact at player X122/Y80. For current scroll0 and facing left, H24 source geometry yields first high-attribute address `3A9Dh`, neighbor `3A99h`, source 2×2 word address `3A98h` (the original replay writer target). This is strong cross-platform *spatial and action* correspondence. It is **not frame-perfect SMS replay**: the MSX2 route, physics, collision response and actor state are still provisional.

## Strict remaining bounds

1. The current `actor_sim.c`, provisional `solid_ids[tile_id > 4]`, and `grounded && vy==0`→SMS state02 proxy are not authentic SMS movement/collision/state logic. This test removes the artificial player-position fixture, **not those gameplay approximations**.
2. No egg state transition is implemented or inferred. H25 establishes a conditional original-ROM route (`1532 JP Z→15EE`, actor-pool overlap checks, `1613 state13`) correlated spatially with H23; B's **frame2859 instrumented counterfactual** remains required to establish live causality.
3. 40/80/A0 active branches remain disabled for live player input pending per-branch post-gate and actor coupling. The physical joystick1 B path is not dynamically exercised (CTRL keyboard is).
4. No fresh z88dk build or new full-ROM link was run during *this* follow-on. The input-only emulator regression runs previously SHA-verified unfixtured binaries. The GitHub PR source and tests must be run together from an exact checkout for source-exact certification.
5. The PNT bytes here are read directly from VRAM through openMSX, not inferred from the model; no generic class=solid policy was introduced.

No GitHub Actions, destructive edits, source SMS ROM or user gameplay data published.