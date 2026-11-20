# SMS2MSX — MSX MegaROM mapper engineering reference

**Date:** 2026-11-20  
**Status:** Research/reference, **not** a tested mapper implementation.  
**Target:** MSX2 Z80, generic cartridges and openMSX 22.0.  
**Scope:** A mapper-neutral cartridge packaging contract for multiple SMS game ports. Sound is explicitly deferred.

## 1. Why this matters

The current Penguin Land level01 SCREEN4/G3 + real 32×110 world + PNT frame scheduler and overflow recovery is validated on openMSX as a **16 KiB ROM2 diagnostic**, with only **309 bytes reported free in that bank**. This is *not* a 128 KiB MegaROM build. The SMS original ROM is reportedly 128 KiB, but original SMS file size cannot establish the MSX port's eventual size: Z80 code, bank organization, converted graphical data, game logic and possible additional audio data change occupancy.

**Key finding:** ASCII8, ASCII16, Konami4 and Konami5 can all address **128 KiB**. ASCII16 is not inherently “more capacity” than ASCII8. Its difference is **16 KiB switching granularity** instead of 8 KiB. MSXgl documentation lists ASCII8/Konami/KonamiSCC up to 2 MiB and ASCII16 up to 4 MiB; supported size depends on actual cartridge hardware and toolchain. Do not generalize advertised library limits into guarantees for arbitrary mapper chips.

MegaROM maps ROM into CPU address space **4000h–BFFFh** (MSX pages 1 and 2; 32 KiB visible at a time). The mapper is **cartridge hardware intercepting writes** at specified CPU addresses, not a BIOS service, MSX RAM mapper, VDP VRAM mapper or SMS mapper. Games choose a segment by writing its index to a switching register. Mapper register values are not to be treated as reliably readable memory.

## 2. Standard mapper register map (CPU-visible)

The switching **address** is where the Z80 writes the **segment index**. A change alters which physical ROM block is seen in the corresponding CPU window. Listed address is the usual canonical write address; hardware generally decodes a wider range, and mirrors vary by design.

| Mapper | CPU window | Segment size | Register write address | 128 KiB index |
|---|---|---:|---:|---|
| **ASCII8** | 4000–5FFF | 8 KiB | 6000h | 0–15 |
| | 6000–7FFF | 8 KiB | 6800h | 0–15 |
| | 8000–9FFF | 8 KiB | 7000h | 0–15 |
| | A000–BFFF | 8 KiB | 7800h | 0–15 |
| **ASCII16** | 4000–7FFF | 16 KiB | 6000h | 0–7 |
| | 8000–BFFF | 16 KiB | 7000h | 0–7 |
| **Konami4 (no SCC)** | 4000–5FFF | 8 KiB | **fixed segment 0** | fixed |
| | 6000–7FFF | 8 KiB | 6000h | 0–15 |
| | 8000–9FFF | 8 KiB | 8000h | 0–15 |
| | A000–BFFF | 8 KiB | A000h | 0–15 |
| **Konami5 (SCC)** | 4000–5FFF | 8 KiB | 5000h | 0–15 |
| | 6000–7FFF | 8 KiB | 7000h | 0–15 |
| | 8000–9FFF | 8 KiB | 9000h | 0–15 / SCC select |
| | A000–BFFF | 8 KiB | B000h | 0–15 |

**Special cases:**
- Konami4 has a fixed 8 KiB first window in the conventional mapper, whereas Konami5 has four selectable windows. Do not conflate them.
- The **Konami5 SCC** becomes accessible at **9800h–9FFFh** when the segment register written at 9000h has its **low six bits equal to 3Fh**. The documented SCC register group starts at 9800h (waveforms), 9880h (frequencies) and 988Ah (volumes). This is not ordinary ROM while SCC is enabled. The physical cartridge must contain (or emulate) an SCC. SCC and SCC+ are distinct hardware modes; this table describes the classic SCC.
- A 128 KiB Konami5 ROM has only 16 actual 8 KiB ROM segments; selecting **3Fh** for SCC should be tested independently of ROM segment-size wrapping in every chosen cartridge/loader. Never assume that simply using a Konami5 ROM filename supplies SCC hardware.
- Cartridge variants with SRAM, bank-number extensions or custom mirrors have *different* semantics; do not assume all “ASCII8” and “ASCII16” compatible devices implement identical extended ranges. For 128 KiB, standard canonical register writes avoid most extensions.
- Segment power-on values are **not a portable initialization contract**. The first fixed code and bootstrap should initialize every mutable bank explicitly. Emulator defaults, MSXgl's own startup map and real cartridge reset state must be distinguished.

