# Penguin Land — FE event dispatch caller and stream-cursor provenance

Date: 2026-11-19  
Repository: `erebos007/sms2msx-`, branch `main`  
ROM: `Penguin Land (USA, Europe).sms`, 131,072 bytes  
ROM SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`

## Scope and method

This is a bounded static analysis of the FE event path. The original ROM was materialized from the project Library, its SHA-256 was checked, and the byte signatures below were independently verified locally. No emulator, physical hardware or GitHub Actions run was performed.

## 1. DD00 selects one of two service-pool paths

The main service routine reads `DD00h` at `50D8h`. If zero, it branches to the six-record pool beginning at `DD4Dh`; otherwise it uses the nine-record pool beginning at `DD0Dh`.

- DD00=0: `IX=DD4Dh`, `B=6`. The loop compares B with 3. At B=3 it branches to `5120h` and calls `58A4h`; other active records call `5946h`.
- DD00!=0: `IX=DD0Dh`, `B=9`. The loop compares B with 4. At B=4 it branches to `50FBh` and calls `5396h`; other active records call `53ECh`.

These are special-case branches inside each pool's ordinary loop, not separate full passes. In both configurations the special record is the same absolute RAM address:

```
DD4D + (6 - 3) * 20h = DDAD
DD0D + (9 - 4) * 20h = DDAD
```

This corrects the earlier description of the `58A4h` call as a second pass. It is called for the special `DDADh` record only in the DD00=0 path.

## 2. Both special handlers obtain DE from the record's stream cursor

### DD00=0 path

`58A4h` increments record timer `IX+0Bh`, compares it with `IX+0Ah`, and conditionally calls `58CDh`. At `58CDh`:

```z80
58CD  DD 5E 03    LD E,(IX+03h)
58D0  DD 56 04    LD D,(IX+04h)
58D3  1A          LD A,(DE)
58D4  13          INC DE
58D5  FE E0       CP E0h
58D7  D2 F7 58    JP NC,58F7h
```

### DD00!=0 path

`5396h` conditionally calls `53BEh`. That parser uses the same cursor layout:

```z80
53BE  DD 5E 03    LD E,(IX+03h)
53C1  DD 56 04    LD D,(IX+04h)
53C4  1A          LD A,(DE)
53C5  13          INC DE
53C6  FE E0       CP E0h
53C8  D2 E2 53    JP NC,53E2h
```

Therefore, in both DD00 configurations, DE is the event-stream cursor held in the special `DDADh` record's `+03h/+04h` fields. The parser reads the event byte and increments DE before dispatch.

## 3. FE dispatch and the byte consumed by the selector

The two parser branches enter the shared dispatcher at `564Ch`, supplying a return address in HL. The dispatcher subtracts `F0h`, doubles the result and indexes the handler table at `5663h`.

For event `FEh`:

- `FEh - F0h = 0Eh`; doubled table offset = `1Ch`.
- `5663h + 1Ch = 567Fh`.
- The word at `567Fh` is `569Ah`.

The handler at `569Ah` is:

```z80
569A  3A 01 DD    LD A,(DD01h)
569D  B7          OR A
569E  C8          RET Z
569F  1A          LD A,(DE)
56A0  32 02 DD    LD (DD02h),A
56A3  C3 D2 51    JP 51D2h
```

Consequences:

1. `DD01h` is functionally an enable gate for this runtime selector path: zero returns without selecting; nonzero enables the operation.
2. Because the parser has already incremented DE after reading `FEh`, `(DE)` is the byte immediately following the FE event code.
3. That following byte is copied to `DD02h`, then the paired template/setup selector at `51D2h` is entered.
4. The actual selector byte used by a live FE event has not yet been observed. Do not assume its value.

A bounded raw-ROM scan found no direct absolute store instruction targeting `DD01h` (the `LD (nn),A`, `LD (nn),rr` forms checked). This does not rule out indexed writes, block copies, stack writes or computed pointers. The semantic owner of DD01 remains unresolved; calling it a “mode” flag would be premature. “FE-selector enable gate” is the supported description.

## 4. Selector 96 has a distinct special handler

If the byte following FE is `96h`, the selector arithmetic maps to routine `51FFh` in either DD00 table family. That routine:

- writes `05h` to `DD0Ah`;
- writes `1Eh` to `DD0Bh`;
- clears `DDADh`;
- outputs `FFh` to port `7Fh`;
- jumps to `5390h`, which sets `DD02h=80h` and returns.

This is a distinct special action rather than an ordinary template-copy setup. It is a plausible FE-event use, but the actual post-FE selector value remains unverified.

## 5. Correction to template 5D04h record data

A direct byte read of the hash-verified ROM at `5D04h` corrects the previous report's fourth stream cursor and some record fields. The four nine-byte records are:

| Record | Bytes | Stream cursor (+03/+04) |
|---:|---|---:|
| 0 | `80 80 02 B3 4B F0 01 05 02` | `4BB3h` |
| 1 | `80 A0 02 49 4C F0 00 02 03` | `4C49h` |
| 2 | `80 C0 02 E5 4C F0 00 05 04` | `4CE5h` |
| 3 | `80 E0 02 7F 5B 00 00 00 00` | `5B7Fh` |

Thus the fourth cursor is `5B7Fh`, not `4D81h`. Record 2 fields +07/+08 are `05h/04h`; record 3 fields +05..+08 are all zero. The previous values in the template-selection report are superseded by this table.

## 6. Validation

The local verifier `tools/verify_fe_dispatch_chain.py` checks:

- ROM SHA-256;
- both DD00 pool branches and their special-handler calls;
- both IX+03/+04 cursor loaders;
- both event-dispatch bridges;
- dispatcher/table mapping FE -> 569Ah;
- DD01 gate bytes;
- the corrected 5D04h fourth record;
- convergence of both special-pool calculations on DDADh;
- bounded absence of direct absolute DD01h store forms.

Result: **18/18 checks pass** against the original ROM hash above.

## 7. Conclusions and next bounded step

**High confidence:** both DD00 service paths converge on the special record at DDADh; the parsers load DE from that record's +03/+04 stream cursor; FE dispatches to 569Ah; when DD01 is nonzero, the byte after FE becomes DD02 and selects the setup/template path.

**Unresolved:** the writer and higher-level meaning of DD01; the actual selector byte following a live FE event; whether/how the stream cursor is persisted after the selected routine; and the exact gameplay semantics of selector 96.

Next: identify one concrete FE occurrence in the active DDAD stream and its following selector byte. Keep the search bounded to the active stream path. If static stream-pointer analysis cannot identify it without a broad grammar hunt, stop and design one targeted emulator trace after the DevLab runtime is available. No Actions run is justified yet.
