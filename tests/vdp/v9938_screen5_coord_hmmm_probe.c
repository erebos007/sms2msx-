#include <stdint.h>
#include "../../src/backend/msx2/vdp.h"

/*
 * Diagnostic only: SCREEN 5 byte-coordinate mapping and minimal HMMM copies.
 * Result block at C000h:
 *   +00 magic A5h
 *   +01 status 5Ah=PASS, E1h=FAIL
 *   +02..+09 CPU source readback
 *   +0A..+11 HMMM destination readback
 *   +12..+19 expected signatures
 *
 * Historical test evidence exists for openMSX 21.0 / Sony_HB-F1, but this
 * diagnostic must be built and executed again before its result is accepted.
 */

#define RESULT ((volatile uint8_t *)0xC000)
#define TEST_COUNT 8

static const uint16_t test_x[TEST_COUNT] = {
    0, 2, 4, 6, 8, 10, 240, 248
};

static const uint8_t signatures[TEST_COUNT] = {
    0x31, 0x42, 0x53, 0x64, 0x75, 0x86, 0x97, 0xA8
};

static uint8_t vram_read(uint32_t address)
{
    sms2msx_vdp_set_vram_read_address(address);
    return sms2msx_vdp_read_vram_byte();
}

static void vram_write(uint32_t address, uint8_t value)
{
    sms2msx_vdp_set_vram_write_address(address);
    sms2msx_vdp_write_vram_byte(value);
}

static uint8_t wait_command_engine(void)
{
    uint16_t timeout = 0xffff;
    while ((sms2msx_vdp_read_status(2) & 0x01) && --timeout) {
        /* CE=1 while the command engine is executing. */
    }
    return timeout != 0;
}

static uint8_t hmmm_copy_one_byte(uint16_t x)
{
    /* SCREEN 5 page 1 begins at physical VRAM address 08000h.
       Page 0 row 32 begins at 01000h. Coordinates are in dots. */
    sms2msx_vdp_write_register(32, (uint8_t)x);       /* SX low */
    sms2msx_vdp_write_register(33, (uint8_t)(x >> 8));/* SX high */
    sms2msx_vdp_write_register(34, 0x00);             /* SY=256 */
    sms2msx_vdp_write_register(35, 0x01);
    sms2msx_vdp_write_register(36, (uint8_t)x);       /* DX low */
    sms2msx_vdp_write_register(37, (uint8_t)(x >> 8));
    sms2msx_vdp_write_register(38, 0x20);             /* DY=32 */
    sms2msx_vdp_write_register(39, 0x00);
    sms2msx_vdp_write_register(40, 0x02);             /* NX=2 dots = 1 byte */
    sms2msx_vdp_write_register(41, 0x00);
    sms2msx_vdp_write_register(42, 0x01);             /* NY=1 */
    sms2msx_vdp_write_register(43, 0x00);
    sms2msx_vdp_write_register(44, 0x00);             /* CLR */
    sms2msx_vdp_write_register(45, 0x00);             /* DIX=0, DIY=0 */
    sms2msx_vdp_write_register(46, 0xD0);             /* HMMM */
    return wait_command_engine();
}

int main(void)
{
    uint8_t i;
    uint8_t ok = 1;

    /* Keep the BIOS VDP interrupt handler away from R#15/status polling. */
#asm
    di
#endasm
    sms2msx_vdp_set_screen5();
    sms2msx_vdp_blank();

    /* One unique byte at each selected even X on page 1, Y=256. */
    for (i = 0; i < TEST_COUNT; ++i) {
        vram_write(0x8000UL + (test_x[i] >> 1), signatures[i]);
    }

    /* First prove the CPU-side address mapping independently. */
    for (i = 0; i < TEST_COUNT; ++i) {
        uint8_t got = vram_read(0x8000UL + (test_x[i] >> 1));
        RESULT[2 + i] = got;
        RESULT[0x12 + i] = signatures[i];
        if (got != signatures[i]) ok = 0;
    }

    /* Then copy one byte per coordinate using the minimum G4 width. */
    for (i = 0; i < TEST_COUNT; ++i) {
        if (!hmmm_copy_one_byte(test_x[i])) {
            RESULT[0] = 0xA5;
            RESULT[1] = 0xE2; /* command engine timeout */
            for (;;) { }
        }
    }

    /* Destination is page 0, Y=32: byte address 01000h + X/2. */
    for (i = 0; i < TEST_COUNT; ++i) {
        uint8_t got = vram_read(0x1000UL + (test_x[i] >> 1));
        RESULT[0x0A + i] = got;
        if (got != signatures[i]) ok = 0;
    }

    RESULT[0] = 0xA5;
    RESULT[1] = ok ? 0x5A : 0xE1;
    sms2msx_vdp_unblank();

    for (;;) {
        /* Inspect the result block through the openMSX debugger. */
    }
    return 0;
}