## 3. Tradeoffs and choice criteria

| Criterion | ASCII8 | ASCII16 | Konami4 | Konami5 |
|---|---|---|---|---|
| 128 KiB ROM: segment count | 16 × 8 KiB | 8 × 16 KiB | 16 × 8 KiB | 16 × 8 KiB |
| Maximum independently switchable upper ROM slots | 2 × 8 KiB if 4000–7FFF pinned | 1 × 16 KiB if 4000–7FFF pinned | 2 × 8 KiB if 4000–7FFF pinned | 2 × 8 KiB if 4000–7FFF pinned |
| Large contiguous asset accesses | may cross 8 KiB boundary | simpler for up to 16 KiB chunks | may cross 8 KiB boundary | may cross 8 KiB boundary |
| Fine-grained graphics/level data streaming | **strong** | workable but coarse | strong | strong |
| Independent SCC as part of cartridge | no | no | no | **yes, with SCC hardware** |
| Fixed first 8 KiB hardware window | no; software may pin bank | no; software may pin bank | **yes** | no; software may pin bank |
| Recommendation | **default** | alternative | compatibility profile | future audio-oriented profile |

A 16 KiB segment does **not** mean that an ASCII16 mapper can store more than an ASCII8 mapper at 128 KiB, nor does it give more simultaneously visible bytes. It primarily reduces the number of bank selections when consuming *contiguous 8–16 KiB resources*. Conversely ASCII8 can change a single 8 KiB asset window without replacing its neighboring 8 KiB window. This is particularly relevant to our tile/level streaming and to future games with heterogeneous resources.

**Runtime cost** is not inherently lower for ASCII16: one bank-register write for a 16 KiB window, versus one write per changed 8 KiB window for ASCII8. A fair comparison must count actual switches, copies, trampolines and waiting/interrupt restrictions for a representative workload; no cycle benchmark has been run yet.

**Memory pressure** in our diagnostic is in the **ROM bank**, not evidence that MSX2 RAM is exhausted. Enlarging the cartridge increases total ROM capacity but *does not enlarge the fixed CPU execution window*. The hot ISR/VDP scheduler/dispatcher must fit permanently in visible code (or RAM). Banked renderer helpers, game-specific logic, level assets and animation may be in switchable banks, provided their lifetime is managed.

## 4. Current framework/toolchain support — source checked, NOT built

### z88dk

The public z88dk MSX documentation describes `-subtype=rom` MegaROM support and three defines:

```sh
zcc +msx -subtype=rom -pragma-define:MAPPER_ASCII8  ...
zcc +msx -subtype=rom -pragma-define:MAPPER_ASCII16 ...
zcc +msx -subtype=rom -pragma-define:MAPPER_KONAMI  ...
```

The **public classic ROM startup source** includes register definitions for ASCII8, ASCII16 and Konami without SCC. Its banked-call model keeps **4000h–7FFFh fixed** and exposes a **16 KiB banked page at 8000h–BFFFh**; for ASCII8 it internally pairs two 8 KiB segments (see source). This is a z88dk *toolchain abstraction*, **not** a hardware limitation of ASCII8. **Konami5/SCC is not listed among these three built-in mapper defines**; do not claim that a `MAPPER_KONAMI_SCC` switch is implemented in pinned z88dk 2.5 without testing. A custom driver, linker support or MSXgl could supply it.

**Important command warning:** Our present 16 KiB tests use `-subtype=rom2`. Do not assume that merely adding `MAPPER_ASCII8` to the same `rom2` command will produce a valid 128 KiB mapped ROM; z88dk docs specifically use `-subtype=rom` for MegaROM. A minimal 128 KiB compile/link/boot test is the required next proof.

The public classic source has reset/slot configuration and banked-call assembly. Its exact behavior **at pinned release 2.5** remains to be tested against the local source tree when the DevLab is available; the webpage/source viewed here may be newer.

### MSXgl

MSXgl documents all four profiles as explicit build targets:

```js
// Per game/project, not one global framework decision:
target = "ROM_ASCII8";        // or ROM_ASCII16, ROM_KONAMI, ROM_KONAMI_SCC
ROMSize = 128;                // KB
```

- A 128 KiB ASCII8 project has 16 physical segments; `SET_BANK_SEGMENT(bank,seg)` controls mapping; the build tool can link segmented C/ASM and raw binary data.
- MSXgl exposes `__banked` functions but explicitly warns that invisible bank switching is error-prone. For real-time VDP code prefer explicit, controlled bank transitions.
- It advertises SCC audio facilities separately from the memory map. Linker/build-tool integration with our current z88dk pipeline must be evaluated in a separate minimal test, not assumed compatible.

