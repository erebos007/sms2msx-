# H26 — P1 verified live C15B and player IY+21 at original SMS Button2 0EB2

Agent B | 2026-11-22 | Issue #4 | Source ROM 131072 bytes SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.

## Natural original-code breakpoint achieved

A deterministic input-only replay of the earlier **1497-frame** START01 sequence in Gearsystem 3.9.25 was performed again, distinct from the later 3020-frame movie. Starting from a fresh original SMS ROM boot: 686 frames no input; Button1 press 12 frames/release 111; Button1 press 12/release 344; Button1 press 8/release 324. At boundary1497, player C400 was state02 X=8800h Y=5000h; egg state12 X=B800h Y=5000h. No RAM, ROM, VRAM or register injections.

A code execution breakpoint was set at **PC=0EB2h** immediately before a genuine Button2 new press, then one synchronous frame was stepped. Gearsystem stopped on that breakpoint before completing the frame. This is an intentional partial frame, not an emulator failure: `frames_executed=0,success=false`. At the exact paused original Z80 instruction the following **RAM and CPU values were read**, not reconstructed:

| Source | Value | Interpretation |
|---|---|---|
| CPU PC | **0EB2h** | actual Button2 gate entry |
| CPU IY | **C400h** | player actor record |
| C401h | **02h** | player state |
| C114h | **20h** | new Button2 edge |
| C407:C408 (8.8) | **8800h** | player X=136 px |
| C405:C406 (8.8) | **5000h** | player Y=80 px |
| **C15Bh** | **00h** | original SMS scroll offset |
| **C421h=(IY+21h)** | **00h** | selects left-hand neighbor delta−4 SMS name-table bytes |

This proves the two missing dynamic fields on **one authentic original game contact**. No assertion is made that these values remain zero at the different 3020-frame Chimera contact at 2808. Previous full 2808 replay timed out again before breakpoint; do not substitute this capture for it.

Private capture local JSON `/mnt/data/replay_env/p1_h26_0eb2_1497.json` SHA-256 `ef5d54d1201f9f1ee6f5109175faa11cefa5804bc954cbb5b4703e6a59650326`. A standalone ROM SHA-gated verifier `tools/re/penguinland/verify_h26_p1_0eb2.py` was run **PASS** against actual local ROM and that capture. PC machine code at 0EB2 starts `FD 7E 08 E6 F0 47`. Test does not need or publish original ROM bytes.

## Original Level01 source positions verified directly from packed ROM

The 440-byte record at original physical ROM `10000h` encodes 880 4-bit macrocells in **row-major** order, **high nibble first, low nibble second** per byte. Source SHA-256 `7b0a0e0323f1ff81e612e87e988dceb85b3bb96c93473377ebfdb6d22659b99f`. Direct local scan confirmed:

- Code `2` → class **40h**, total **13** macrocells: `(9,9), (6,22), (1,29), (2,29), (13,29), (14,29), (5,33), (7,33), (5,38), (2,43), (3,43), (6,47), (7,47)`. Target requested by A `(5,33)` confirmed, but **(9,9)** is a closer candidate for no-injection Level01 contact.
- Code `4` → class **80h**, **only (11,36)**.
- Code `5` → class **A0h**, **only (9,36)**.

The original Level01 map is 16×55 **16×16 pixel** macrocells. The source coordinates above are *map-cell indices*, NOT necessarily currently visible VDP tile coordinates because of scrolling. Original 1497-frame screen VRAM had four class40 name words but **no 80/A0**, matching the need to reach another map portion before attempting those unique interactions. Do not claim the player has already reached any special cell.

## Available candidate movie coverage

The previously supplied Chimera analysis archive contains offline input-derived START02 (8843 frames, eight Button2 press edges) and START03 (4219 frames, two Button2 press edges). This archive **does not contain the original playable .chimeraProject, savestate or MP4 files for those two movies**; event metadata alone does not establish which class any press hit or whether independent movie beginnings synchronize with our boot. START04 (4471 frames) contains directional/jump input samples, no Button2 edges. Using them to claim special class contacts would be unsound.

## Acceptance and remaining P1

- **P1 C15B/IY+21 dynamic:** demonstrated at original ROM PC0EB2 on input-only frame1497, both 00. A second distinct contact at Chimera 2808 remains pending due to full-replay timeout.
- **P1 natural class40/80/A0:** original source targets verified; **none** validated by a no-injection CPU breakpoint yet. Required proofs: original controller transitions, PC0F57 (40)/PC0F8E (80)/PC0F6D (A0) with actor X/Y in 8.8, C15B, IY+21, 2×2 name words/VRAM changes, service counters and accompanying video frames. Prior H18/H19 instrumented class tests do **not** satisfy this acceptance.

Recommended next experiment: short original input-only movie from the same ROM boot/save state reaching **class40 macro (9,9)**; reuse `save_state/load_state` smoke-validated in H25 and install breakpoint 0F57 before pressing Button2. Follow with deliberate descent to source row36 to reach adjacent unique **A0 (9,36)** and **80 (11,36)**, detecting sprite/scroll position first. Do not infer collision semantics merely from source class.

Confidence HIGH: 1497 live CPU/RAM snapshot and ROM source coordinates. UNKNOWN: other gameplay contact results. No GitHub Actions, merges, copyrighted ROM upload or Agent A runtime edits.
