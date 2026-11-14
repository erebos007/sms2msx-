#include <stdint.h>

/*
 * Page-3 slot remap diagnostic for Sony HB-F1.
 *
 * ENASLT (BIOS 0024h) selects expanded slot 3.3 for address C000h.
 * Page 2 is first mapped to the RAM slot while the original stack is still
 * active in page 3. The stack is then moved to BFF0h, so the second ENASLT
 * call/return stack remains in mapped RAM while page 3 changes underneath.
 *
 * Result block at C000h is written only after the remap:
 *   00 A5 marker, 01 5A pass, 02 RSLREG primary slot register,
 *   03 BIOS SLTTBL shadow for primary slot 3 (FCC8h), 04..0B test pattern,
 *   0C..13 inverse pattern, 14 5A completion.
 */

#define RESULT ((volatile uint8_t *)0xC000)

int main(void)
{
#asm
        di
        ; Map page 2 to expanded primary 3, secondary 3 while the
        ; original stack is still in page 3 RAM.
        ld      a,08Fh
        ld      hl,08000h
        call    0024h

        ; Page 2 is now RAM: move the stack there before remapping page 3.
        ld      sp,0BFF0h
        ; Map page 3 to expanded primary 3, secondary 3.
        ld      a,08Fh
        ld      hl,0C000h
        call    0024h

        ; Capture the slot-register state after ENASLT.
        call    0138h
        ld      (0C002h),a
        ld      a,(0FCC8h)
        ld      (0C003h),a

        ; Write and verify a nontrivial pattern in page-3 RAM.
        ld      hl,0C004h
        ld      de,pattern
        ld      b,8
write_pattern:
        ld      a,(de)
        ld      (hl),a
        inc     de
        inc     hl
        djnz    write_pattern

        ld      hl,0C004h
        ld      de,pattern
        ld      b,8
verify_pattern:
        ld      a,(de)
        cp      (hl)
        jr      nz,fail
        inc     de
        inc     hl
        djnz    verify_pattern

        ld      hl,0C00Ch
        ld      de,inverse_pattern
        ld      b,8
write_inverse:
        ld      a,(de)
        ld      (hl),a
        inc     de
        inc     hl
        djnz    write_inverse

        ld      a,0A5h
        ld      (0C000h),a
        ld      a,05Ah
        ld      (0C001h),a
        ld      (0C014h),a
        ei
hang:
        jr      hang

fail:
        ld      a,0A5h
        ld      (0C000h),a
        ld      a,0E1h
        ld      (0C001h),a
        ld      (0C014h),a
        ei
fail_hang:
        jr      fail_hang

pattern:
        db      13h,27h,3Bh,4Dh,5Fh,61h,75h,89h
inverse_pattern:
        db      0ECh,0D8h,0C4h,0B2h,0A0h,9Eh,8Ah,76h
#endasm
    return 0;
}
