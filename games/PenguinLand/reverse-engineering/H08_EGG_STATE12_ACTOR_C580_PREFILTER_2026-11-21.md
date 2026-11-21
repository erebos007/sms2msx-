# H08 — State-12 egg event prefilter by actor C580 (ROM-verified)

Date 2026-11-21 | Agent B | Issues #3 and #4 | original SMS ROM direct hash and byte verification.

## Scope / dependencies

H06/H07 establish the downstream C0 name-table replacement schedule and three terrain samples of the egg state-12 path. This H08 resolves **whether control flow reaches H07 at 1525h**. Source original ROM (128 KiB) SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`, recomputed locally on attached `Penguin Land (USA, Europe).sms`. Fixed-bank CPU addresses equal physical ROM offsets.

## Byte-verified disassembly of state 12, 14F0h..1524h

```asm
14F0 LD IX,C580h
14F4 LD A,(IX+01h)
14F7 CP 32h
14F9 JP NZ,1525h          ; other C580 state -> terrain event candidate
14FC LD B,(IY+08h)        ; egg integer X
14FF LD C,(IY+06h)        ; egg integer Y
1502 CALL 0C37h           ; carry = this point inside IX rectangle
1505 JP NC,1525h          ; point outside -> terrain event candidate
1508 LD A,(IX+33h)
150B OR A
150C JP NZ,155Eh          ; point inside and field33 set: skip 1525h
150F LD L,(IX+0Fh)        ; actor velocity fractional X
1512 LD H,(IX+10h)        ; actor velocity integer X
1515 LD E,(IY+07h)        ; egg X fractional
1518 LD D,(IY+08h)        ; egg X integer
151B ADD HL,DE            ; 16-bit modulo 65536
151C LD (IY+07h),L
151F LD (IY+08h),H
1522 JP 155Eh             ; skips terrain event candidate
1525 ... H07 starts      ; paired X±5,Y probes; then center C0
```

The original `0C37h` helper (byte checked) derives both IX Y and X extents using `0C9Dh` and `0CB4h`, then uses `0C88h` point-in-interval comparisons. Prior RE confirmed a half-open rectangle in its dedicated report; do not infer precise visual pixel dimensions without inspecting C580 actor state.

## Proven local decision procedure

```text
if actor_C580.state != 0x32:
    enter_H07_terrain_gate()
elif not point_in_actor_C580_rectangle(egg.integer_x, egg.integer_y):
    enter_H07_terrain_gate()
elif actor_C580.field_33 != 0:
    continue_at_155E_without_terrain_gate()
else:
    egg.x_8_8 = (egg.x_8_8 + actor_C580.horizontal_velocity_8_8) & 0xFFFF
    continue_at_155E_without_terrain_gate()
```

**Important:** `field_33` is at `C5B3h` because IX=C580h; actor type/state `IX+1` is `C581h`. The egg's integer X,Y at `C448h,C446h`; full X 8.8 at `C447h:C448h`. The external actor's X velocity word at `C58Fh:C590h` (fractional low, integer high). C580 is an **external interacting actor record**, not demonstrated to be any particular gameplay enemy, elevator, or obstacle.

Under the 'inside rectangle and zero flag' path, the egg receives actor C580's horizontal velocity *immediately* at its X position; the code does not write the egg's own velocity `C44F:C450` in this prefix. The 16-bit addition is wrapping and can move X fractional bytes.

## Local regression

`python3 tools/re/penguinland/verify_h08_state12_prefilter.py <original.sms>` verifies three exact ROM code spans at `14F0h,0C37h,1525h` and six model vectors, including carry-out overflow `FFFFh + 0002h = 0001h`. Local Python prototype returned **PASS: original ROM SHA, 3 exact Z80 spans, 6 synthetic branch vectors**. There was no original-SMS emulator execution here; branch vectors are standalone models derived from the Z80 bytes.

## Integration and test next

Agent A: do **not** invoke the H07 C0 class event unconditionally each state-12 update. If C580.state=32 and egg point inside its rectangle, H07 event testing is bypassed. Whether the MSX2 port should model this external actor in its earliest Level01 slice depends on original gameplay reachability.

To validate dynamically, break at `14F0h,1502h,1505h,150Ch,1525h,1550h,155Eh`, log C581, C5B3, C58F:C590, egg C446/C447/C448, IX rectangle endpoints, controller state C113/C114, and post-step X. Use identical deterministic input with and without C580 actor overlap. Check actual instance type and timing before naming it.

**Confidence:** HIGH for original ROM, instruction control flow, byte addresses and arithmetic. MEDIUM for gameplay role ('external interaction prefilter'), UNKNOWN for its dynamic first-level frequency and identity. Not a Button 2 trigger proof. No original ROM committed; no MSX2 code, GitHub Actions or merges.
