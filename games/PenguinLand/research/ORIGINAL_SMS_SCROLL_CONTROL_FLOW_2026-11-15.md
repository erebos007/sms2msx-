# Penguin Land SMS — original scroll-control flow analysis

Date: 2026-11-15

## Scope and reproducibility

This pass traces the original Master System ROM's frame loop, input sampling, scroll dispatcher and the two scroll-update paths. It does not infer behavior from the MSX2 benchmark.

Input ROM:
- `Penguin Land (USA, Europe).sms`
- Size: 131,072 bytes (128 KiB)
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`

The byte stream was re-read from the working copy and the SHA-256 independently recomputed. Addresses below are Z80 CPU addresses in the original SMS ROM mapping. Disassembly excerpts were checked against the raw bytes; indexed `FD` instructions are decoded as IY operations.

## 1. Frame-loop ordering

The main loop at `00CFh` implements a frame handshake:

```asm
00CF  LD   A,01h
00D1  LD   (C112h),A
00D4  EI
00D5  LD   A,(C112h)
00D8  OR   A
00D9  JP   NZ,00D4h
00DC  LD   A,(C17Dh)
...
00EA  CALL 0131h
...
00F4  LD   A,(C110h)
00F7  RRCA
00F8  JP   C,026Ah
```

The interrupt-side service at `01EAh` checks `C112h`. When the main loop has set it, the ISR:
1. Reads `C15Bh` and writes it to SMS VDP register 9 through `04F0h`.
2. Calls the frame services at `025Ah`, `05F1h`, `06EFh` and `2B96h`.
3. Executes the remaining conditional services.
4. Clears `C112h` at `022Fh`.

The main loop therefore proceeds once the frame ISR has serviced the handshake, then calls `0131h` and dispatches the active game mode. The scroll update itself is not performed in the ISR: it is reached through `026Ah` after the handshake.

**Consequence:** each invocation of the scroll dispatcher corresponds to one main-loop frame iteration. The software scroll accumulator is advanced after the ISR has written R9; the updated R9 value is consequently written by the next frame ISR. This is a one-frame pipeline offset, not a different scroll cadence.

## 2. Input state: C113h

The input service at `06EFh` (when the relevant `C110h` mode bit does not suppress it) performs the following operations:

- `HL = C113h`; the old input byte is copied to `C115h`.
- Reads I/O port `DCh`.
- Executes `OR C0h` followed by `CPL`, converting the active-low controller inputs in bits 0–5 into active-high state bits.
- Stores the current state through `(HL)`, i.e. `C113h`.
- Computes newly asserted input bits and stores them at `C114h`.

The service later has a separate toggle operation on bits `0Ch`; it does not affect bit 1.

The SMS controller mapping assigns bit 1 of port `DCh` to **Down**. Since the routine inverts the active-low port value, `C113h & 02h` is true while Down is held.

**Finding:** `C113h` is the current controller-state byte, not a generic scroll-mode flag. Confidence: high.

## 3. Scroll dispatcher and state machine

The path is:

```
main loop 00F8h
  -> 026Ah, if C110h bit 0 selects this game mode
       -> 214Fh, only while C15Ah != 0
            -> 215Ch
                 C15Dh == 0  -> 22B9h  (camera-follow scroll, +2)
                 C15Dh == 1  -> 2178h  (initialize/reload scroll window)
                 otherwise   -> 21AAh  (input-driven stream, +1)
