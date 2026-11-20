#include <stdint.h>
#include "../../src/backend/msx2/vdp.h"
#include "level01_screen4_g3_assets.h"
#include "level01_v9938_palette.h"

static void bios_screen4(void)
{
#asm
    ld a,4
    call 005fh              ; CHGMOD: SCREEN 4 / G3
#endasm
}

#ifndef SCREEN4_G3_R23_OFFSET
#define SCREEN4_G3_R23_OFFSET 0
#endif

#define RESULT ((volatile uint8_t *)0xC000)

static uint16_t verify_region(uint32_t address, const unsigned char *expected, uint16_t count)
{
    uint16_t i;
    uint16_t mismatches = 0;
    sms2msx_vdp_set_vram_read_address(address);
    for (i = 0; i < count; ++i)
        if (sms2msx_vdp_read_vram_byte() != expected[i]) ++mismatches;
    return mismatches;
}

static void upload_section(uint32_t pattern_base, uint32_t color_base)
{
    uint16_t i;
    sms2msx_vdp_set_vram_write_address(pattern_base);
    for (i = 0; i < 90U * 8U; ++i)
        sms2msx_vdp_write_vram_byte(level01_g3_patterns[i]);
    sms2msx_vdp_set_vram_write_address(color_base);
    for (i = 0; i < 90U * 8U; ++i)
        sms2msx_vdp_write_vram_byte(level01_g3_colors[i]);
}

int main(void)
{
    uint16_t i;
    uint16_t mismatches = 0;
    bios_screen4();
    sms2msx_vdp_blank();
    sms2msx_vdp_set_palette(level01_v9938_palette, 16);

    /* G3 has three independent 8-row pattern and colour sections. */
    upload_section(0x0000UL, 0x2000UL);
    upload_section(0x0800UL, 0x2800UL);
    upload_section(0x1000UL, 0x3000UL);

    sms2msx_vdp_set_vram_write_address(0x1800UL);
    for (i = 0; i < 768; ++i)
        sms2msx_vdp_write_vram_byte(level01_g3_pnt[i]);

    /* Read back every uploaded table region before exposing the result. */
    mismatches += verify_region(0x0000UL, level01_g3_patterns, 720);
    mismatches += verify_region(0x0800UL, level01_g3_patterns, 720);
    mismatches += verify_region(0x1000UL, level01_g3_patterns, 720);
    mismatches += verify_region(0x2000UL, level01_g3_colors, 720);
    mismatches += verify_region(0x2800UL, level01_g3_colors, 720);
    mismatches += verify_region(0x3000UL, level01_g3_colors, 720);
    mismatches += verify_region(0x1800UL, level01_g3_pnt, 768);
    RESULT[0] = 0xA5;
    RESULT[1] = mismatches ? 0xE1 : 0x5A;
    RESULT[2] = (uint8_t)mismatches;
    RESULT[3] = (uint8_t)(mismatches >> 8);

    sms2msx_vdp_write_register(23, SCREEN4_G3_R23_OFFSET);
    sms2msx_vdp_unblank();
    for (;;) {
#asm
        halt
#endasm
    }
    return 0;
}
