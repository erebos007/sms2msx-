#include <stdio.h>
#include <stdint.h>
#include "../../src/backend/msx2/vdp.h"

static uint8_t probe(uint32_t address, uint8_t value)
{
    uint8_t got;
    sms2msx_vdp_set_vram_write_address(address);
    sms2msx_vdp_write_vram_byte(value);
    sms2msx_vdp_set_vram_read_address(address);
    got = sms2msx_vdp_read_vram_byte();
    return got;
}

volatile uint8_t * const result = (volatile uint8_t *)0xC000;

int main(void)
{
    uint8_t ok = 1;
    sms2msx_vdp_set_screen5();

    if (probe(0x00000UL, 0x12) != 0x12) ok = 0;
    if (probe(0x04000UL, 0x34) != 0x34) ok = 0;
    if (probe(0x08000UL, 0x56) != 0x56) ok = 0;
    if (probe(0x1ffffUL, 0x78) != 0x78) ok = 0;

    *result = ok ? 0xA5 : 0x5A;
    * (volatile uint8_t *)0xC001 = 0x36;
    sms2msx_vdp_unblank();
    printf("V9938 VRAM probe: %s\n", ok ? "PASS" : "FAIL");
    for (;;) { }
    return 0;
}
