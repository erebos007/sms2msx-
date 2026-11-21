# H17 — Partial local dynamic sweep, Button 2 and actor-state observations

2026-11-21 | Agent B | Issues #3/#4 | Gearsystem 3.9.25 original SMS execution; Agent C reviews PRs. **Not a completed 90h/B0h validation.**

## Source identity / environment

Private ROM `Penguin Land (USA, Europe).sms`, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. User-supplied Gearsystem 3.9.25 plus user-supplied SDL3 and sndio packages extracted locally; all ELF dependencies resolved. MCP frames advanced synchronously; no GitHub Action. Canonical START01 boot/control replay H16, followed by attempted systematic right-motion + Button 2 contact sweep.

## Actual observed controller contacts

For each sweep iteration, input Button 2 pressed for one effective frame, released, and the simulator advanced 36 frames; on subsequent iterations right was held 8 frames first. The original player's starting state was C401=02h at frame boundary 1497, integer (X=136,Y=80). Observed immediately after each Button 2 pulse:

| Frame boundary | Player state | Integer X,Y | C29C | C29D | C19C |
|---:|---:|---|---:|---:|---:|
| 1498 | 04h | (136,80) | 0 | 0 | 1 |
| 1543 | 02h | (136,80) | 0 | 0 | 4 |
| 1588 | 04h | (136,80) | 0 | 0 | 0 |
| 1633 | 02h | (136,80) | 0 | 0 | 5 |
| 1678 | 02h | (139,80) | 0 | 0 | 0 |
| 1723 | 02h | (143,80) | 0 | 0 | 3 |
| 1768 | 02h | (147,80) | 0 | 0 | 2 |
| 1813 | 02h | (151,128) | 0 | 0 | 1 |

**Observations:** the player did enter state 04h on certain contacts, returned to 02h, later moved and fell. The temporary overlay counters C29C/C29D were both zero at each captured Button 2 boundary. This does **not** exclude unobserved short-lived overlays between captures, but none are proven. C19C varies; causality to controller input or the mutating name table is not established. Source data (24 JSON snapshots) lives at private local path `/mnt/data/gearsystem3925/partial-contact-sweep.json`, SHA-256 `c3f86dfc7d73fafdcddd1ce07649c43955ec960b7ce0a2c43446c1f3d6c0110d`. Never commit proprietary ROM, screenshots or private trace bytes without separate review. The sweep was interrupted by execution-time limit after 8 contacts, **not** by an emulator crash.

## Essential limitation: do not infer VRAM semantics

A separate attempt to read VRAM memory area 8 at offset 3800h during gameplay yielded all zero bytes, despite nonempty gameplay state. This may reflect MCP memory-area offset/addressing or emulator view semantics; it is **NOT evidence that the name table is empty**. Before claiming any class overlay, verify the VRAM read with a different valid method: name-table writes break at 237Dh, CPU-observable `0744h` return, VDP regs and ideally screenshots with known nonempty output.

## Priority order maintained

1. Trigger and observe **80→90→80** and **A0→B0→A0** in original ROM, with state effects in C440 state13 and C400 state02/03; break on class handlers 0F8Eh,0F6Dh and timer restorers 08A2h/08CCh, sample C29C/C29D each invocation rather than every 36 frames. Source macros (11,36) and (9,36) are far below the initial spawn; **do not assume random nearby Button2 input reaches them**.
2. Measure **actual display-frame** lifetimes while distinguishing service counts; register scroll mode C15A.
3. Class40h: break at 0F57h, 196Ah,19DBh,1A09h; track actor state 23/24/25 and class00 descriptor write.
4. Complete egg C0h 1547h/3550h mutation queue and remaining ordinary-player/egg collision and C19C/E0 tests.

## Recommended next experiment

Use **one verified first-Level01 route to source macros (11,36), (9,36)** or derive nearer visible target positions from trusted VDP name-table mapping; save just before input. Avoid repeated cold replay of all 1497 frames. Install PC breakpoints before stepping, and at each hit capture C114, C400/C440, C29C/D and VDP write address. Make a timed serial log of per-frame state for only the relevant 40 frames. Avoid an unconditional single-byte RAM patch in lieu of a legitimate original-gameplay contact.

**Confidence HIGH** for recorded original-SMS snapshots; **LOW/UNKNOWN** for 90/B0 reachability at these positions and for physical properties; no dynamics of those classes yet. No runtime MSX2 change, GitHub Action or merge.
