#include <stdint.h>

/*
 * Generic MSX2 page-3 RAM / stack-page diagnostic.
 *
 * No manufacturer-specific slot ID is assumed. The probe derives the
 * currently selected page-3 slot from RSLREG, EXPTBL and SLTTBL, verifies
 * that page-3 memory is writable, then maps page 2 to that same RAM slot
 * with ENASLT only when page 2 is not already there. The stack is moved
 * to page 2 before any optional page-3 remap would be needed.
 *
 * Result block at C000h (24 bytes):
 *   00 A5 marker
 *   01 5A pass / E1 page-3 RAM test failed
 *   02 RSLREG after page-2 mapping
 *   03 EXPTBL byte for the detected primary slot
 *   04 SLTTBL shadow for the detected primary slot
 *   05 detected page-3 RAM slot ID
 *   06..0D test pattern
 *   0E..15 inverse pattern
 *   16 page-2 slot ID before mapping
 *   17 5A completion marker
 *
 * The test uses the page-3 slot already selected by the BIOS as the
 * candidate Main RAM slot. It does not scan or write arbitrary slots.
 */

int main(void)
{
#asm
        di

        ; Decode the current page-3 primary slot from RSLREG bits 7..6.
        call    0138h
        and     0C0h
        rrca
        rrca
        rrca
        rrca
        rrca
        rrca
        ld      c,a

        ; If this primary slot is expanded, append page-3's secondary ID
        ; from SLTTBL[primary] bits 7..6.
        ld      hl,0FCC1h
        ld      e,c
        ld      d,0
        add     hl,de
        ld      a,(hl)
        bit     7,a
        jr      z,generic_page3_unexpanded

        ld      hl,0FCC5h
        ld      e,c
        ld      d,0
        add     hl,de
        ld      a,(hl)
        rrca
        rrca
        rrca
        rrca
        and     0Ch
        or      080h
        or      c
        jr      generic_page3_slot_ready

generic_page3_unexpanded:
        ld      a,c

generic_page3_slot_ready:
        ld      (0C030h),a

        ; Derive the page-2 slot ID before changing any mapping.
        call    0138h
        and     030h
        rrca
        rrca
        rrca
        rrca
        ld      c,a
        ld      hl,0FCC1h
        ld      e,c
        ld      d,0
        add     hl,de
        ld      a,(hl)
        bit     7,a
        jr      z,generic_page2_unexpanded

        ld      hl,0FCC5h
        ld      e,c
        ld      d,0
        add     hl,de
        ld      a,(hl)
        rrca
        rrca
        and     0Ch
        or      080h
        or      c
        jr      generic_page2_slot_ready

generic_page2_unexpanded:
        ld      a,c

generic_page2_slot_ready:
        ld      (0C031h),a

        ; Non-destructively test the currently selected page-3 RAM.
        ; Save C020..C027 at C028..C02F, write/read a signature, restore.
        ld      hl,0C020h
        ld      de,0C028h
        ld      b,8
generic_save_page3:
        ld      a,(hl)
        ld      (de),a
        inc     hl
        inc     de
        djnz    generic_save_page3

        ld      hl,0C020h
        ld      de,generic_pattern
        ld      b,8
generic_write_page3:
        ld      a,(de)
        ld      (hl),a
        inc     hl
        inc     de
        djnz    generic_write_page3

        ld      a,1
        ld      (0C032h),a
        ld      hl,0C020h
        ld      de,generic_pattern
        ld      b,8
generic_verify_page3:
        ld      a,(de)
        cp      (hl)
        jr      z,generic_page3_byte_ok
        xor     a
        ld      (0C032h),a
generic_page3_byte_ok:
        inc     hl
        inc     de
        djnz    generic_verify_page3

        ld      hl,0C028h
        ld      de,0C020h
        ld      b,8
generic_restore_page3:
        ld      a,(hl)
        ld      (de),a
        inc     hl
        inc     de
        djnz    generic_restore_page3

        ; Map page 2 to the detected RAM slot only if it is not already there.
        ld      a,(0C030h)
        ld      b,a
        ld      a,(0C031h)
        cp      b
        jr      z,generic_page2_already_ram
        ld      a,b
        ld      hl,08000h
        call    0024h

generic_page2_already_ram:
        ; The original stack is in page 3. Page 2 is now RAM, so relocate it.
        ld      sp,0BFF0h

        ; Capture the resulting primary register and the detected slot tables.
        call    0138h
        ld      (0C002h),a

        ld      a,(0C030h)
        and     03h
        ld      c,a
        ld      hl,0FCC1h
        ld      e,c
        ld      d,0
        add     hl,de
        ld      a,(hl)
        ld      (0C003h),a

        ld      hl,0FCC5h
        ld      e,c
        ld      d,0
        add     hl,de
        ld      a,(hl)
        ld      (0C004h),a

        ld      a,(0C030h)
        ld      (0C005h),a

        ; Publish the test and inverse signatures in the verified page-3 RAM.
        ld      hl,0C006h
        ld      de,generic_pattern
        ld      b,8
generic_publish_pattern:
        ld      a,(de)
        ld      (hl),a
        inc     hl
        inc     de
        djnz    generic_publish_pattern

        ld      hl,0C00Eh
        ld      de,generic_inverse
        ld      b,8
generic_publish_inverse:
        ld      a,(de)
        ld      (hl),a
        inc     hl
        inc     de
        djnz    generic_publish_inverse

        ld      a,(0C031h)
        ld      (0C016h),a

        ld      a,0A5h
        ld      (0C000h),a
        ld      a,(0C032h)
        or      a
        jr      z,generic_page3_fail
        ld      a,05Ah
        jr      generic_publish_status

generic_page3_fail:
        ld      a,0E1h

generic_publish_status:
        ld      (0C001h),a
        ld      (0C017h),a
        ; Completion marker is always 5Ah; status remains at offset 1.
        ld      a,05Ah
        ld      (0C017h),a

generic_page3_hang:
        jr      generic_page3_hang

generic_pattern:
        db      13h,27h,3Bh,4Dh,5Fh,61h,75h,89h
generic_inverse:
        db      0ECh,0D8h,0C4h,0B2h,0A0h,9Eh,8Ah,76h
#endasm
    return 0;
}
