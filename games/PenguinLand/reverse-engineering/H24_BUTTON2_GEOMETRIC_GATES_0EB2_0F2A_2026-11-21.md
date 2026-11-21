# H24 — Complete Button 2 geometric and class gates 0EB2h–0F2Ah (Agent A Issue #4)

Agent B | 2026-11-21 | Issues #3/#4 | Original private Penguin Land SMS ROM (131072 B), SHA-256 `4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310`. **ROM static proof + natural replay H22/H23 branch witness; not full dynamic branch coverage.** Supersedes H09's imprecise dispatch destination addresses as corrected in H10. No source ROM published, no MSX2 runtime modification, no GitHub Actions.

## Precondition: controller and player actor state

Normal SMS input reader at 06EFh reads active-low port DCh, derives newly pressed edge bits into C114h. Player actor C400 state **02h** handler 0D05h tests `BIT 4,(C114)` at 0D5Fh → **Button 1 jumps first** to 0E62h. Only if Button 1 new edge is absent does `BIT 5,(C114)` at 0D64h route a new Button 2 edge to **0EB2h**. An already held Button 2 with no new edge is not equivalent to a new press. Other actor states and global game-mode input gates can prevent entry.

## Fixed-bank opcode-level reconstruction

`04F9h` reads one byte from SMS VDP port BEh at address passed in **DE**, after writing address to BFh. `0766h` computes the name-word address `3800h + 64 * row + 2 * column` using B=X and C=Y, with Y corrected for `C15Bh` vertical scrolling and wrapped at 224 pixels. Each 8×8 name entry occupies 2 bytes. All comparisons below involving high attributes are explicitly masked.

1. `0EB2h–0EC6h`: `B=(IY+08h)&F0h` (player integer X aligned to **16 px**); `C=(IY+06h)` (integer Y); `HL=0766(B,C)`; `INC HL`, `DE=HL` gives the **high attribute byte address**. `A=04F9(DE)&E0h`. **RET if A==00h**; note this E0h mask intentionally conflates 00/10h.
2. `0EC7h–0ECBh`: if **masked A==A0h**, `JP 0F6Dh` immediately, before any subsequent neighborhood or overhead test. Thus **A0h/B0h** share this early path. The destination writer is H10/H11: guarded C29D=0, `0Dh` descriptor producing B0 class, then temporary overlay/restoration. This first probe is not the later branch dispatch at 0F2Fh.
3. `0ECCh–0EECh`: `step=(-4 name-table bytes)` if `(IY+21h)==0`, else `step=+4`. In 2-byte SMS name words, this is a **2-cell / 16-pixel horizontal neighbor**. `probe=(first_high_attr_address+step)&FFFFh`. If `(first_high XOR probe)&40h !=0`, i.e. word address calculation crossed a 64-byte name-table row, compensate `probe += +40h` for negative step, or `probe += -40h` for positive step. The source tests the **low address bit 6**, not an abstract X range.
4. `0EEDh–0EF5h`: `column_byte=probe&3Fh`; **RET if below 04h or at least 3Ch**. Only offsets 04h..3Bh are accepted (the 2 extreme 8×8 columns at either side are excluded after the row-boundary adjustment).
5. `0EF6h–0EFFh`: save `BC=probe` (still high-attribute address); `DE=probe`; `A=04F9(DE)&E0h`; **RET if zero**. For ordinary dispatch classes, this neighbor must be nonempty.
6. `0F00h–0F16h`: compute `overhead=probe-40h` (one SMS name-table row = **8 vertical pixels**), and if its high-byte is below 38h, add 0700h to the address high byte (the original name-table wrap behavior). `CALL 07FFh` maps this name address to scroll-relative on-screen Y; **if returned Y >= C8h (200 px), skip the overhead content gate** and continue to the class dispatch.
7. `0F18h–0F28h` (only if overhead is in the examined vertical band): `A=04F9(overhead)&E0h`; if **00h**, allow. If **E0h**, allow only when **C19Ch != 0**. If nonzero and not E0h, **RET**; if E0h and C19Ch==0, **RET**. This is not a universal solidity test; it is an obstacle **above the selected neighboring 2×2 block**.
8. `0F29h–0F2Ah`: restore **DE=BC=neighbor high-attribute address**; `0F2Bh DEC BC` gives the corresponding name-word low-byte address, while `0F2Ch CALL 04F9h` still reads the **high attribute byte via unchanged DE**, and `AND E0h` selects the later class. Correct H10 `JR Z` targets: class 20/30→**0F42h**, 40/50→**0F57h**, 60/70→**0F6Ch (RET)**, 80/90→**0F8Eh**; all other masked classes return at 0F41h. The early first-probe A0/B0 path is separate.

## Pseudocode

