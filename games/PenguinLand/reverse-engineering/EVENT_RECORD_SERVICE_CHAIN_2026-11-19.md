# Penguin Land — event-record service chain and VDP address evolution (2026-11-19)

## Provenance

- ROM: Penguin Land (USA/Europe), 131,072 bytes.
- SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Method: local byte-level inspection of the ROM around the event dispatcher, event-record loops and service routines.
- No emulator, hardware or GitHub Actions run was performed.

## 1. Event-record service loop

The loop at `5104h` initializes IX to `DD4Dh`, sets B=6, and advances IX by `20h` per iteration. For each record with bit 7 set in field +00h it calls `5946h`. The second pass at `5120h` tests the same six records and calls `58A4h` for active entries.

Thus the relevant records are based at `DD4Dh`, `DD6Dh`, `DD8Dh`, `DDADh`, `DDCDh`, and `DDEDh`. In particular, the previously identified fields DD6E/DD8E are +01h and DD7B/DD9B are +0Eh in the second and third records.

The separate loop at `50E0h` starts at `DD0Dh`, processes nine records at the same stride, and calls `53ECh` for active records. This is a distinct event-record pool; do not merge its state with the six-record DD4D pool.

## 2. 5946h: per-frame counter and address evolution

The routine at `5946h` is a per-frame service, not an initializer:

- Increments record field +0Bh.
- Compares +0Ah against +0Bh and conditionally calls the shared transition routine at `5559h`; the returned A is saved in scratch byte `DD0Ch`.
- Uses +12h as a direction/sign input while updating +0Eh. Overflow/underflow is compensated through +0Fh, which is adjusted by two counts on a carry/borrow path.
- Stores the updated value back to +0Eh. For records based at DD6D/DD8D this is exactly DD7B/DD9B, the high-byte component consumed by the F2 VDP response handler.
- Tests other record flags/fields (+00h, +13h and +01h) and may update the VDP-side state through the common helpers around `550Bh` and `5A14h`.

This establishes that DD7B/DD9B are dynamic RAM address fields advanced by the event service. It does not yet establish the initial values, exact unit/step represented by +0Eh/+0Fh, or final VDP destination sequence.

## 3. 58A4h and 58CDh: second pass and event stream

The second-pass routine `58A4h` also increments +0Bh and compares the elapsed field +0Bh with the limit +0Ah. It checks record flags at +00h and +13h, then calls `550Bh` and `5A14h` for the VDP-side update. Its timer/transition path can enter `58CDh`.

At `58CDh`, DE is loaded from record fields +03h/+04h and used as a byte-stream pointer. The parser advances through the stream and distinguishes at least the marker values `E0h` and `80h`. It can call `5901h` for marker handling, then obtains a duration/value from +15h into +0Ah and transfers control to the common record-transition code at `55CFh`. A non-`E0h` byte follows a separate path back through `55CFh`.

The common transition path at `55CFh` resets or updates several record fields (+0Ah, +15h, +0Ch, +0Dh, +0Bh, +13h, +14h) and writes the stream pointer back to +03h/+04h. This confirms that the +03h/+04h pair is a mutable event-script cursor, rather than a static VDP address.

## 4. What is established and what remains open

**High confidence**
- Six DD4D-based records are serviced at 0x20-byte stride by 5946h and 58A4h.
- DD7B/DD9B are each record's +0Eh field and are modified during the 5946h per-frame service.
- +03h/+04h is consumed and advanced as a byte-stream pointer by 58CDh; +15h supplies a value reloaded into +0Ah during a transition.
- 5946h and 58A4h are frame/update services, not initialization routines.

**Not yet established**
- Initial templates and exact initial values of +01h/+0Eh for the DD4D-based records.
- Full semantics of +0Ah/+0Bh/+0Fh/+12h/+13h/+15h (only their data-flow roles are stated above).
- The complete bytecode grammar and all stream targets.
- The exact VRAM address sequence and pattern/tile bytes written for F2 events.

## 5. Next static-analysis target

Trace the event-pool setup path around `51A0h–5390h`, including its pointer tables and initialization loops; recover the six DD4D record templates and their initial +01h/+03h/+04h/+0Eh values. Then follow the event stream data and the VDP helpers at `550Bh`, `5A14h`, `59FFh`. Do not run an emulator until the static templates and stream grammar have been exhausted.

## Reproduction signatures

```python
assert rom[0x5104:0x5128] == bytes.fromhex(
    "DD 21 4D DD 06 06 C5 3E 03 B8 28 10 DD CB 00 7E C4 "
    "46 59 11 20 00 DD 19 C1 10 EB C9 DD CB 00 7E C4 A4 58 18 EE"
)
assert rom[0x5946:0x5984] == bytes.fromhex(
    "DD 34 0B DD 7E 0A DD 96 0B CC 59 55 32 0C DD FE 80 "
    "CA 81 59 DD CB 00 6E CA 81 59 D9 36 80 D9 DD 7E 12 "
    "CB 7F 28 0A DD 86 0E 38 0D DD 35 0F 18 08 DD 86 0E "
    "30 03 DD 34 0F DD 77 0E DD CB 00 56 C0"
)
assert rom[0x58A4:0x58F4] == bytes.fromhex(
    "DD 34 0B DD 7E 0A DD 96 0B CC CD 58 DD CB 00 56 C0 "
    "DD CB 13 66 C0 DD 7E 07 3D F8 21 22 62 CD 0B 55 "
    "CD 14 5A F6 F0 D3 7F C9 DD 5E 03 DD 56 04 1A 13 "
    "FE E0 D2 F7 58 FE 80 DA BF 55 CD 01 59 1A 13 FE "
    "80 DA BF 55 1B DD 7E 15 DD 77 0A C3 CF 55"
)
```
