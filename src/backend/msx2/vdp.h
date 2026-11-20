#ifndef SMS2MSX_VDP_H
#define SMS2MSX_VDP_H

#include <stdint.h>

#define SMS2MSX_VDP_PORT_DATA    0x98
#define SMS2MSX_VDP_PORT_CONTROL 0x99
#define SMS2MSX_VDP_PORT_PALETTE 0x9A
#define SMS2MSX_VDP_PORT_INDIRECT 0x9B

#define SMS2MSX_VDP_MODE_SCREEN5 5

void sms2msx_vdp_write_register(uint8_t reg, uint8_t value);
uint8_t sms2msx_vdp_read_status(uint8_t status_register);
void sms2msx_vdp_set_vram_write_address(uint32_t address);
void sms2msx_vdp_set_vram_read_address(uint32_t address);
void sms2msx_vdp_write_vram_byte(uint8_t value);
uint8_t sms2msx_vdp_read_vram_byte(void);
void sms2msx_vdp_set_screen5(void);
void sms2msx_vdp_set_palette(const uint8_t *palette, uint8_t count);
void sms2msx_vdp_blank(void);
void sms2msx_vdp_unblank(void);

#endif
