#include <stdint.h>
#include "../../src/backend/msx2/vdp.h"

#define RESULT ((volatile uint8_t *)0xC000)
#define H_KEYI ((volatile uint8_t *)0xFD9A)
#define H_TIMI ((volatile uint8_t *)0xFD9F)
#define RG0SAV (*(volatile uint8_t *)0xF3DF)

static volatile uint16_t keyi_count;
static volatile uint16_t fh_count;
static volatile uint16_t timi_count;
static volatile uint8_t scroll_offset;

void r19_keyi_hook(void) __naked
{
#asm
    push af
    push bc
    push hl
    ld hl,(_keyi_count)
    inc hl
    ld (_keyi_count),hl
    ld (0xC001),hl

    ; Select S#1 and sample FH. Reading S#1 acknowledges the line flag.
    ld a,1
    out (0x99),a
    ld a,0x8f
    out (0x99),a
    in a,(0x99)
    and 1
    jr z,r19_no_fh
    ld hl,(_fh_count)
    inc hl
    ld (_fh_count),hl
    ld (0xC003),hl

    ; Fixed HUD: after line 24, apply the current playfield scroll offset.
    ld a,(_scroll_offset)
    out (0x99),a
    ld a,0x97
    out (0x99),a

    ; One FH per frame: disable IE1 until the next VBlank hook.
    ld a,(0xF3DF)
    and 0xef
    ld (0xF3DF),a
    out (0x99),a
    ld a,0x80
    out (0x99),a
    ld a,1
    ld (0xC007),a
r19_no_fh:
    ; C-BIOS reads S#0 immediately after H.KEYI returns.
    xor a
    out (0x99),a
    ld a,0x8f
    out (0x99),a
    pop hl
    pop bc
    pop af
    ret
#endasm
}

void r19_timi_hook(void) __naked
{
#asm
    push af
    push bc
    push hl
    ld hl,(_timi_count)
    inc hl
    ld (_timi_count),hl
    ld (0xC005),hl

    ; Advance playfield by one pixel/frame, then restore HUD origin.
    ld a,(_scroll_offset)
    inc a
    ld (_scroll_offset),a
    ld (0xC008),a
    ; VBlank: restore the HUD origin and arm the next split at line 24.
    xor a
    out (0x99),a
    ld a,0x97
    out (0x99),a
    ld a,24
    out (0x99),a
    ld a,0x93
    out (0x99),a
    ld a,(0xF3DF)
    or 0x10
    ld (0xF3DF),a
    out (0x99),a
    ld a,0x80
    out (0x99),a
    xor a
    ld (0xC007),a
    pop hl
    pop bc
    pop af
    ret
#endasm
}

static void install_hook(volatile uint8_t *slot, void (*handler)(void))
{
    uint16_t address = (uint16_t)handler;
    slot[0] = 0xC3;
    slot[1] = (uint8_t)address;
    slot[2] = (uint8_t)(address >> 8);
}

static void build_raster(void)
{
    uint16_t pattern;
    uint8_t line, row, col;
    sms2msx_vdp_write_register(2, 0x10);
    sms2msx_vdp_write_register(3, 0xFF);
    sms2msx_vdp_write_register(4, 0x03);
    sms2msx_vdp_write_register(8, 0x0A);
    sms2msx_vdp_write_register(10, 0x00);
    for (pattern = 0; pattern < 1024; ++pattern) {
        sms2msx_vdp_set_vram_write_address((uint32_t)pattern * 8);
        for (line = 0; line < 8; ++line) sms2msx_vdp_write_vram_byte(0xFF);
        sms2msx_vdp_set_vram_write_address(0x2000UL + (uint32_t)pattern * 8);
        for (line = 0; line < 8; ++line)
            sms2msx_vdp_write_vram_byte((uint8_t)(((((pattern & 0xFF) >> 3) % 15 + 1) << 4) | 1));
    }
    sms2msx_vdp_set_vram_write_address(0x4000UL);
    for (row = 0; row < 32; ++row)
        for (col = 0; col < 32; ++col)
            sms2msx_vdp_write_vram_byte((uint8_t)(row * 8));
}

int main(void)
{
    uint8_t r0;
#asm
    di
    ld a,4
    call 0x005f
#endasm
    sms2msx_vdp_blank();
    build_raster();
    keyi_count = 0;
    fh_count = 0;
    timi_count = 0;
    scroll_offset = 40;
    install_hook(H_KEYI, r19_keyi_hook);
    install_hook(H_TIMI, r19_timi_hook);

    /* HUD is 24 lines: start with R#23=0, arm R#19=24. */
    sms2msx_vdp_write_register(23, 0);
    sms2msx_vdp_write_register(19, 24);
    r0 = RG0SAV;
    /* Let the first H.TIMI establish the frame origin and arm IE1. */
    sms2msx_vdp_write_register(0, (uint8_t)(r0 & 0xEF));
    sms2msx_vdp_unblank();
#asm
    ei
#endasm

    RESULT[0] = 0xA5;
    RESULT[1] = 0;
    RESULT[2] = 0;
    RESULT[3] = 0;
    RESULT[4] = 0;
    while (timi_count < 220) { }
    RESULT[1] = (uint8_t)keyi_count;
    RESULT[2] = (uint8_t)(keyi_count >> 8);
    RESULT[3] = (uint8_t)fh_count;
    RESULT[4] = (uint8_t)(fh_count >> 8);
    RESULT[5] = (uint8_t)timi_count;
    RESULT[6] = (uint8_t)(timi_count >> 8);
    RESULT[8] = scroll_offset;
    for (;;) { }
}
