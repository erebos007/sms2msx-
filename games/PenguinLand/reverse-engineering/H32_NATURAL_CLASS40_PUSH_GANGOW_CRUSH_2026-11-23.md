# H32 — NATURAL Level01 class40 rock push, fall and Gangow crush (frames 4981–5164)

Agent B | 2026-11-23 | Issues #3/#4 | **First authenticated full original-SMS input-only rock-to-enemy gameplay sequence**, with two controlled counterfactuals. Agent C owns review/merge.

## Provenance, controls and scope

User-provided **`Penguin Land (USA, Europe)_COLISION40h(1).chimeraProject`**, a ZIP of `project.json` and `input.input`, 5241 frame rows. SHA-256 **`972d40b12fcb9dca21e454de7d0b977d58c325405536425be5abc686c42dd0e3`**. The original private 131072-byte SMS ROM SHA-256 is **`4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`**. Gearsystem 3.9.25 Linux x64 headless MCP with locally extracted SDL3/sndio packages. Inputs replayed **from boot to frame5240** without modifying original CPU, RAM or VRAM. Original frame4980 save checkpoint `collision_4980.gs` SHA-256 `b2398952dd9e87f2b9fd0043befb130cff3fffaafbec57f7dd0d8791f4987713`, private, not uploaded or committed.

User-identified interaction: Overbite (player) jumps and pushes the source class40 rock left, which falls on the bear enemy (manual name **Gangow**). Recorded controller edges: **4981 Button1 press (jump), 4983 Left press, 4988 Button1 release, 5004 Left release, 5010 Left press, 5020 Left release**. No Button2 press during this interaction; the last earlier Button2 release is frame4600. **Do not conflate with H19 instrumented Button2 branch PC0F57, 23→24→25**.

## Original name-table and moving-rock conversion

Source macro **(9,9)**, 16×16 block at original SMS screen X144..159,Y144..159, VRAM name words `3CA4h,3CA6h,3CE4h,3CE6h`. SMS high-attribute nibble 40h:

| Frame boundary | Name words in little-endian hex | Actor C4C0h (slot03) | X,Y pixels |
|---:|---|---|---|
| 4980 | 4108 4109 410A 410B | Inactive | Terrain rock |
| 5002 | 4108 4109 410A 410B | Inactive | Terrain rock |
| **5003** | 4108 4109 410A 410B | **22h** | 151,160 |
| **5004** | **033C 033D 033E 033F** (class00) | **22h** | 150,160 |
| 5010 | 033C 033D 033E 033F | 22h | 144,160 |
| 5017 | 033C 033D 033E 033F | 22h | 137,160 |
| **5018** | unchanged, class00 | **25h** | 136,160 |
| 5020 | unchanged | 25h | 136,160.25 |
| 5030 | unchanged | 25h | 136,176.5 |
| 5035 | unchanged | 25h | 136,194 |
| 5038 | unchanged | 25h | 136,207.5 |
| **5039** | unchanged | **slot freed** | rock no longer active |

The push actor in **state22h** travels **left exactly one pixel per displayed frame**, from X151 to X136. Once aligned, it enters state25 at 5018 and falls with increasing vertical displacement; the transient actor frees at5039. The four terrain name words remain class00 **past frame5240**, rather than immediately restoring class40 as in the H19 *different, instrumented Button2* path. Do not generalize one 40-class mechanic to all interactions.

## Rock falls on bear: dynamic evidence and exact CPU branch

Original bear actor **C600h (slot08), state31h**, initial Y192, moves horizontally to X145. Rock's falling state25 position near impact:
- 5030 rock X136/Y176.5; bear X145/Y192, both active.
- 5031 rock X136/Y179.5, bear X145/Y192, bear was still moving.
- **5032** rock X136/Y182.75, bear X145/Y192, bear **animation parameters change and horizontal movement stops**; bear record C603 low descriptor `73h→93h`, C60A `08→0C`, C60B `01→00`, C60C timer `06→01`. Bear stays in actor state31 but is in a changed animation/motion mode.
- Gearsystem memory-write breakpoint for **C603h** on the 5031→5032 step stops at **Z80 PC=2984h**, with **IX=C4C0h (moving rock) and IY=C600h (bear)**. This directly attributes the bear's state-parameter write to the rock/bear handler; not merely proximity.
- Bear remains visually/actor active but motionless at X145 and state31 until **5163**; **5164** it is released (C601→00h). Write breakpoint on **C601h** stops at **PC=1B40h**, with IY=C600, C117 already02.
- Original SMS scores **+200**: at **5164**, high-order packed-BCD score byte **C117h changes `00h→02h`**, while control branch remains00. Memory write breakpoint stops at **PC=1EABh**, with **IY=C600h**, exactly the bear actor. ROM routine `1E94..1EB1` adds packed BCD using `ADD/ADC` with `DAA`, consistent with C117 increasing by 02 for 200 points. The game's manual corroborates that Gangow crushed by a rock awards **200** points. Do not confuse this delayed award/cleanup with the first contact at5032.

