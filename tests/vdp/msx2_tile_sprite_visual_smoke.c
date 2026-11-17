#include <stdint.h>
#include <arch/z80.h>
#define VDP_DATA 0x98
#define VDP_CTRL 0x99

static void vdp_reg(uint8_t reg, uint8_t value) {
    z80_outp(VDP_CTRL, value);
    z80_outp(VDP_CTRL, (uint8_t)(0x80 | reg));
}
static void vram_write_start(uint16_t address) {
    z80_outp(VDP_CTRL, (uint8_t)address);
    z80_outp(VDP_CTRL, (uint8_t)((address >> 8) | 0x40));
}
static void vram_fill(uint16_t address, uint16_t count, uint8_t value) {
    vram_write_start(address);
    while (count--) z80_outp(VDP_DATA, value);
}
static void vram_write_block(uint16_t address, const uint8_t *data, uint16_t count) {
    vram_write_start(address);
    while (count--) z80_outp(VDP_DATA, *data++);
}
static uint8_t pattern_row(uint8_t pattern, uint8_t row) {
    uint8_t v = (uint8_t)(pattern * 29u + row * 47u);
    uint8_t shift = (uint8_t)((pattern + row) & 7);
    v = (uint8_t)((v << shift) | (v >> ((8 - shift) & 7)));
    if ((pattern & 3) == 0) v ^= (row & 1) ? 0xAA : 0x55;
    if ((pattern & 3) == 1) v ^= (row & 1) ? 0x18 : 0x81;
    return v;
}
static void build_tile_tables(void) {
    uint8_t section, row, color;
    uint16_t pattern;
    uint8_t bytes[8];
    for (section = 0; section < 3; ++section) {
        for (pattern = 0; pattern < 256; ++pattern) {
            for (row = 0; row < 8; ++row)
                bytes[row] = pattern_row((uint8_t)pattern, (uint8_t)(row + section * 3));
            vram_write_block((uint16_t)(section * 0x800u + pattern * 8u), bytes, 8);
            color = (uint8_t)(((1 + (pattern + section * 3) % 14) << 4) |
                              (1 + ((pattern / 13 + section * 5) % 14)));
            vram_fill((uint16_t)(0x2000u + section * 0x800u + pattern * 8u), 8, color);
        }
    }
}
static void build_name_table(void) {
    uint8_t y, x;
    vram_write_start(0x1800);
    for (y = 0; y < 24; ++y)
        for (x = 0; x < 32; ++x)
            z80_outp(VDP_DATA, (uint8_t)((x * 7u + y * 11u + (x ^ y) * 3u) & 0xFF));
}
static void build_sprite_table(void) {
    static const uint8_t patterns[24] = {
        0x18,0x3C,0x7E,0xDB,0xFF,0x24,0x5A,0xA5,
        0x18,0x3C,0x7E,0xFF,0xFF,0x7E,0x3C,0x18,
        0x3C,0x42,0xA5,0x81,0xA5,0x99,0x42,0x3C
    };
    static const uint8_t attrs[16] = {
        79,48,0,0x0E, 95,120,1,0x0B, 111,192,2,0x0D, 0xD0,0,0,0
    };
    vram_write_block(0x3800, patterns, sizeof(patterns));
    vram_write_block(0x1B00, attrs, sizeof(attrs));
}
void main(void) {
#asm
    di
#endasm
    vdp_reg(1, 0xA0);
    vdp_reg(0, 0x02);
    vdp_reg(2, 0x06);
    vdp_reg(3, 0xFF);
    vdp_reg(4, 0x03);
    vdp_reg(5, 0x36);
    vdp_reg(6, 0x07);
    vdp_reg(7, 0x01);
    vram_fill(0x0000, 0x4000, 0x00);
    build_tile_tables();
    build_name_table();
    build_sprite_table();
    vdp_reg(1, 0xE0);
    for (;;) ;
}