### openMSX

openMSX contains concrete implementations of ASCII8, ASCII16, Konami and Konami SCC mapper types. **Force the ROM type** in mapper tests: do not rely on file-content heuristic detection, especially for small repetitive test ROMs. Example command spelling in the openMSX user manual:

```sh
openmsx -machine C-BIOS_MSX2_64K -cart test.rom -romtype ASCII8
# for other builds: -romtype ASCII16 / Konami / KonamiSCC
```

Check the precise CLI argument order and supported identifiers against the **installed openMSX 22.0** before running. Read back unique per-bank signatures (not merely report that the ROM booted).

## 5. Proposed SMS2MSX mapper-neutral architecture (design, not implemented)

### Per-game build profile

An independent per-port manifest should choose:
- `mapper`: `ascii8`, `ascii16`, `konami4`, `konami5_scc`.
- `rom_kib`: 128 initially, or 256/512 when measured code/assets exceed capacity.
- `fixed_code_segments`: explicit list of segments always mapped at boot.
- `streaming_bank_window`: slot(s) reserved for level data/pattern/color assets.
- `banked_code` and `raw_asset_packing`: linker/packer policy.
- `audio_backend`: independently `psg`, `scc` etc. SCC requires declared hardware capability.
- `mapper_reset_vector` and `slot_requirements`: startup/slot invariants.

Runtime API to design after a validated 128 KiB smoke:

```c
/* Conceptual ABI only, not committed header */
mapper_select(slot, segment);
mapper_push(slot, segment);
mapper_pop(slot);
mapper_copy_to_ram(slot, segment, offset, dest, length);
mapper_get_capabilities();
```

