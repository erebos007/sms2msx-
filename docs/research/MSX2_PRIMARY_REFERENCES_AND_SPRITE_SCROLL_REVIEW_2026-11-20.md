# MSX2 sources and user optimization proposals — evidence review

**Date:** 2026-11-20  
**Scope:** retain references for SMS2MSX and critically assess R#23 sprite positioning, sprite-2 SAT sentinel, OR colors, cartridge startup and optional parallax.  
**Status:** source review, not a new ROM / emulator measurement. No hardware test or GitHub Action.

## Provenance

User supplied three source documents (locally inspected, **do not commit copyrighted PDFs**):
- `V9938-programmers-guide insecure.pdf`: 108 pages; SHA-256 `9e2a16c70114c0f3522c6b00a3819d80b713a4349b717e5a8afebc30309a3d73`; ASCII/Yamaha guide edited by Eugeny Brychkov; use §2 registers, §3.5 Graphic2/3, §5.2 Sprite Mode 2 (notably pp. 101–104).
- `z80-documented.pdf`: Sean Young, *The Undocumented Z80 Documented*, version 0.91 (2005), 52 pages; SHA-256 `6413048f39c2e735373b1fb23102599133bc64ccd0ed63b16fbc1173643d7a9d`; §4.3, §4.4 and §5 relevant.
- `MSX2-Technical-Handbook.zip`: Markdown transcription of *MSX2 Technical Handbook*, Chapter4a/4b and Chapter5a/5b; SHA-256 `9d9c84a76a4d7a3821c973f9cc8259a2204d76fb8533477feba1cd5d08c629f2`. Inspected actual embedded `Chapter4a.md`, `Chapter4b.md`, `Chapter5a.md`, `Chapter5b.md`. Chapter 4 = **VDP and display screen**, including R#23, G3/SCREEN4, sprite mode 2, graphics commands; Chapter 5 = **BIOS/peripherals**, including PSG, joystick and cartridge/slot software; earlier references to Chapter 5 as merely graphics should be corrected.

Public user-supplied web resources, inspected:
1. https://www.msx.org/wiki/Develop_a_program_in_cartridge_ROM (header/INIT, slots, MegaROM example, RAM/work area).
2. https://www.msx.org/wiki/The_OR_Color (sprite mode 2 CC bit 6, palette design and sprite overlap).
Additional corroboration: https://openmsx.org/vdp-vram-timing/vdp-timing.html and https://map.grauw.nl/articles/scrolling.php.

## Evidence classification

| Proposal | Source-supported observation | Assessment | Priority |
|---|---|---|---|
| Sprites shift vertically with VDP R#23 | V9938 guide §2.1.4 and §5.2.2 plus Handbook Ch4 §4 and §5 support vertical scroll of display including sprite positioning; R#23 is modulo 256 | **True**. Sprite SAT positions require a consistent coordinate transformation | **P0: before implementing multi-actor renderer** |
| Proposed `SpriteSATY = (ScreenY + R23_ZoneJeu - 1) & 255` | The VDP stores a sprite Y value conventionally one less than the first visible pixel, and R#23 controls display start | **Plausible algebraically** for sprite's desired physical scanline, but only *conditional* on actual HUD split timing and camera/viewport coordinates. Do not accept as universally validated. | P0: small register sweep ROM |
| `D8h` is sprite mode 2 SAT terminator | Handbook Ch4 §5.3.2, Yamaha guide p. 102 | **Confirmed**: SAT Y=216 (D8h) causes all *following* sprite planes to disappear. Important: the reserved code is the **raw SAT Y byte**, not just an inferred screen Y | P0: enforce in sprite writer |
| Clamp `D8h` to `D9h` in active SAT | Guide explicitly says choose 215 or 217 if sprite must be displayed at would-be 216 | **Possible fallback** (1-pixel visual displacement), not exact positioning. For robust production code, prefer retiming / clipping / a deliberate policy, and reserve D8h exclusively for an intentional final sentinel; do not blindly nudge all sprites | P1 |
| Off-screen sprite SAT `D9h` | D8h sentinel exception; D9h is not termination | D9h avoids terminating later sprites, but is **not a general off-screen sentinel** for all R#23 values: a given raw Y may become visible after scrolling. Better keep disabled sprites in a separately managed compact active SAT list and place D8h at *exactly one* termination entry. For 32 active sprites, no extra sentinel slot exists. | P1 |
| Sprite OR colors | MSX.org OR-color wiki and Handbook Ch4 §5.3.2: sprite color table is located 512 bytes before SAT; each sprite has 16 color bytes; bit 6 CC controls combining with higher-priority non-CC sprite; color indices combine by bitwise OR | **Confirmed**, could allow multi-hued penguin/egg/Cameel with 2 superimposed sprite planes. Palette must be designed jointly with background; reduces effective sprite budget (8 sprites/scanline becomes up to 4 two-layer objects). | P1: visual POC after basic actors |
| Parallax by rewriting 8 pattern bytes at half scroll rate | G3 pattern generator tables described by Handbook Ch4 §3.5 and Yamaha guide §3.5. Editing pattern bytes changes **all tile occurrences that reference the same pattern index in the affected section**, not one isolated backdrop object | **Unproven as a useful or cheap effect**. Scrolling bitmap bits within a pattern creates local texture motion, not automatically coherent parallax across tile boundaries; needs boundary exchange, section-aware pattern/color updates and VBlank bandwidth measurement. | P3, defer |
| Lots of spare VBlank time | Existing project checks S#2.VR after PNT and SAT across 720/720 frames; Yamaha guide §2.2 says VR=1 through vertical retrace **and borders** | **Not demonstrated**. VR high is a *checkpoint*, not an upper bound on CPU cycles or a guarantee of spare bandwidth on a physical V9938. Do not budget additional FX on this premise. | P0: precise timing before extra VDP work |
| Cartridge startup and MegaROM bank manager | MSX.org cartridge guide and Handbook Ch5 §7.1–7.3: 16-byte AB header; INIT, slot selection, page layout, ROM mapper examples, RAM work area and hooks | **Directly useful to current 128KiB mapper prototype**. Slot selection and mapper bank switching are distinct. A BIOS INIT does not guarantee 4000h–BFFFh both map to cartridge; select other page explicitly as required. | **P0: mapper smoke design** |
| Z80 OTIR assumptions | Sean Young §4.3/4.4: I/O block instructions affect flags, OUTI/OTIR drive entire BC onto address bus, and block instruction repetitions can be interruptible between iterations | **Relevant for correctness**: use port 98h, protect control-port latch transactions, avoid relying on preserved flags after OTIR; DI for critical sections; do not confuse OTIR atomicity with uninterrupted multi-byte VDP operations. | P1: annotate assembly |

