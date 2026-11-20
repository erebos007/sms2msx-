# ADR-001 — One mapper profile per SMS2MSX game

**Decision date:** 2026-11-20  
**Status:** Proposed / research-confirmed, **not implemented or runtime-tested**  
**Reference:** [MSX_MEGAROM_MAPPER_REFERENCE.md](MSX_MEGAROM_MAPPER_REFERENCE.md)

## Context

The initial Penguin Land Round 01 SCREEN4/G3 full-level scheduler now works under openMSX 22.0 in a 16 KiB ROM2 proof of concept, with just 309 bytes reported free in that bank. The original SMS game is reported as 128 KiB. Our current bottleneck is **the ROM2 bank's available code/data space**, not a demonstrated VRAM bandwidth problem.

SMS2MSX is a reusable framework: different converted games may have very different asset sizes, code/level layouts, bank-crossing patterns and eventual sound requirements.

## Decision

1. **Do not hard-code a mapper in the renderer or gameplay framework.** Mapper selection belongs to a **per-game build profile**, with a neutral bank manager and explicit memory-window capabilities.
2. **First candidate for Penguin Land: 128 KiB ASCII8** (16×8 KiB). It offers an established MSX ecosystem mapper with fine-grained asset windows, and is the default suggested by the MSXgl author documentation.
3. **Also prototype 128 KiB ASCII16** (8×16 KiB) as a valid, potentially simpler alternative for contiguous 16 KiB code or asset blocks. **ASCII16 does not grant extra headroom over ASCII8 at equal total ROM size.**
4. **Retain Konami4 as a compatibility option** for future ports, not the default for Penguin Land; its first 8 KiB is conventionally fixed.
5. **Retain Konami5/SCC as a future option**, separately selected only when we deliberately want SCC audio and target hardware/loader provides an SCC. Do not make SCC mandatory for SMS2MSX or conflate it with PSG support.
6. Select **128/256/512 KiB ROM capacity independently of mapper granularity**. The final size follows actual linker occupancy and asset packing, not the original SMS ROM file size.

## Guardrails

- Always-visible bootstrap, ISR and VBlank-critical scheduler must not depend on an unmapped bank.
- Preserve SCREEN4/G3 32-byte row precomputation + OTIR discipline.
- Mapper writes must not disturb code currently executing from the changed window; bank switches happen outside the VBlank critical section where possible.
- The 64 KiB logical Z80 address space, 64 KiB MSX2 RAM requirement and 128 KiB V9938 VRAM are **independent** of cartridge ROM capacity.
- A mapper profile is **not validated** until a correctly sized ROM with distinct bank signatures has run under openMSX with forced mapper type.
- Keep model/mapper-specific hardware checks minimal and targeted; one physical Panasonic A1-WSX test after stable integration.

## Prototype-specific experiments

| Step | Objective | Success criterion |
|---|---|---|
| A1 | Build a 128 KiB ASCII8 ROM with pinned z88dk 2.5 / chosen linker | 16×8 KiB, fixed boot, unique signatures |
| A2 | Select at least two independent 8 KiB data windows | Read back distinct bank signatures at 8000h and A000h |
| A3 | Build 128 KiB ASCII16 | 8×16 KiB, signatures at 8000h–BFFFh after 7000h writes |
| A4 | Run representative Level01 pattern/PNT sourcing from ROM banks | Same asset hashes/VRAM result as validated ROM2 |
| A5 | Measure fixed-bank code occupancy and switching overhead | Document bank map, calls and cycles; no ISR hazard |
| B | If 128 KiB cannot hold actual game | Escalate to 256 KiB *within chosen mapper* before changing mapper type |
| C | When audio integration begins | Independently test PSG fallback and Konami5 SCC hardware/volume/frequency access |

**Decision point:** choose one production mapper for the Penguin Land build *after A1–A5*, while keeping all four profile identifiers in design documentation for subsequent games. Until then, ASCII8 is a **preferred candidate**, not an established project-wide binary interface.

## Links to primary technical references

- [MSXgl mapped-ROM build specification](https://aoineko.org/msxgl/index.php?title=Create_a_mapped_ROM)
- [MSXgl supported targets and ROM sizes](https://aoineko.org/msxgl/index.php?title=Target)
- [z88dk MSX mapped-ROM conventions](https://github-wiki-see.page/m/z88dk/z88dk/wiki/Platform---MSX)
- [z88dk classic ROM startup](https://github.com/z88dk/z88dk/blob/master/lib/target/msx/classic/rom.asm)
- [openMSX mapper factory](https://github.com/openMSX/openMSX/blob/master/src/memory/RomFactory.cc)
- [MSX mapper hardware reference](https://www.msx.org/wiki/ROM_mappers)


## Evidence update — 2026-11-20: executable bank windows, and game-specific screen policy

The ASCII8 and ASCII16 128 KiB candidates are now **validated for actual Z80 execution and return from switched banks** under openMSX 22.0: a permanent bank-0 bootstrap selects every ROM bank, calls a function at 9000h and B000h, and verifies read-only bytes in the same windows. 32/32 (ASCII8) and 16/16 (ASCII16) calls succeed; memory signatures and zero-error counter verified. Detailed binary hashes, negative control and reproduction: `docs/reports/MEGAROM_CROSSBANK_EXECUTION_2026-11-20.md`.

This **does not yet validate C linker-generated banked calls or ISR safety**, nor fix the measured occupancy of the full Level01 renderer. Thus ASCII8 remains the leading candidate, not a finalized production ABI. Next: z88dk banked-C/trampoline + linker map; then move Level01 resources to banks.

**Rendering profile correction:** Penguin Land has **NO HUD**. Its SCREEN4/G3 rendering uses full-screen R#23; do not deploy an R#19 raster split or HUD-specific sprite compensation in this game. Keep R#19/HUD as an independently enabled *framework feature for other games*. Confirm against `games/PenguinLand/poc/POC_SCOPE_AND_GAMEPLAY_CONTRACT_2026-11-18.md`. Sprite SAT `D8h` sentinel protection remains generally required.


## Implementation evidence update — 2026-11-20: genuine C-linked MegaROM and Level01 ROM storage

**Decision status: ASCII8 remains preferred; both implementations now validated for banked C calls.** The pinned z88dk 2.5 compiler/linker has emitted full, genuinely linked **128 KiB** ASCII8 and ASCII16 ROM images with functions in banks 1–7. openMSX 22.0 confirmed direct and nested C `__banked` calls and return-path restoration, not simply Z80 hand-written calls or 16 KiB images padded to 128 KiB. Source/tests: `tests/mapper/c_128k/`, `tools/mapper/run_banked_c_128k_smoke.sh`, report `docs/reports/MEGAROM_C_BANKED_CALLS_AND_LEVEL01_ROM_DATA_2026-11-20.md`.

Real Level01 **3,520-byte converted PNT** was also linked into **RODATA_3**, with CRC-16/CCITT-FALSE EAD4h calculated by an actual C function in **CODE_3**; both ASCII8 and ASCII16 ROMs pass. The current production architecture should keep the VBlank-critical renderer in fixed code, stage row contents into RAM outside VBlank, and use a writable RAM world mirror initially for destructible terrain. A sparse overlay is an optional later optimization. Remaining gate: full banked SCREEN4/G3 688-scroll ROM and IRQ-safe VDP + mapper interactions; neither has been demonstrated by the small banked C smokes.
