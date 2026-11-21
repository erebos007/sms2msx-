# H11 — Button-2 temporary 90h/B0h terrain classes expire and restore 80h/A0h

2026-11-21 | Agent B | Issues #3/#4 | Direct original SMS ROM static proof. Agent C owns PR validation/integration.

## Provenance
User-supplied ROM `Penguin Land (USA, Europe).sms` rehashed this session: 131072 bytes, SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. CPU 0000..3FFF fixed-bank offsets equal physical ROM bytes. This report extends H10, which corrects H09 JR targets and identifies dynamic classes 90h/B0h.

## Creation and restoration

| Interaction | Producer in H10 | Temporary class (four 2x2 name words) | Countdown RAM | Stored VDP destination | Restore code / class | Post-restoration actor test |
|---|---|---|---|---|---|---|
| Original 80h branch | 0F8Eh, after guards 0F96..0FB0, then 0FB1..0FC3 | 90h via descriptor code 0Ch → 2497h | C29Ch=20h | C29Eh:C29Fh (BC from write coordinates) | code 04h → 2467h → **80h** at 0896h..08A2h | 08A3h..08B3h: C440 actor rectangle test through 0C1Ch; if carry, C110h=80h |
| Original A0h/B0h branch | 0F6Dh..0F8Ch (special A0h-masked class) | B0h via descriptor code 0Dh → 249Fh | C29Dh=20h | C2A0h:C2A1h (HL adjusted by DEC) | code 05h → 246Fh → **A0h** at 08C0h..08CCh | 08CDh..08DDh: C400 actor rectangle test through 0C1Ch; if carry, (IX+1h)=0Ah with IX=C400h |

The original Z80 byte sequence at 088Ah..08B3h is: `LD A,(C29C); OR A; JR Z,08B4; DEC A; LD (C29C),A; JR NZ,08B4; LD DE,(C29E); LD A,40h; OR D; LD D,A; LD A,04h; CALL 237Dh; LD HL,(C29E); LD IX,C440h; CALL 0C1Ch; JR NC,+5; LD A,80h; LD (C110h),A`. Analogous C29D restoration starts at 08B4h and uses descriptor 05h, then checks IX=C400h and conditionally writes actor state 0Ah. The reported overlap responses are **conditional** on the carry from 0C1Ch, not guaranteed with every expiration.

## Deterministic service-count timeline

`C29C` and `C29D` are initialized to 20h (32). In their servicing path, `DEC A` happens once per invocation **when the corresponding counter is nonzero**; restoration code is reached on the transition 01h→00h. Thus, absent intervening writes/resets:
- Servicing counts 1..31: overlay retained (counter 1Fh→01h).
- **Service count 32:** overlay is rewritten with original class (90h→80h; B0h→A0h).
- On restoration, optional overlap branch can affect egg/game-state or player actor, as detailed above.

This does **not** prove 32 displayed frames or an unconditional 32/60-second wall-clock duration. Determining which frame service invokes 088Ah, how C15A affects it, and real replay timing remains required. Full live persistence also depends on competing VRAM writes.

## Original descriptor verification

ROM descriptor pointer table `242Bh+2*code` yields:
- Code 04h: 2467h → `8110 8111 8112 8113`, class 80h;
- Code 05h: 246Fh → `A114 A115 A116 A117`, class A0h;
- Code 0Ch: 2497h → `9110 9111 9112 9113`, class 90h;
- Code 0Dh: 249Fh → `B114 B115 B116 B117`, class B0h.

These are actual 16-bit name-table words; class is `(word >> 8) & F0h`. Consequently the reversible overlays are real class mutations, not a sprite-only effect. They are independent of the H06 C0→60→00 animation queue.

## Validation

Run `python3 tools/re/penguinland/verify_h11_overlay_lifetime.py original.sms` to verify SHA, both restoration routines and overlap-response opcodes, four descriptor sources, initial timer write and exact 32-step arithmetic. Local Python test against the user-supplied ROM: **PASS**. Test exercises a static state-transition model, not an SMS emulator or runtime replay. No source ROM checked into GitHub.

## Handoff to Agent A / Agent C

**Agent A:** Distinguish *temporary* Button-2 80→90→80 and A0→B0→A0 2×2 terrain changes from persistent/animated egg C0→60→00. Keep independent timers and original-class restoration; avoid global solid bool assumptions. On restoration, preserve the documented C440 or C400 overlap tests, pending dynamic confirmation.

**Agent C:** Review after H10 PR #17. No automatic merge by B. Issue #4 remains open until input/actor-state/frame-level replay and observed VRAM changes are confirmed. No GitHub Actions, no runtime modifications.

**Confidence:** HIGH for opcode arithmetic, class table and conditional actor response; UNKNOWN for displayed frames and observed effect frequency.
