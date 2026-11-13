#include <stdint.h>
#include "../../src/backend/msx2/vdp.h"

#define RESULT ((volatile uint8_t *)0xC000)
#define COUNT 8

/* Direct assembly R#14 and pointer setup, to isolate the C data-port wrappers. */
static void bank0_ptr(uint8_t write_mode)
{
#asm
    xor a
    out (099h),a
    ld a,08eh
    out (099h),a
    xor a
    out (099h),a
#endasm
    if (write_mode) {
#asm
        ld a,040h
        out (099h),a
#endasm
    } else {
#asm
        xor a
        out (099h),a
#endasm
    }
}

static void bank2_ptr(uint8_t write_mode)
{
#asm
    ld a,02h
    out (099h),a
    ld a,08eh
    out (099h),a
    xor a
    out (099h),a
#endasm
    if (write_mode) {
#asm
        ld a,040h
        out (099h),a
#endasm
    } else {
#asm
        xor a
        out (099h),a
#endasm
    }
}

int main(void)
{
    uint8_t i;
#asm
    di
#endasm
    sms2msx_vdp_set_screen5();
    sms2msx_vdp_blank();

    bank0_ptr(1);
    for (i = 0; i < COUNT; ++i)
        sms2msx_vdp_write_vram_byte((uint8_t)(0x10 + i));

    bank2_ptr(1);
    for (i = 0; i < COUNT; ++i)
        sms2msx_vdp_write_vram_byte((uint8_t)(0x80 + i));

    bank0_ptr(0);
    for (i = 0; i < COUNT; ++i)
        RESULT[2 + i] = sms2msx_vdp_read_vram_byte();

    bank2_ptr(0);
    for (i = 0; i < COUNT; ++i)
        RESULT[10 + i] = sms2msx_vdp_read_vram_byte();

    RESULT[0] = 0xA5;
    RESULT[1] = 0x5A;
    sms2msx_vdp_unblank();
    for (;;) { }
    return 0;
}
