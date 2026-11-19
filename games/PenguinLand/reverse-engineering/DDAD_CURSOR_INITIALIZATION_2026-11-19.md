# Penguin Land — DDAD runtime initialization and cursor provenance

Date: 2026-11-19
Repository: `erebos007/sms2msx-`, branch `main`
ROM: `Penguin Land (USA, Europe).sms`, 131072 bytes
ROM SHA-256: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`

## Executive result

The DDAD record is active in the real startup path. Its active bit and stream cursor are copied directly from the final record of the selected template. The earlier static simulation incorrectly modeled the copy stride as `0x21`; the actual stride is `0x20`, matching the service loop.

For the observed startup:

- `DD00=01`, `DD02=81`: family B, selector 81h.
- The selected template is `5CCDh`, count 6, copied to the service pool beginning at `DD0Dh`.
- Its sixth entry at ROM `5CFBh` is copied to RAM `DDADh`.
- `DDAD=80h`: bit 7 is set, so the service loop treats this record as active.
- `DDAD+03/+04 = 7F 5B`, hence the little-endian cursor is `5B7Fh`.
- The service loop reaches `IX=DDADh`, tests bit 7, calls `5396h), and the parser at `53BEh) loads `DE=5B7Fh`.
- The first byte read from that stream is `F3h). This proves the cursor is consumed at runtime; it does not yet prove that an FEh event is reached.

## 1. Runtime environment and protocol

The Gearsystem 3.9.25 Ubuntu 24.04 x86-64 binary was extracted from the supplied release archive. SDL3 runtime packages supplied by the user were extracted to a temporary library prefix and resolved through `LD_LIBRARY_PATH`; they were **not** installed system-wide with dpkg because this execution environment has no root privileges and APT repository access is unavailable.

Package versions and SHA-256:

| Package | Version | SHA-256 |
|---|---|---|
| `libsndio7.0` | 1.10.0-0.1 | `4ddb8b7c9cafbea65b65727dbba207e3a33c08457ef6c179b23296cb9d5b52dc` |
| `libsdl3-0` | 3.2.10+ds-1 | `61a129998d64240b912b1cf0339e7033af1aa9fd4095a2430f2f7ce2fd3ab3e4` |
| `libsdl3-image0` | 3.2.4+ds-1+deb13u1 | `4666f697d0ef681e43d98a0b7198b1eb24d1b11df5fdc086f1aba1f0aa1689c6` |

Validation:
- `ldd` resolves all Gearsystem shared-library dependencies with the temporary library prefix.
- `gearsystem --version` and `--help` both exit 0; version reports 3.9.25.
- Headless MCP stdio `initialize` succeeds (server protocol 2025-11-25); `tools/list` exposes debugger, memory, breakpoint, input and screenshot tools.
- ROM load succeeds: 128 KiB Sega Master System ROM, CRC `F97E9875`.
- The emulator renders the Penguin Land title screen.

Gearsystem executable SHA-256: `f68cfbcf75d34be8ec7b4cdedbb91e510ba7666be8b82aa5aff5cd53a9b9f1b3`.

## 2. Runtime protocol and observations

The trace used Gearsystem 3.9.25 headless MCP, with the original ROM loaded and the machine reset between targeted probes. No ROM bytes were patched.

### 2.1 Selected family and template

At execution breakpoint `535Fh), after the initial RAM clear:

- CPU PC = `535Fh`
- `DE=DD0Dh`
- `BC=5CCDh` (selected template pointer)
- `DD00=01h`
- `DD02=81h`
- `DDAD..DDB4` was still zero before the copy.

The template count byte at `5CCDh` is `06h`. Its sixth nine-byte record starts at `5CFBh`:

```text
ROM 5CFB: 80 00 02 7F 5B 00 00 00 0F
```

### 2.2 DDAD activation and cursor copy

A write breakpoint was placed on `DDADh` after the initial RAM clear. During the sixth template copy, Gearsystem stopped inside the repeated `LDIR` at `536Bh) immediately after the first byte transfer:

- `IX=5CFBh` (source record base)
- `HL=5CFCh` (source advanced by one byte)
- `DE=DDAEh` (destination advanced by one byte)
- `BC=0008h` (eight bytes remain)
- `DDAD=80h`

This is the expected post-transfer state for the first `LDIR` byte: ROM `5CFBh=80h` has been copied to RAM `DDADh). It directly identifies the writer and source of the active bit.

After stepping the remaining eight transfers, `BC=0000h`, `DE=DDB6h), and RAM `DDAD..DDB5` is:

```text
80 00 02 7F 5B 00 00 00 0F
```

The copied record bytes match ROM `5CFBh..5D03h` exactly. In particular, offsets +03/+04 are `7F 5B`, so the cursor is `5B7Fh`.

### 2.3 Trailer and actual destination stride

The copier writes five trailer bytes at `DDB6h..DDBAh`:

```text
20 01 00 00 00
```

The pointer arithmetic then executes:

```z80
537B  PUSH HL
537C  LD HL,$0012
537F  ADD HL,DE
5380  EX DE,HL
5381  POP HL
5382  INC DE
```

At this point DE is `DDCDh`, exactly `20h` bytes after the current record base `DDADh`. The service-record stride is therefore `0x20`, not `0x21`.

The source of the earlier arithmetic error was treating DE as one-past the final trailer byte. It is still pointing at offset +13 when `ADD HL,0012h` executes; the final `INC DE` produces a net advance of `0x20`.

### 2.4 The service loop consumes DDAD