```

The relevant dispatcher at `215Ch` is explicit:

```asm
215C  LD   A,(C15Dh)
215F  OR   A
2160  JP   Z,22B9h
2163  DEC  A
2164  JP   Z,2178h
2167  JP   21AAh
```

`C15Ah` is the gate that diverts the ordinary game-mode update into this scroll service. When it is zero, `026Ah` runs the normal gameplay update. It is set by several game routines (including `16ACh` and `1711h`) and by the transition test in `0131h`.

The initialization path at `2178h` configures the SMS VDP, loads the initial 13 map bands, then clears `C15Ah`, `C15Bh` and `C15Dh`. Level initialization at `2017h–2024h` sets `C15Ch=0Ch`, `C15Dh=1`, `C15Ah=1` and `C110h=1`, so the first dispatcher visit takes this initialization path.

## 4. Normal camera-follow path: 2 pixels per frame

When `C15Dh=0`, the dispatcher enters `22B9h`:

```asm
22B9  LD   A,(C446h)
22BC  CP   51h
22BE  JR   C,230Fh
22C0  CALL 2317h
22C3  LD   A,(C15Bh)
22C6  ADD  A,02h
22C8  LD   (C15Bh),A
22CB  CP   E0h
...
22D4  AND  0Fh
22D6  RET  NZ
22D7  CALL 23CFh
...
```

If `C446h < 51h`, the routine falls through to `230Fh`, which clears `C15Ah` and `C15Dh`, stopping this scroll episode. At or above the threshold, it calls `2317h`, advances `C15Bh` by two, wraps at `E0h` (224), and schedules a new 16-pixel map band whenever the low nibble becomes zero.

### What 2317h does

`2317h` initializes `IY=C400h`, `B=13h` and `DE=0040h`, then walks 19 object records at 64-byte intervals. For each record:
- skips it if byte `IY+1` is zero;
- skips it if byte `IY+0` equals 2;
- subtracts 2 from byte `IY+6`;
- if that subtraction borrows, calls `2348h`, which clears the rest of the object record;
- if the resulting `IY+6` is below `C8h`, clears byte `IY+31h`.

The coordinate helpers at `1B00h` and `1B07h` load 16-bit coordinate pairs from offsets `+5/+6` and `+7/+8`; the movement helper adds the velocity pair at `+15/+16` to the latter. Thus `IY+6` is the integer/high byte of the first coordinate pair, and decrementing it by 2 shifts the object's vertical position by two pixels while retaining the fractional byte at `IY+5`.

`C446h` is `C440h+6`: the same coordinate byte in the object record based at `C440h`. That record is initialized with `C441h=11h` at `2037h`. It is a live gameplay actor record: helper `3220h`, called from the game-mode update at `1FB6h`, explicitly loads `IY=C440h`, updates its animation/movement state and reads `C446h`. This makes it a strong player/camera-anchor candidate. The exact actor role remains an inference because the full creation/state dispatch has not yet been reconstructed.

**Finding:** the normal camera-follow path advances the software scroll position by **2 pixels on every main-loop frame** while `C15Ah` is active and the anchor record's Y integer byte is at least `51h`. Confidence: high for the cadence and arithmetic; medium-high for the interpretation of the anchor as the player.

## 5. Alternate input-driven path: 1 pixel per frame

When `C15Dh` is neither 0 nor 1, `21AAh` is selected. On its first entry (`C167h=0`), it:
- returns if `C113h=0`;
- stops if `C15Ch >= 37h` (55 bands);
- initializes the VDP write destination;
- records the current band index in `C168h`;
- preloads 13 compressed bands from `DA00h`;
- sets `C167h=1`.

On subsequent calls, `21AAh` jumps to `2237h`. That routine is gated specifically by Down:

```asm
2237  LD   A,(C113h)
223A  AND  02h
223C  RET  Z
223D  LD   A,(C15Bh)
2240  ADD  A,01h
2242  LD   (C15Bh),A
...
224E  AND  0Fh
2250  RET  NZ
2251  CALL 23CFh
...
```

It advances `C15Bh` by **1 pixel per main-loop frame while Down is held**, wraps at `E0h`, and schedules another 16-pixel band every 16 pixels. At the 55-band terminal condition, `2276h` sets `C15Dh=1`, restores `C15Ch` from `C168h`, and clears `C167h/`C168h; the next dispatch therefore returns to the `2178h` initialization path.

The condition that selects this alternate state is in `0131h`: when `C110h=1`, `C15Ah=0`, `C17Ch=0`, and the first four 4-byte records at `C186h`, `C18Ah`, `C18Eh` and `C192h` are empty, it sets `C15Ah=1` and `C15Dh=2`. The loop uses `B=04h`; it does not inspect a fifth record. Separate routines at `353Bh` and `3581h` traverse five records at a 4-byte stride, establishing a fifth slot at `C196h`.

The five-slot structure is a timed VRAM/tile-animation queue, not a general callback table. `353Bh` inserts an animation tag (`86h` initially), a timer byte and a 16-bit VDP destination address. `3581h` is called from the frame ISR at `0228h`; it services all five records, decrements the timer, advances the animation tag, selects a four-byte pattern row through the lookup table at `0A30h`, and calls `238Dh` to write those bytes to the VDP data port at the recorded destination. The reason `0131h` excludes the fifth, IRQ-serviced slot is unresolved. Consequently, the condition proves only that the first four animation records are empty; it does not prove the entire five-slot queue is empty. A level-completion/transition interpretation remains a hypothesis, not a confirmed semantic label.

**Finding:** the +1 path is a distinct, input-driven transition/scroll mode; it must not be conflated with normal camera-follow scrolling. Confidence: high for the branch and cadence, medium for the inferred transition semantics.

## 6. Implications for the MSX2 port

1. The original gameplay camera-follow cadence is now established as 2 px per frame at the software-state level. This matches the CPU-stream benchmark's 2 px/frame target, but that match is an independent result, not proof of end-to-end fidelity.
2. Preserve the separate +1 px/frame Down-controlled mode if the corresponding end-of-level/transition behavior is part of the port. It is not a fallback or a slower setting of the normal camera path.
3. Model `C15Ah` and `C15Dh` as explicit game-state gates rather than embedding their behavior in the renderer.
4. Keep the original one-frame relationship in mind: the main-loop update changes `C15Bh` after the ISR has written R9, so the displayed scroll register is updated on the following frame.
5. The exact player role and lifecycle of the `C440h` actor record, the semantics of the first four entries in the five-slot `C186h` timed VRAM-animation queue, including why the fifth slot is excluded, and the callers that set `C15Ah` at `16ACh/1711h` remain follow-up work.
6. This is static ROM control-flow evidence. It does not establish the exact visual timing of every transition, nor does it validate physical MSX2/V9938 timing.

## Next trace targets

- Identify the object type/state at `C440h` and trace its creation, movement and controller update.
- Trace the conditions leading to `16ACh` and `1711h` to determine exactly when normal camera-follow begins.
- Decode the five-slot IRQ-serviced VRAM-animation queue at `C186h`, its `0A30h` animation-pattern lookup table and pointer targets; explain why `0131h` tests only the first four entries while `353Bh/3581h` traverse five, then establish the semantic meaning of the `C15Dh=2` transition.
- Build a frame-level state trace in an SMS emulator if possible, to correlate the static control flow with actual gameplay and input.