```python
# Entry only on player-state02, Button2-new-edge, no preceding Button1 edge.
B = player.x_integer & 0xF0
C = player.y_integer
first = sms_name_word_address(B, C, scroll_C15B) + 1
if (vdp_read_high(first) & 0xE0) == 0: return
if (vdp_read_high(first) & 0xE0) == 0xA0:
    return handle_A0_B0_special(first)      # 0F6D

delta = +4 if player.field_21 != 0 else -4
probe = (first + delta) & 0xFFFF
if ((first ^ probe) & 0x40):
    probe = (probe + (0x40 if delta < 0 else -0x40)) & 0xFFFF
if (probe & 0x3F) < 4 or (probe & 0x3F) >= 0x3C: return
probe_class = vdp_read_high(probe) & 0xE0
if probe_class == 0: return

upper = (probe - 0x40) & 0xFFFF
if (upper >> 8) < 0x38: upper = (upper + 0x700) & 0xFFFF
if sms_helper_07FF_screen_y(upper, scroll_C15B) < 0xC8:
    top = vdp_read_high(upper) & 0xE0
    if top and not (top == 0xE0 and C19C != 0): return

name_word_base = (probe - 1) & 0xFFFF
match probe_class:
    case 0x20: handle_0F42(name_word_base)
    case 0x40: handle_0F57(name_word_base)
    case 0x60: return
    case 0x80: handle_0F8E(name_word_base)
    case _: return
```

Here `sms_name_word_address` and `sms_helper_07FF_screen_y` are ROM-exact algorithms, not host MSX2 screen mapping. `C19Ch` is the original changing mode value, not universally a boolean 'solid' flag. The special first-probe path uses `AND E0`, so it really treats A0 and B0 together. The final dispatch also uses `AND E0`, hence pairs 20/30,40/50,60/70,80/90.

## Natural first-level vector already observed: H22/H23

Original user Chimera `START01.chimeraProject` **3020 frames**, SHA-256 `ccfc9f63a3fb85e156c19f01dd16f224dd2b9c8dd295bb5e8d0e41c99b617ac2`, replayed unmodified in Gearsystem. Button2 pressed at input frame **2808**. At PC **0F42h** CPU had `A=20h, BC=3A98h, DE=3A99h, IY=C400h, C114=20h` and player `X=7A40h (122.25),Y=5000h (80)`, state 02h, egg state12h. At frame2809 player state04h and `C292=1` with target `C290=3A98h`. The four name words at 3A98h/3A9Ah/3AD8h/3ADAh go **20→60→00** with phase updates 2811/2823/2835/2847/2859/2871; C292 clears 2871. These are genuine ROM input and CPU/VRAM observations.

Geometry model with **illustrative** `C15B=00`, `(IY+21)=0` produces `first=3A9Dh`, `neighbor=3A99h`, `name_word_base=3A98h`; the last two are corroborated by Gearsystem. **C15B and (IY+21) were not logged at the 0EB2h instruction** in the H22 capture: this model assignment is a consistent inference, NOT a direct measurement. A fresh full Chimera replay with breakpoint at 0EB2 timed out in this environment; no fabricated direct 0EB2 CPU snapshot.

## Specific Agent A integration contract and gaps

**READY FOR A**: implement this exact sequence of **distinct early exits**, not a binary collision predicate. Key inputs: player state02, new Button2 edge priority vs Button1; player integer X/Y, player `+21h` side selection, SMS vertical scroll `C15B`, original or converted logical class map at name-table-address resolution, overhead query + C19C, and per-class mutable action/cooldown gates. Treat H23 class20 natural destruction as a gold regression; H18/H19/H20 instrumented examples separately.

**NOT DONE**: legitimate natural Level01 contact with class40 at (5,33), 80 at (11,36), A0 at (9,36); their initial frame actor/scroll/VRAM conditions remain UNKNOWN. No additional original-ROM gameplay trace from this static milestone. H19 corrects H12: on the exercised class40 actor state25 restores the 40 class after a transient 00. Natural multi-actor collision, egg C0 contact and E0 mode still need discriminating replays.

**Verification:** SHA-gated `tools/re/penguinland/verify_h24_button2_geometric_gates.py` checks eight exact original-ROM code spans (including 04F9,0766,07FF), 15 synthetic branch/edge/overhead vectors and optionally H22's original CPU breakpoint JSON. **Executed locally PASS** (8 original code spans, 15 synthetic, H22 original breakpoint witness). Synthetic vectors are not SMS execution and prove only internal consistency of the byte-derived model.

**Confidence:** HIGH on fixed-bank opcode disassembly and H22 natural PC/VRAM contact; MEDIUM on the derived source-name mapping without live C15B measurement; UNKNOWN for 40/80/A0 natural gameplay reachability.