A separate trace reached the service loop with `IX=DDADh`. The executed sequence is:

```z80
50FB  BIT 7,(IX+0)
50FF  CALL NZ,$5396
...
53BE  LD E,(IX+3)
53C1  LD D,(IX+4)
```

The nonzero result of `BIT 7,(IX+0)` takes the call at `50FFh). At `53BEh/53C1h`, the CPU loads `DE=5B7Fh` from the live record.

The ROM bytes at `5B7Fh` begin:

```text
F3 04 85 0C 85 85 85 12 81 06 ...
```

The parser reads `F3h` at `53C4h`, increments DE, compares it with `E0h`, and branches to `53E2h`. The cursor is therefore not merely initialized: the active service path actually dereferences it.

**Not yet established:** whether the subsequent stream eventually emits `FEh`, what selector follows such an FEh, or whether the DD01h gate is enabled at that later point.

### 2.5 First live stream commands: F3 and F7

The parser then processed the stream beyond its first byte:

- At `5B7Fh), event `F3h` is followed by parameter `04h` at `5B80h`. Dispatcher slot 3 (`5669h`) targets `56E3h`.
- The `56E3h` handler reads the parameter, forms `E4h` (`04h OR E0h`) and outputs it to port `7Fh`. It then executes `SET 6,(IX+0)`. Runtime RAM confirms `DDAD` changes from `80h` to `C0h`: bit 7 remains active and bit 6 is set by the F3 handler.
- The parser subsequently consumes `85h` at `5B81h` with following data `0Ch` at `5B82h`, then continues through the stream.
- A live `F7h` marker is reached at `5B92h`. Dispatcher slot 7 (`5671h`) targets `5846h`. That handler reads a parameter, uses it as an IX-relative field selector (base offset `+16`), and enters a loop through `5733h`. Further F7 markers are observed at `5BA1h` and `5BABh`; the handler's full timing/data semantics are not yet resolved.
- At the latest captured stop, PC=`53E2h`, A=`F7h`, DE=`5BACh`, and the record cursor is `5BABh`. The stream bytes from `5BABh` begin `F7 00 02 A6 5B...`.

No `FEh` event has been observed in this live DDAD stream so far. The F7 handler must be understood before interpreting later cursor progression; repeated F7 dispatches are part of the observed behavior, not evidence of a parser loop malfunction.

## 3. Corrected static simulation

The portable simulator `tools/analyze_ddad_cursor_layout.py` previously used `de += 0x21`. It is corrected to `de += 0x20` and now models the actual `536Bh..5382h` sequence.

Corrected selector-81 destinations:

| Family | Template | Count | Destination entries |
|---|---:|---:|---|
| A (`DD00=0`) | `5D04h` | 4 | `DD4D, DD6D, DD8D, DDAD` |
| B (`DD00!=0`) | `5CCDh` | 6 | `DD0D, DD2D, DD4D, DD6D, DD8D, DDAD` |

Both final entries now land on the special service record `DDADh`:

- Family A: `80 E0 02 7F 5B 00 00 00 00`
- Family B: `80 00 02 7F 5B 00 00 00 0F`

In both families:
- DDAD bit 7 is set by the copied template byte.
- DDAD+03/+04 is `7F 5B`, cursor `5B7Fh`.
- The copied entries align with the 20h-stride service records; there is no 21h/20h overlay discrepancy.

The corrected simulation was run against the pinned ROM and agrees with the observed family-B runtime record.

## 4. Conclusions and confidence

**High confidence — directly observed in Gearsystem and cross-checked against ROM bytes**
- The real startup selects family B and selector 81h.
- The final template record at ROM `5CFBh` is copied to RAM `DDADh`.
- That copy sets DDAD bit 7 and initializes the cursor to `5B7Fh`.
- The copy stride is `20h`, matching the service-loop stride.
- The special service loop calls `5396h` for DDAD and the parser loads the live cursor from IX+03/+04.
- The parser reads the first stream byte `F3h` from ROM address `5B7Fh`.

**Open**
- Decode the stream from `5B7Fh` through the next control markers and determine whether/when `FEh` is encountered.
- Follow the `F3h` branch at `53E2h` and establish how DE advances across normal and control records.
- Observe whether `DD01h` is nonzero when an FEh marker is processed and which selector is then stored in `DD02h`.
- Exercise the title-menu Game Start path only if needed to distinguish title initialization from an active round; do not repeat the initialization trace.

## 5. DevLab status

- z88dk 2.5 smoke compile: PASS (output SHA-256 `3f7655ace225a6940bdcfc4a5eb0ad916229c24f691250b658e66d2e3f1e486e`).
- openMSX 22.0 C-BIOS_MSX2 headless startup under Xvfb: PASS.
- Gearsystem 3.9.25: PASS in this sandbox using the user-supplied SDL3 packages extracted to a temporary library prefix. This is not a system-wide dpkg installation and is not yet encoded as a persistent DevLab dependency bootstrap.
- The local workspace still has no Git checkout; `devlab/validate-local.sh` was not run. Do not claim full DevLab validation.
- No GitHub Actions run was launched.

## Reproduction hashes

- Original ROM: `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`.
- Gearsystem executable: `f68cfbcf75d34be8ec7b4cdedbb91e510ba7666be8b82aa5aff5cd53a9b9f1b3`.
- SDL3 packages: hashes listed in §1.
- Corrected static-layout JSON: `dd1654b2618364aff4be41c50e1b0926a61d7d3f3a1ecdc0fe49038f1406b3e5`.
