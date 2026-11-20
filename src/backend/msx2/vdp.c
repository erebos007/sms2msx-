#include "vdp.h"
#include <arch/z80.h>

void sms2msx_vdp_write_register(uint8_t reg, uint8_t value)
{
    z80_outp(SMS2MSX_VDP_PORT_CONTROL, value);
    z80_outp(SMS2MSX_VDP_PORT_CONTROL, (uint8_t)(0x80 | (reg & 0x3f)));
}

uint8_t sms2msx_vdp_read_status(uint8_t status_register)
{
    uint8_t value;
    sms2msx_vdp_write_register(15, (uint8_t)(status_register & 0x0f));
    value = z80_inp(SMS2MSX_VDP_PORT_CONTROL);
    return value;
}

static void sms2msx_vdp_set_vram_address(uint32_t address, uint8_t read_mode)
{
    uint8_t high = (uint8_t)((address >> 14) & 0x07);
    uint16_t low = (uint16_t)(address & 0x3fff);

    sms2msx_vdp_write_register(14, high);
    z80_outp(SMS2MSX_VDP_PORT_CONTROL, (uint8_t)(low & 0xff));
    z80_outp(SMS2MSX_VDP_PORT_CONTROL,
             (uint8_t)(((low >> 8) & 0x3f) | (read_mode ? 0x00 : 0x40)));
    /* No extra dummy read: the validated openMSX read sequence starts here. */
}

void sms2msx_vdp_set_vram_write_address(uint32_t address)
{
    sms2msx_vdp_set_vram_address(address, 0);
}

void sms2msx_vdp_set_vram_read_address(uint32_t address)
{
    sms2msx_vdp_set_vram_address(address, 1);
}

void sms2msx_vdp_write_vram_byte(uint8_t value)
{
    z80_outp(SMS2MSX_VDP_PORT_DATA, value);
}

uint8_t sms2msx_vdp_read_vram_byte(void)
{
    return z80_inp(SMS2MSX_VDP_PORT_DATA);
}

void sms2msx_vdp_blank(void)
{
    sms2msx_vdp_write_register(1, 0xa0);
}

void sms2msx_vdp_unblank(void)
{
    sms2msx_vdp_write_register(1, 0xe0);
}

void sms2msx_vdp_set_palette(const uint8_t *palette, uint8_t count)
{
    uint8_t i;
    if (count > 16) count = 16;
    for (i = 0; i < count; ++i) {
        sms2msx_vdp_write_register(16, i);
        z80_outp(SMS2MSX_VDP_PORT_PALETTE, palette[(uint16_t)i * 2]);
        z80_outp(SMS2MSX_VDP_PORT_PALETTE, palette[(uint16_t)i * 2 + 1]);
    }
}

void sms2msx_vdp_set_screen5(void)
{
    /*
     * R#8.VR (bit 3) must match the installed DRAM organization.
     * The 128 KiB Sony HB-F1 uses the 64K-organized setting (VR=1).
     * Clearing this bit aliases the tested R#14 banks in openMSX.
     */
    static const uint8_t regs[][2] = {
        {0,0x06}, {1,0xa0}, {2,0x1f}, {3,0xff}, {4,0x03},
        {5,0x76}, {6,0x03}, {7,0x00}, {8,0x08},
        {10,0x00}, {11,0x00}, {12,0x00}, {13,0x00}, {14,0x00}
    };
    uint8_t i;
    uint8_t native_r9;

    /*
     * R#9.LN=1 selects the documented 212-line SCREEN 5 viewport.
     * Preserve NT from the BIOS mirror at FFE8h: 0=60 Hz, 1=50 Hz.
     */
    native_r9 = *(volatile uint8_t *)0xffe8;

    sms2msx_vdp_write_register(1, 0xa0);
    for (i = 0; i < sizeof(regs)/sizeof(regs[0]); ++i)
        sms2msx_vdp_write_register(regs[i][0], regs[i][1]);
    sms2msx_vdp_write_register(9, (uint8_t)(0x80 | (native_r9 & 0x02)));
    sms2msx_vdp_write_register(1, 0xe0);
}
