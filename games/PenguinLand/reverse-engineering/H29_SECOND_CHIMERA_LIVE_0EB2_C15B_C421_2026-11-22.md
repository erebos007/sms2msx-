# H29 — P1 live C15B/IY+21 at Button2 PC0EB2 in second 3020-frame Chimera movie

Agent B | 2026-11-22 | Issue #4 | **Original SMS code execution, no memory injection**.

## Provenance

- Original user-supplied SMS ROM: 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- User-supplied *second*, 3020-input-row `Penguin Land (USA, Europe)_START01.chimeraProject`: SHA-256 `ccfc9f63a3fb85e156c19f01dd16f224dd2b9c8dd295bb5e8d0e41c99b617ac2`. It is distinct from the earlier 1497-frame canonical replay used for H26.
- Gearsystem 3.9.25 headless MCP with original unmodified ROM and original controller transitions. One natural full movie replay to input boundary **frame2808**, save-state file `/mnt/data/replay_env/h29_2808_second_chimera.gs` with success, SHA-256 `ed33ec9c48625a523a5be14383b4596746f03fd70af3437860b9473c2f6be979`. Savestate contains emulation data and remains private.
- Set execution breakpoint **PC=0EB2h** just before applying frame2808 Button2 press; step one emulated frame. Gearsystem stops at PC0EB2 with `frames_executed=0` because breakpoint interrupted the frame (expected), not because game crashed.
- Private exact CPU/RAM snapshot `/mnt/data/replay_env/h29_second_chimera_0eb2.json`, SHA-256 `8a1226eac978af152b7269423a550773b1b65d35709214f2d6334e7ed38e4971`. No ROM or binary savestate published.

## Direct measurements (not inference)

| Original source | Actual value at 2808 PC0EB2 | Meaning |
|---|---|---|
| Z80 PC | `0EB2h` | entry to player Button2 gated dispatch |
| Z80 IY | `C400h` | player actor |
| `C401` | `02h` | player state02 |
| `C114` | `20h` | fresh Button2 edge |
| `C15B` | **`00h`** | no vertical scroll offset at entry |
| `C421 = (IY+21h)` | **`00h`** | choose 16px *left* neighbor (−4 SMS name bytes) |
| `C407:C408` | **`7A40h`** | X=122.25 px in 8.8 fixed point |
| `C405:C406` | **`5000h`** | Y=80 px in 8.8 fixed point |
| `C19C` | **`04h`** | actual source mode value, not a universal solidity flag |
| pre-input four target words at 3A98..3ADA | `2104 2105 2106 2107` | original naturally encountered class20 terrain |

The original CPU stopped with A=20h, AF=2031h, IY=C400, PC0EB2, without altering game CPU or video memory. Subsequent same-movie H22/H23 captured original dispatch PC0F42 and four-word terrain mutation 20→60→00. The measured two P1 fields are **identical to H26's first natural 1497-frame scenario**, while player X is different; no general assertion that scrolling or direction is always zero in Penguin Land.

## P1 completion and outstanding cases

**P1 measurement now done in two independent input-only replay situations**: H26 at frame1497 measured `C15B=00, (IY+21)=00`; H29 at frame2808 measured the same actual source registers. H27 separately established natural rightward input flips `C421=01`, changes class20 target base from `3A9C` to `3AA4` and permits natural descent as far as player Y160; however `C421=01` has not yet been captured at **PC0EB2** in that third route.

**Other P1 still open:** original unmodified-gameplay contact with class40 PC0F57, class80 PC0F8E, classA0 PC0F6D. Source unique class80 at macro(11,36), A0 at macro(9,36), class40 promising at (6,22)/(5,33)/(7,33) after clearance. H27 natural route reaches only Y160; no claim of special trigger.

**P0 already closed by H28 / PR #39**: checkpoint2858 counterfactual directly proves zero-class egg state12→13 branch at PC1532 on frame2859 (normal AF0054→15EE vs controlled AF6034→1535).

**Regression checker:** `tools/re/penguinland/verify_h29_chimera_0eb2_live.py` validates actual source ROM SHA/opcodes, input movie SHA, original Z80 PC/IY, actor state, C15B/C421, controller edge and checkpoint source hash; executed locally PASS.

Confidence VERY HIGH for original CPU/RAM readings and checkpoint replay. No Actions, merges, ROM upload, Agent A runtime modifications.
