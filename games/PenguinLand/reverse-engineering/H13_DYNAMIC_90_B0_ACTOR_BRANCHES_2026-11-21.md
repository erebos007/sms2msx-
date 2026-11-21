# H13 — Actor-specific 90h/B0h control-flow effects and source-Level01 contact anchors

Date: 2026-11-21 | Agent B | Issues #3/#4 | Original ROM-static proof only.

## Source and scope
Original user-supplied `Penguin Land (USA, Europe).sms` reopened locally, **131072 bytes**, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`, verified. All PC addresses below lie in the fixed 0000–3FFF ROM bank. H10–H12 establish source-code 80→90→80 and A0→B0→A0 overlays; H13 establishes where these generated classes alter actor-state paths. This is **not** a measured gameplay contact or global solidity classification.

## Player record C400, state 02h (0D05h handler)

At `0D3Eh`, `B=(IY+08h)=integer X; C=(IY+06h)=integer Y`. `CALL 07A6h` samples `(X−5,Y)` and `(X+5,Y)` using `0744h`, writing C281/C282, leaving B as X+5. The caller ORs both and applies `AND E0h`. A zero result branches immediately to `0E9Eh`. If nonzero, it calls `0744h` **again at (X+5,Y)**, masks F0h, tests `CP B0h` and jumps to `0E9Eh` on equality. `0E9Eh` sets `(IY+1)=03h`, writes `C295=04h`, clears C296 and the two bytes of actor vertical velocity (+0Dh/+0Eh). This is a player **state transition and vertical velocity reset**; it does not by itself establish whether B0 is physically solid.

Consequence: a generated B0h tile at the **right-side sample** causes a branch into this state-03 transition in this player state. Even if the left sample is B0 and the right is not, this particular `CP B0` depends on the right-side query; do not collapse both sides into an unconditional B0 collision.

## Player record C400, state 03h (0FECh handler, branch at 11D2h)

`11D2h: CALL 07A6h; AND E0h; RET Z`. For nonzero OR, `11D8h: CALL 0744h; AND F0h; CP B0h; RET Z`; the extra query again uses the X+5 value of B. Therefore B0h **suppresses the subsequent transition to state 02h** via an early return. If not B0, the code tests E0h, conditionally reads C19Ch, then at `11E7h` sets actor state 02h, zeroes its Y fractional byte and snaps Y integer to a multiple of 16 before other bookkeeping. This is a **state/vertical alignment gate**, not a universal wall predicate.

Nuance: `0744h` normally returns 00h for E0h when C19Ch!=0, while preserving C2A6 side effect. Thus `11E0h`'s subsequent `CP E0 / C19C` check is redundant on the normal byte-verified `0744h` return path with unchanged C19C. Do not remove it from a source-faithful implementation merely because it appears redundant.

## Secondary/egg actor C440, state 13h (162Bh handler)

At `16D4h`, the actor's integer X/Y are loaded into B/C and `CALL 0744h` directly samples **(X,Y)**. `AND F0h; RET Z; CP 90h; RET Z`. Consequently a temporary **90h** class behaves identically to class **00h for the purpose of this specific early return**: the later checks starting `16E3h` are skipped. Other class values continue to those checks; do **not** call them globally impassable. This result applies only if the handler reaches 16D4h; earlier actor and collision gates may bypass it.

## Source-Level01 anchored probes (original 440-byte record at ROM physical 10000h)

The Level01 source record is hash-verified: SHA-256 `7b0a0e0323f1ff81e612e87e988dceb85b3bb96c93473377ebfdb6d22659b99f`. It is a 16×55 nibble macrocode grid; coordinates are **(macrocolumn,macrorow), zero-based**. Each macrocell expands into 2×2 SMS 8×8 tiles.

| Macrocell coordinate | Original code/class | First 8×8-cell coordinate | Interaction hypothesis to instrument |
|---|---|---|---|
| (11,36) | 04 / 80h | (22,72) | Button2 creates transient 90h; trace egg state13 (X,Y) center sample |
| (9,36) | 05 / A0h | (18,72) | Button2 creates transient B0h; trace player state02/03 X+5 probe |
| (2,9) | 07 / E0h | (4,18) | Control C19C and sample 0744 E0 suppression; **not** a 90/B0 tile |

These anchors are verifiable **ROM data**, not actual 8.8 actor coordinates, displayed-frame measurements, nor a Gearsystem replay. Name-table row modulo 32 and camera/streaming must be mapped in a real SMS emulator before using them as live VRAM addresses. No claim that the player or egg can reach the listed contact in a given initial frame.

## Regression and next discriminating test

Run `python3 tools/re/penguinland/verify_h13_class_90_b0.py /path/to/private_original.sms`. It verifies private ROM identity, five exact instruction spans (0D3E,0E9E,11D2,16D4,16E3), handler table states 02/03/13, Level01 record SHA and anchor codes, and 15 synthetic class/gate assertions. Executed locally on original ROM: **PASS**. No SMS emulator run or GitHub Actions.

Next dynamic validation: create a deterministic save-state just before an original Button2 interaction at source macro (11,36)/(9,36); watch VDP name words and 0744 readback at same world coordinate; log C400/C440 integer/fraction positions and actor state/velocity, C29C/D timers and C19C, frames when classes 90/B0 appear/disappear, and branch PC 0D52,11D8,16DA. Compare three cases: class before mutation, while overlay active, after restoration. Test this before claiming either actor can pass through these classes.

**Handoff:** ready for Agent A as **partial state-specific predicates**, NOT a complete solid/empty lookup. HIGH confidence static paths/source anchors; UNKNOWN dynamic reachability, physical response and real frame counts. Agent C handles review/integration; no ROM, renderer code, Actions or merges.
