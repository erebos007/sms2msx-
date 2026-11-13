#include <stdint.h>
#include "../../src/backend/msx2/vdp.h"

#define RESULT ((volatile uint8_t *)0xC000)
#define COUNT 8

static const uint8_t bank0_expected[COUNT] = {
    0x10, 0x11, 0x12, 0x13, 0x14, 0x15, 0x16, 0x17
};
static const uint8_t bank2_expected[COUNT] = {
    0x80, 0x81, 0x82, 0x83, 0x84, 0x85, 0x86, 0x87
};

int main(void)
{
    uint8_t i;
    uint8_t ok = 1;

#asm
    di
#endasm
    sms2msx_vdp_set_screen5();
    sms2msx_vdp_blank();

    /* Same 14-bit offset in two distinct 16 KiB R#14 banks. */
    sms2msx_vdp_set_vram_write_address(0x00000100UL);
    for (i = 0; i < COUNT; ++i)
        sms2msx_vdp_write_vram_byte(bank0_expected[i]);

    sms2msx_vdp_set_vram_write_address(0x00008100UL);
    for (i = 0; i < COUNT; ++i)
        sms2msx_vdp_write_vram_byte(bank2_expected[i]);

    sms2msx_vdp_set_vram_read_address(0x00000100UL);
    for (i = 0; i < COUNT; ++i) {
        uint8_t value = sms2msx_vdp_read_vram_byte();
        RESULT[2 + i] = value;
        if (value != bank0_expected[i]) ok = 0;
    }

    sms2msx_vdp_set_vram_read_address(0x00008100UL);
    for (i = 0; i < COUNT; ++i) {
        uint8_t value = sms2msx_vdp_read_vram_byte();
        RESULT[10 + i] = value;
        if (value != bank2_expected[i]) ok = 0;
    }

    for (i = 0; i < COUNT; ++i) {
        RESULT[18 + i] = bank0_expected[i];
        RESULT[26 + i] = bank2_expected[i];
    }

    RESULT[0] = 0xA5;
    RESULT[1] = ok ? 0x5A : 0xE1;
    sms2msx_vdp_unblank();

    for (;;) { }
    return 0;
}
