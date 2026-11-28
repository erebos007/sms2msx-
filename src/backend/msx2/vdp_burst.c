#include "vdp_burst.h"
#include "vdp.h"

/* Z80 classic-compiler target. C loads these variables before OTIR;
 * no bank switching is permitted while the transaction is in progress.
 * Both functions are intentionally non-reentrant.
 */
static const uint8_t *burst_src;
static uint8_t burst_count;

static void burst_data_port(void)
{
#asm
    ld hl,(_burst_src)
    ld a,(_burst_count)
    ld b,a
    ld c,098h
    otir
#endasm
}

void sms2msx_vdp_upload_ram_prepared(uint32_t address,
                                     const uint8_t *buffer, uint8_t length)
{
    if (!length || !buffer) return;
    burst_src=buffer;
    burst_count=length;
    sms2msx_vdp_set_vram_write_address(address);
    burst_data_port();
}

#ifdef PL_EGG_PLAYABLE
#include <arch/z80.h>
void sms2msx_vdp_upload_page_prepared(uint16_t address,
                                      const uint8_t *buffer, uint8_t length)
{
    burst_src=buffer;
    burst_count=length;
    z80_outp(SMS2MSX_VDP_PORT_CONTROL,(uint8_t)address);
    z80_outp(SMS2MSX_VDP_PORT_CONTROL,(uint8_t)((address>>8)&0x3fU)|0x40U);
    burst_data_port();
}
#endif

void sms2msx_vdp_upload_ram_atomic(uint32_t address,
                                   const uint8_t *buffer, uint8_t length)
{
    if (!length || !buffer) return;
#asm
    di
#endasm
    sms2msx_vdp_upload_ram_prepared(address,buffer,length);
#asm
    ei
#endasm
}

/* Specialized fixed 8-byte row chunk. The caller owns DI/EI; do not use
 * with changing banks or with another VDP transaction in progress.
 * OUTI is 16 T per byte (versus OTIR 21/16 T); benchmark experimentally
 * for V9938 port pacing before enabling in production.
 */
void sms2msx_vdp_upload8_ram_prepared(uint32_t address, const uint8_t *buffer)
{
    if (!buffer) return;
    burst_src=buffer;
    sms2msx_vdp_set_vram_write_address(address);
#asm
    ld hl,(_burst_src)
    ld b,8
    ld c,098h
    outi
    outi
    outi
    outi
    outi
    outi
    outi
    outi
#endasm
}
