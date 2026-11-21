# H12 — Button-2 class 40h creates a timed actor that clears a 2×2 terrain block

Date 2026-11-21 | Agent B | Issue #4 | Original SMS ROM source-verified. Agent C handles review/merge.

## Provenance
User-supplied original `Penguin Land (USA, Europe).sms` 131072 bytes SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`; source hash recomputed this session. Fixed-bank CPU addresses = physical ROM offsets. No SMS emulator frame replay conducted.

## Cross-routine proof

1. H10 correct class `40h` Button-2 dispatch to **0F57h**, not H09's erroneous 0F56h. `CALL 0C49h` selects free slot from actor pool C4C0/C500/C540 (RET NZ if none). On success `(IX+25)=C`, `(IX+26)=B` save target terrain name-word address and `(IX+1)=23h` activates state 23.
2. Dispatch table `1B5Ch+2*23h=1BA2h` points to **196Ah**. Its setup changes this actor to state **24h**, selects sprite descriptor pointer **1AE4h** (earlier verified as a multi-sprite descriptor), initializes auxiliary fields and **`(IY+27h)=40h` = 64 effective state-24 service iterations**. `(IY+25/26)` carry the saved target address from step 1.
3. State table for 24h points to **19DBh**. `DEC (IY+27h)`; `JR Z,19FDh`. Nonzero paths update presentation/coordinates and return; they do not execute the final terrain clear. Since the timer starts at 40h, zero is first reached on the **64th service of state 24h**, assuming one handler invocation per relevant update and no other rewrites of +27h.
4. At `19FDh..1A1Eh`, on expiration, restore X fields from saved actor fields, set `(IY+1)=25h`, load target VDP address from `(IY+25/26)` into DE with high-byte `OR 40h`, load **A=00h**, call **237Dh** to write descriptor 00h to the target **2×2 SMS name-table block**, and call `1A9Fh` for a further response (its gameplay meaning unproven in this milestone).
5. Source descriptor index 00h, pointer table at `242Bh`, resolves to `2447h` with four name words **0100h 0100h 0100h 0100h**. All four have class **00h**. Thus the terminal state-24 action **truly removes/clears the original class at the selected 2×2 destination**. This is a real VRAM name-table mutation, not just actor animation.

## Minimal finite-state model

```text
on player Button2 and masked terrain class 40h (after earlier geometry guards):
    slot = first free of actor records {C4C0,C500,C540}
    if no slot: return without this effect
    slot.name_address = BC
    slot.state = 0x23

state_23:
    slot.state = 0x24
    slot.timer = 0x40
    initialize sprite/motion fields

state_24:
    slot.timer -= 1
    if slot.timer != 0:
        update actor presentation and return
    slot.state = 0x25
    vdp_write_2x2(slot.name_address, descriptor[0x00])
    call 1A9Fh  # unknown additional response
```

This model does not claim 64 displayed frames after the Button-2 press; it counts effective **state-24 updates**. Additional delay from initial state-23 dispatch, input/game-mode gates and other actor scheduling must be measured dynamically. A class-40 contact does not guarantee mutation if `0C49h` cannot allocate an actor.

## Validation

`python3 tools/re/penguinland/verify_h12_button2_class40_actor.py original.sms`: checks SHA and size, source signatures at 0F57h,196Ah,19CCh,19DBh,1A09h; state dispatch for 23h/24h/25h; 64-step timer arithmetic; descriptor code0 four words class00h. Local prototype PASS on actual uploaded source ROM. No emulation, no private ROM committed.

## Impact and next steps

Agent A: source-grounded **third Button-2 mutation behavior**. Class 40h branches to a limited actor pool, delayed 2×2 tile replacement with class 00h. It is distinct from H10/H11's reversible class 80→90→80 and A0→B0→A0, and H06 egg-trigger C0→60→00. Use existing SAT/actor pool and mutable WORLD/PNT; avoid immediate tile removal on Button-2 frame. Unknown: precise sprite life-cycle and whether post-clear state 25 influences physics; monitor under original ROM.

Agent C: review H10 #17 and H11 #18 before integration assumptions; H12 independent PR from current main. Issues #3/#4 remain open for real original-ROM contact traces, original input timing and actor physics. No Actions or merges.

**Confidence HIGH** in ROM bytes, branch state machine, timer ticks and descriptor class; **UNKNOWN** for real elapsed frames, actor physical meaning and contact reachability.
