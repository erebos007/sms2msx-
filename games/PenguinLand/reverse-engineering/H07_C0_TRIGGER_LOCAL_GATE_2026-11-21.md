# H07 — Exact local class gate preceding C0 mutation event

Date 2026-11-21 | Agent B | Issue #4 | source ROM SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`; original uploaded ROM physically read/hashed this session.

**Dependency:** H06 PR #11 independently proves the queued event replaces 2×2 VRAM name words through phase classes C0→60→00. H07 derives the earlier producer's local predicate. Neither contribution changes Agent A runtime or merges other PRs.

## Exact static Z80 path (fixed bank 0, CPU=physical)

At `1525h`: `LD B,(IY+08h)`, `LD C,(IY+06h)`, `PUSH BC`, `CALL 07A6h`, `AND E0h`, `POP BC`, `JP Z,15EEh`. H03 proves 07A6 samples terrain attributes at `(X−5,Y)` and `(X+5,Y)`, stored `C281/C282`.

`1534h..1545h` then performs `LD A,(C281h); LD D,A; LD A,(C282h); XOR D; JR NZ,1546h`. If the two classes are equal, it additionally tests `D & F0h == 90h` and jumps to `15EEh` on equality. If the classes differ, that 90h test is skipped.

At `1546h`: `CALL 0744h` with preserved `B=X,C=Y`: **a third center sample**. It tests `(returned_class & F0h)==C0h`; only on equality does `1550h` write `C2A2=1` and aligned `C2A3`. Both Y and class can depend on scroll and mutable VRAM, and 0744 has its E0/C19C side effect (not relevant to center C0 equality itself).

## Exact local predicate (after execution reaches 1525h)

```text
left   = terrain_0744(X-5, Y)
right  = terrain_0744(X+5, Y)
if ((left | right) & 0xE0) == 0: goto 15EEh
if left == right and (left & 0xF0) == 0x90: goto 15EEh
center = terrain_0744(X, Y)
if (center & 0xF0) == 0xC0: C2A2=1; C2A3=macroblock_align(name_addr_from_center)
```

This is not a generic 'break if Button 2 pressed' condition. The direct code path reads no controller bits here; whether Button 2 or an actor transition leads into this handler must be traced through its enclosing C440 state 12 and the player/egg interaction. Likewise the dynamic appearance of 90h remains unverified in Level01.

## Discriminating synthetic class vectors

| left | right | center | C0 event queued? |
|---|---|---|---|
| 00 | 00 | C0 | No (OR & E0 = 0) |
| 00 | 20 | C0 | Yes |
| 20 | 20 | C0 | Yes |
| 90 | 90 | C0 | No (equal class 90 exception) |
| 90 | 20 | C0 | Yes (unequal bypasses exception) |
| 20 | 20 | 60 | No (center not C0) |
| E0 | 00 | C0 | Yes if 0744 returns E0 (C19C=0); otherwise both samples could become zero |

Run `python3 tools/re/penguinland/verify_h07_c0_gate.py private_original.sms`: hash gate and exact Z80 sequence at 1525..155B, plus seven class-gate model checks. Local prototype execution PASS; prototype SHA-256 `95b74bdd0a5512aec9ec5e00a4e15063873e6b19d26ec6d08c2d8f7cd487d5f5`. Committed script uses a CLI parameter and is equivalent, not byte-identical.

**Confidence HIGH:** original ROM bytes, direct local conditions, three probe positions. **Unknown:** event triggering by player input, dynamic preconditions entering state handler and frame timing, contact physics and egg motion. Next Gearsystem test: break at 1525,1534,1546,1550 with B/C/C281/C282/IY, full name words, controller input and state; record bypass reasons and event queue insertion. Keep input scripts deterministic and verify ROM hash. Coordinator should review H06 before H07 if taking a dependency ordering.