`mapper_select` should have mapper-specific implementations **under one API**. However hardware CPU bank windows differ (especially Konami4's fixed bank), so the profile must expose legal slots and fixed slots rather than pretend all four mappers are identical. `mapper_copy_to_ram` must handle segment boundaries, and caller must not expect ROM pointers to persist after switching. Store bank state in RAM; never infer it by reading mapper registers.

### Real-time constraints

1. Keep the **VBlank-critical render loop, ISR hooks, mapper operations and their call path** in always-visible ROM or RAM. Do not switch away the bank containing current PC, return address target, ISR code or VDP data source while that code is executing.
2. Schedule bank-switching and resource selection outside the VBlank budget already established by the SCREEN4/G3 tests. The prepared 32-byte PNT row and SAT updates remain in RAM until VDP upload.
3. Coordinate with the MSX slot mechanism: page 0 BIOS, pages 1–2 cartridge, page 3 RAM on the targeted layout; BIOS calls, hooks and interrupt handlers must remain valid after any mapping.
4. SCC-selected `9800h–9FFFh` collides with normal ROM data on Konami5. Do not place an essential hot code/data stream in this subrange while SCC is enabled; create explicit SCC access ownership. Deferred until audio implementation.
5. Do not confuse cartridge ROM mapper with RAM mapper (`FC`–`FF` I/O ports) or V9938 VRAM bank/register mapping.

## 6. Decision tree and acceptance protocol

**A. 128 KiB ASCII8 default**:
- Build 128 KiB ROM (16 × 8 KiB), with unique byte signatures and fixed bootstrap; choose banks via 7000h and 7800h, verify addresses 8000h and A000h via direct CPU read.
- Confirm BIOS startup, slot selection, branch calls across banks, and no corruption after repeated switching. Replay a representative Level01 asset stream and check hashes.
- If bank-switch overhead or packing proves costly, compare against **B**.

**B. ASCII16 alternative**:
- Build 128 KiB ROM (8 × 16 KiB) with unique signatures; bank via 7000h, verify 8000h–BFFFh. Compare number of switches and hot-path storage in same workload. Prefer if the actual data are mostly large contiguous code/resource blocks.
- If both pass, retain both profiles in framework and choose per game.

**C. Konami4 / Konami5**:
- Konami4 smoke must verify its fixed 4000h–5FFFh segment and three mutable 8 KiB windows.
- Konami5 smoke must verify 5000h/7000h/9000h/B000h control registers and independently validate SCC access by selecting low six bits 3Fh at 9000h on an **SCC-equipped** cartridge/emulator. SCC tests cannot be inferred from valid ROM-bank readback alone.
- For sound later: compare PSG translation quality versus SCC synthesis and availability on real hardware. A PSG baseline avoids forcing SCC into every port.

**D. Capacity escalation**:
- If ROM content exceeds 128 KiB, **increase the selected profile's ROM size** to 256 KiB (or more if measured), provided mapper hardware/loader supports it. No change from ASCII8 to ASCII16 is intrinsically required for 256 KiB.
- If a *fixed page* exceeds its 8/16 KiB budget, adding total ROM capacity alone does **not** fix the problem; move functions/data into switchable banks or RAM, and validate ISR/VDP hot path again.

### Pass criteria

A mapper profile becomes `validated` only after:
- Produced ROM size and segment count match configuration, cartridge header/entry point valid.
- Every selected segment returns its unique signature under **forced** openMSX mapper type.
- Cross-bank function/data access and a return path work; repeated switching/restoration does not corrupt program state.
- The original VBlank-critical SCREEN4/G3 renderer still passes its existing VR/VRAM checks with data sourced from mapped banks.
- Final ROM SHA-256, openMSX test output, source revision and logs are recorded.
- One targeted Panasonic A1-WSX physical acceptance when an integrated game POC is ready, not an all-machine certification campaign.

### Stopping rule

Do **not** adopt a 128 KiB production layout on paper without a real banked ROM compiling and running. Do not implement SCC before the base PSG/audio requirements are known; don't add speculative SCC-specific code to the renderer.

## 7. Source references and provenance

**Primary implementation/build sources**
1. MSXgl maintained development documentation — [Create a mapped ROM](https://aoineko.org/msxgl/index.php?title=Create_a_mapped_ROM), [Target](https://aoineko.org/msxgl/index.php?title=Target): exposed banked targets, segment layout, build settings, warnings for automatic banked calls.
2. z88dk public [Platform MSX documentation](https://github-wiki-see.page/m/z88dk/z88dk/wiki/Platform---MSX), [classic ROM startup source](https://github.com/z88dk/z88dk/blob/master/lib/target/msx/classic/rom.asm): built-in ASCII8/ASCII16/Konami defines, 16 KiB logical bank model, page 1/2 startup.
3. openMSX [ROM mapper factory](https://github.com/openMSX/openMSX/blob/master/src/memory/RomFactory.cc), [user manual](https://openmsx.org/manual/user.html), and [SCC decoder example](https://github.com/openMSX/openMSX/blob/master/src/memory/Yamanooto.cc): available mapper types, explicit ROM type selection and SCC decode.

**Technical cross-check**
4. MSX Resource Center [MegaROM Mappers](https://www.msx.org/wiki/ROM_mappers): canonical switching registers, Konami4/5 differences, physical SCC register map, hardware variants and caveats.
5. Current project `docs/reports/SCREEN4_G3_REAL_LEVEL_688_SCROLL_SCHEDULER_2026-11-20.md`: actual ROM2 size pressure and proven renderer constraints.

**Confidence:** high for classic 8/16 KiB memory windows and register addresses; high that MSXgl documents the four targets and openMSX implements them; medium for behavior of arbitrary programmable/flash physical cartridges, which vary in mirrors, SCC implementation and reset semantics; **unvalidated** for z88dk 2.5 mapped-ROM build and actual game performance in SMS2MSX. These require the experiments above.


## Actual project implementation status — 2026-11-20

The older sentence claiming z88dk 2.5 mapped-ROM build is `unvalidated` is **historical**: three successive profiles now pass under pinned z88dk 2.5 and openMSX 22.0: (1) hand-written Z80 mapper signature probe, (2) actual Z80 banked CALL/RET probe, (3) **genuine, linker-generated 131,072-byte C ROMs** with `#pragma bank 1..7` and `__banked` prototypes, including nested C banked calls. Both ASCII8 and ASCII16 pass. A further C test placed real Level01 3,520-byte PNT in `RODATA_3` and executed a `CODE_3` CRC routine (EAD4h). Full hashes in `docs/reports/MEGAROM_C_BANKED_CALLS_AND_LEVEL01_ROM_DATA_2026-11-20.md`.

**Critical distinction:** z88dk's banked C abstraction uses 16 KiB *logical* banks under both mappers, mapping a pair of physical 8 KiB ASCII8 segments together. An independent 8 KiB ASCII8 slot is available to hardware but **not automatically exposed by z88dk's `__banked` call ABI**. Do not mix custom 8 KiB switching into a currently executing C banked call. Test helper on data-only windows and preserve bank state before exploiting this difference. The live Level01 renderer, IRQ safety, and physical mapper flash carts remain unvalidated.