## Proposed SAT contract for SMS2MSX

The user-suggested camera formula (screen-space target then R#23 compensation) is logically:

```text
desired_screen_y = world_y - camera_y + hud_height
raw_sat_y       = (desired_screen_y + actual_r23_at_sprite_scanline - 1) & 0xFF
```

**Conditions and caveats**:
1. This is a proposed coordinate contract, not yet a measured SCREEN4+R#19 HUD+R#23 sprite test. For the *gameplay region* with `actual_r23 = camera_y mod 256`, the camera terms cancel, leaving `raw_sat_y = (world_y + hud_height - 1) mod 256`, for actors in the same scrolling coordinate plane. For the HUD region with R#23 reset, the formula is different: do not assume that the sprite renderer automatically clips at the HUD boundary.
2. **R#23 at the scanline where a sprite is fetched matters.** Partial split via R#19 can cause a sprite intersecting the HUD boundary to be treated differently; test boundary crossing and line interrupt timing. Avoid reusing a formula for full-screen scrolling when the HUD split is enabled.
3. Test `raw_sat_y == 0xD8` **before writing any SAT entry**. The termination semantics are raw-Y based. For an active sprite hitting this forbidden coordinate, one-pixel +/− adjustment is an approximation, and alternative clipping or SAT structure might be needed.
4. With 16x16 sprite mode, original Y is defined as the row before first displayed row; reference and measurement should pin off-by-one. Keep gameplay collisions in **world coordinates**, independent of this renderer-only conversion.

### Discriminating emulator test plan (not executed)

Use existing SCREEN4/G3 + R#19 HUD split diagnostic and isolated SAT test sprites, test R#23={0,1,23,24,215,216,217,254,255}, and desired screen Y around HUD boundary={0,23,24,25,191,211}. Each frame:
- Write known sprite patterns and full SAT/color table to VRAM; force one sprite raw SAT Y=216 at a chosen index followed by a second sprite. Verify second disappears and preceding sprite remains, then change sentinel to 215/217 and verify recovery.
- Compare actual on-screen Y from emulator renderer/capture against predicted Y, including actor crossing the HUD split; record R#19/raster phase and pixel-level expected/actual.
- Sweep R#23 through 255→0 and ensure the 216 collision is handled, including multiple sprites at different world Y.
- Document machine profile, frame indices, exact ROM/result/SHA-256 and any approximations. One Panasonic A1-WSX hardware pass only after representative POC; don't schedule a multi-machine validation campaign.

Stop if the source formula predicts wrongly; revise viewport/split contract rather than silently adding per-frame nudges.

## OR-color follow-up

- Use the 16-color V9938 **palette index**; palette RGB values do not themselves combine via OR. Overlap yields the bitwise OR of the two *indices* (e.g. 2 OR 1 = 3), and palette entry 3 determines the final RGB.
- Sprite mode 2 color table per sprite starts at `SAT_BASE - 0x200 + sprite_index*16`; keep this table aligned and inside planned VRAM layout. Existing project has SAT `AA00h` and color table `A800h`, which matches this relation.
- Candidate: 2-layer penguin for up to three colors per row; egg 1 layer unless evidence or palette needs justify layering. Check eight-sprites-per-scanline limit, priorities, sprite collision flags and actual foreground occlusion. Palette tradeoffs with the background must be measured, not guessed.
- The palette is shared between sprites and background; palette design can improve perceived fidelity *without* extra VRAM bandwidth, while pattern/color changes per frame for parallax cost bandwidth.

## Cartridge/mapper implementation cautions from the new sources

- The MSX BIOS detects `AB` headers at `4000h` or `8000h` and calls INIT in the corresponding selected slot. BIOS entry and selecting ROM **pages** are different from selecting physical MegaROM **segments**.
- The MSX.org article includes a **128KiB ASCII16 assembler example**, useful as a smoke-test startup reference; check actual assembler/linker syntax against local z88dk 2.5. For ASCII8 we must still build separate explicit-window smoke.
- Allocate game work area in real RAM, avoid corrupting BIOS work variables and slot registers; Handbook Ch5 §7.3.2 warns not to assume SP at FFFFh is safe when the expanded-slot register occupies FFFFh. It also notes that inter-slot BIOS calls may modify IX/IY. Audit our future banked-call ABI.
- **Do not** commit copyrighted PDFs or extracted full handbook to the public repository. This report records pointers, page/section locations and SHA-256 only.

## Result and next engineering sequence

No runtime code was changed and no emulator probe executed in this documentation cycle. Main branch's real-world 688-pixel baseline remains unchanged.

1. Build actual **128KiB ASCII8 vs ASCII16** bank-signature ROMs and verify under forced mapper types, leveraging cartridge INIT and slot evidence.
2. In parallel or next, build the compact R#23/SAT D8h/HUD-boundary probe. This is important before actor rendering, but not a blocker for mapper startup experiment.
3. Integrate player+egg SAT writer with a single source of truth for world→screen→raw SAT coordinates; consider OR-color layering only after 1-layer sprites and full SAT behavior pass.
4. Parallax is an optional visual enhancement **after** stable gameplay and measured VBlank headroom, not a near-term optimization.

**Confidence:** high on documented D8h/CC/cart-header rules, medium on the proposed HUD-specific SAT compensation until a scanline test, low on the practical benefit of pattern-byte parallax without a dedicated renderer trial.


## Correction de périmètre — 2026-11-20 : Penguin Land ne possède PAS de HUD

**Rectification explicite, demandée par l'utilisateur.** Le contrat principal de Penguin Land, `games/PenguinLand/poc/POC_SCOPE_AND_GAMEPLAY_CONTRACT_2026-11-18.md`, précise déjà : **« Penguin Land has no HUD; do not reserve rows or implement a fixed HUD/playfield split. »** Ce contrat prime sur les formulations génériques du présent rapport. Dans la table précédente, toute mention « HUD / split R#19 P0 » doit être lue comme **une possibilité future du framework**, et non comme un prérequis du jeu.

Pour **Penguin Land** : rendu SCREEN4/G3 plein écran, un seul régime de R#23, aucun partage HUD/zone de jeu, aucune interruption R#19 nécessaire. Les tests antérieurs confirment même une propriété pratique : un acteur de coordonnée monde Y=40, écrit dans la SAT avec Y brut=39, apparaît à l'écran à Y=120 après 688 pixels de défilement (R#23=176). La représentation en coordonnées monde dans la SAT est donc le **point de départ validé** pour ce jeu ; il n'est pas justifié de recalculer Y dans la SAT à chaque pixel de caméra. Éviter l'erreur consistant à appliquer une compensation R#23 supplémentaire une seconde fois.

Le problème de **la valeur spéciale brute `D8h` (216)** demeure pertinent pour Penguin Land : contrôler les coordonnées SAT générées, maintenir une liste d'entrées actives cohérente, réserver la sentinelle à la fin et valider la transition R#23=255→0. Les expériences R#19 / HUD sont classées en **extension facultative du moteur multi-jeux**, pas dans le chemin critique Penguin Land. Tests supplémentaires pour Penguin Land : balayage plein écran R#23/Y et sentinelle SAT, sans hook raster.

Le prochain jalon prioritaire reste le placement du gameplay et des ressources dans les banques MegaROM, puis l'intégration joueur/œuf/Cameel. Conserver les diagnostics HUD déjà validés comme références *framework*, sans les insérer dans la ROM Penguin Land.