## Controlled counterfactuals from identical checkpoints

**Test A — remove terrain class40 at natural frame4980, preserve everything else.** Load same private original checkpoint4980, change only high VDP attribute bytes at **3CA5,3CA7,3CE5,3CE7** from `41h→01h`; preserve pattern bytes, actors and ROM; replay **the exact same inputs**:
- No actor C4C0 state22/25 spawns at5003; no class40 push/fall.
- Bear C600 remains state31 and moving at frame5164 and **still active at frame5200**.
- C117 stays **00h** at5164 and beyond, versus02h in original.
This proves the original class40 tile is **necessary to this observed input-to-Gangow crush and scoring sequence**, with the explicit caveat that deleting the terrain also changes player path.

**Test B — disable only rock actor at frame5030, preserve terrain alteration and original prior events.** Save checkpoint on original sequence at5030 (`rockpush_5030.gs`, SHA-256 `56d74965e3de8eda34c8d2b133f4257b5452bc729933db81d7109c0a199fc213`), run identical 5031..5040:
- Normal active state25 rock makes bear stop at X145 on frame5032 and changes bear descriptor.
- Set only `C4C1=00h` at5030: bear **continues walking left** (X144.5 at5032, X143 at5035) and no collision descriptor change.
- Third comparison sets only `C601=00h`: original rock continues its falling state25 trajectory. No spurious score in this initial window.
This provides strong **direct causal isolation** of the rock–bear impact from concurrent player physics.

The natural witness is strictly input-only. Both counterfactuals are clearly **instrumented** RAM/VRAM alterations and are never described as natural gameplay.

## Agent A implementation handoff

Two independent ways to interact with class40:

1. **Physical push/jump mechanic (this H32, genuine gameplay)**: same source terrain class40 macro(9,9), **Button1 + Left**, creates actor **state22h** moving left by 1 px/frame; on reaching X136 state25 fall; mutates original 2×2 VRAM class40→class00 at5004; falling rock interacts with Gangow actor31 causing delayed death, award +200 and cleanup. This event **does not** execute a Button2 input at the critical instant. Implement *terrain-to-actor transfer*, dynamic actor collision, and score only when original conditions are proven, keeping world/PNT classes consistent.
2. **Button2 class40 actor path (H19, instrumented)**: state23→24 (64 services)→25, 40→60→00→40 on one exercised path. Its writer and restoration mechanism must not be borrowed to incorrectly restore the physically pushed rock. **PC0F57 natural Button2 trigger remains P1 open**.

Other P1 80h/A0h natural contacts still unresolved. No GitHub Actions, runtime modifications, destructive operations or merge.

## Evidence and validation

- Original full replay `rockpush_trace.json` SHA-256 `96cab6e06995b59fdb29ab980f5ad144f616d76d054b215d6366b4f14433ebb5`.
- Exact per-frame rock phase and bear timer `rockpush_framewise.json` SHA-256 `f6252ba359099d9d638bb37d31a660d07b998ac77b202c35709c0e4a11432c67`.
- Class40-vs-no-class40 identical-input experiment `rockpush_4980_class40_counterfactual.json` SHA-256 `d7c1bcbad60600414729a9b8d3b178366b5419d41353ec54c8aa7d3ae04d2647`.
- Direct rock-vs-bear checkpoint5030 experiment `rockpush_5030_contact_causal.json` SHA-256 `8376f3f103b8c5168d4035938ce940c58c65fa73b06224cb4db59ee3b318082c`.
- CPU write breakpoints: `impact_break.log` PC2984 for C603 with IX=C4C0/IY=C600; `score_break.log` PC1EAB for C117 with IY=C600; `bear_break.log` PC1B40 for C601.
- Local checker `tools/re/penguinland/verify_h32_class40_push_gangow.py` ROM/movie hash-gates original frames, actor22→25, class40→00, bear release and score difference, both counterfactuals: **PASS**.
- Private evidence bundle `SMS2MSX_AgentB_H32_Natural40_RockPush_Gangow_2026-11-23.zip` size **45016**, SHA-256 `7adfc9935dee7fef832b284d838da5bc2848323e912332b3fe5915101975c3f2`, no ROM, emulator save state or user Chimera project bytes distributed.

**Confidence VERY HIGH** for direct original Z80/VRAM/RAM state, dynamic actor causality, delayed BCD score and source actor identities. Narrative label Gangow from original manual, not ROM symbol. The precise entire jump/push handler before 5003 is still to be disassembled; do not claim every branch condition verified.
