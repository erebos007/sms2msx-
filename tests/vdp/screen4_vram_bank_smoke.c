#include <stdint.h>
#include "../../src/backend/msx2/vdp.h"

/* SCREEN 4 / G3: BIOS mode entry + tile display + 128 KiB VRAM bank isolation. */
#define RESULT ((volatile uint8_t *)0xC000)
#define COUNT 8

static const uint8_t bank0_expected[COUNT] = {
    0x10, 0x11, 0x12, 0x13, 0x14, 0x15, 0x16, 0x17
};
static const uint8_t bank2_expected[COUNT] = {
    0x80, 0x81, 0x82, 0x83, 0x84, 0x85, 0x86, 0x87
};

static void bios_screen4(void)
{
#asm
    ld a,4
    call 005fh              ; CHGMOD: SCREEN 4 / G3
#endasm
}

static void draw_test_pattern(void)
{
    static const uint8_t pattern[8] = {
        0xf0,0x0f,0xf0,0x0f,0xf0,0x0f,0xf0,0x0f
    };
    uint16_t i;
    uint8_t bank;
    /* G3 uses three 8 KiB pattern/color sections for the 24 screen rows. */
    for (bank = 0; bank < 3; ++bank) {
        uint32_t pattern_base = (uint32_t)bank * 0x0800UL;
        uint32_t color_base = 0x2000UL + (uint32_t)bank * 0x0800UL;
        sms2msx_vdp_set_vram_write_address(pattern_base);
        for (i = 0; i < 8; ++i) sms2msx_vdp_write_vram_byte(pattern[i]);
        sms2msx_vdp_set_vram_write_address(color_base);
        for (i = 0; i < 8; ++i) sms2msx_vdp_write_vram_byte(0xf1);
    }
    sms2msx_vdp_set_vram_write_address(0x1800UL);
    for (i = 0; i < 768; ++i) sms2msx_vdp_write_vram_byte(0);
}

static void show_failure_color(void)
{
    uint8_t bank;
    uint8_t i;
    for (bank = 0; bank < 3; ++bank) {
        sms2msx_vdp_set_vram_write_address(0x2000UL + (uint32_t)bank * 0x0800UL);
        for (i = 0; i < 8; ++i) sms2msx_vdp_write_vram_byte(0xf2);
    }
}

int main(void)
{
    uint8_t i;
    uint8_t ok = 1;

    bios_screen4();
    draw_test_pattern();

#asm
    di
#endasm
    /* Same 14-bit offset in VRAM banks 0 and 2. */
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
    if (!ok) show_failure_color();
    sms2msx_vdp_unblank();
#asm
    ei
#endasm

    for (;;) {
#asm
        call 009ch            ; CHSNS
        jr z,screen4_wait
        call 009fh            ; CHGET
        cp 27
        jr nz,screen4_wait
        jp 0000h
screen4_wait:
#endasm
    }
    return 0;
}
