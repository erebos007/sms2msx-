# H09 — Button 2 direct player branch is distinct from C0 egg event

Date: 2026-11-21 | Agent B | Issues #3/#4 | source `Penguin Land (USA, Europe).sms`, length 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310` freshly checked locally.

## Input provenance

At `06EFh`, normal input service tests game-mode flag `C110h & 20h`; when not gated, reads controller port `DCh`, forces upper bits, complements active-low input, saves old state at C115h and stores newly asserted edges at `C114h` (via XOR of previous/current followed by AND new). In the SMS controller mapping, bit 4 is Button 1; bit 5 Button 2. This matters: the player handler tests **edges** here, not continuous holding.

In `0D05h` state 02 handler:

```asm
0D5C LD A,(C114h)
0D5F BIT 4,A
0D61 JP NZ,0E62h      ; Button 1, jumps to state-03 upward-velocity setup
0D64 BIT 5,A
0D66 JP NZ,0EB2h      ; Button 2, separate terrain interaction
```

Because bit 4 is tested first, a simultaneous Button 1+2 edge prioritizes the state-03 branch; Button 2 handler is not entered at this point. This statement is local to this handler and does not exclude other input consumers.

## Button 2 first probe

```asm
0EB2 LD A,(IY+08h)    ; player integer X
0EB5 AND F0h          ; X aligned to 16 px
0EB7 LD B,A
0EB8 LD C,(IY+06h)    ; player integer Y
0EBB CALL 0766h       ; scrolling-aware SMS name-table VRAM address
0EBE INC HL
0EBF LD D,H
0EC0 LD E,L
0EC1 CALL 04F9h       ; read name high byte
0EC4 AND E0h
0EC6 RET Z            ; first class 00/10
0EC7 CP A0h
0EC9 JP Z,0F6Dh       ; first class A0/B0 (both masked to A0)
```

Note: `0766h/04F9h` are raw name-entry query helpers, so direct read at the first probe does not automatically include `0744h` special E0/C19C return suppression. Subsequent geometric/directional tests from `0ECEh..0F2Ah` can exit before the next class selection and must NOT be omitted in an implementation.

## Subsequent conditional dispatch

If execution reaches the later probe:

```asm
0F2B DEC BC
0F2C CALL 04F9h
0F2F AND E0h
0F31 CP 20h; JR Z,0F41h
0F35 CP 40h; JR Z,0F56h
0F39 CP 60h; JR Z,0F6Bh
0F3D CP 80h; JR Z,0F8Dh
0F40 RET
```

This switches on the **masked `E0h` class**, not the full `F0h` class. Thus 20/30 are indistinguishable at this exact comparison, as are 40/50, 60/70, 80/90. The Level01 static initial map includes class 70h, which reaches 60h branch if sampled here; this is a local branch statement, not proof of the resulting action. The early A0 branch similarly conflates A0/B0.

## Separation from H06/H07/H08

- H09: Button-2 edge causes execution of the **player** path at `0EB2h`, with 16-pixel X alignment and direct VRAM queries; some branches write interaction state and animation requests.
- H07: The `C0h` `C2A2/C2A3` event is in **egg state 12** via `1525h..155Bh`. H08 shows an actor-C580 prefilter can bypass it altogether.
- The exact causal link (if any) between a Button-2 press and later egg C0 event has **not** been shown. Do not merge the two mechanisms into one 'button destroys C0' rule.
- Precise effects at `0F41/0F56/0F6B/0F8D` and intervening gates require separate tracing and runtime corroboration.

## Validation

`python3 tools/re/penguinland/verify_h09_button2_dispatch.py original.sms` checks source ROM identity, exact instruction spans `06EF,0D5C,0E62,0EB2,0F2B` and ten **synthetic** dispatch vectors including simultaneous button edges and an explicit intervening-gates guard. The local model was checked with identical byte signatures against the provided ROM; no Gearsystem run was performed.

Confidence HIGH in controller bit flow, direct Z80 conditions and dispatch addresses; UNKNOWN for detailed Button-2 contact outcomes and original frame response. Agent A can separate jump/dig input edges and original classification gates without treating state 12 C0 as a direct button press. No ROM asset, runtime code, GitHub Actions or merges.
