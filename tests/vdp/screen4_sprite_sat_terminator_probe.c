/* Sprite mode-2 SAT raw Y=0xD8 termination versus adjacent coordinates.
 * Full-screen Penguin Land-style R#23 scrolling. No R#19/HUD split.
 */
#include <stdint.h>
#include "../../src/backend/msx2/vdp.h"
#ifndef SAT_FIRST_Y
#define SAT_FIRST_Y 216
#endif
#ifndef SPRITE_SCROLL_R23
#define SPRITE_SCROLL_R23 192
#endif
#define RESULT ((volatile uint8_t *)0xC000)

static void setup_screen4(void) {
#asm
    ld a,4
    call 005fh
#endasm
}
static void upload(uint32_t address,const uint8_t *data,uint16_t n) {
    uint16_t i;
#asm
    di
#endasm
    sms2msx_vdp_set_vram_write_address(address);
    for(i=0;i<n;++i) sms2msx_vdp_write_vram_byte(data[i]);
#asm
    ei
#endasm
}
static const uint8_t sprite_patterns[64] = {
    255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,
    255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,
    255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,
    255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255
};
static const uint8_t sprite_colors[32] = {
    14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,
    15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15,15
};
static const uint8_t sprite_sat[12] = {
    SAT_FIRST_Y,60,0,0,
    95,120,4,0,       /* second sprite: visible at screen Y=160 when R#23=192 */
    216,0,0,0        /* deliberate terminator after the second sprite */
};
static const uint8_t blank[32]={0};
int main(void) {
    uint8_t block;
    RESULT[0]=0;
    setup_screen4();
    sms2msx_vdp_blank();
    sms2msx_vdp_write_register(2,0x20);
    sms2msx_vdp_write_register(3,0xFF);
    sms2msx_vdp_write_register(4,7);
    sms2msx_vdp_write_register(5,0x54);
    sms2msx_vdp_write_register(6,0x14);
    sms2msx_vdp_write_register(10,1);
    sms2msx_vdp_write_register(11,1);
    /* Use a blank background to make the sprite comparison unambiguous. */
    for(block=0;block<32;++block) upload(0x8000UL+(uint32_t)block*32UL,blank,32);
    upload(0xA000UL,sprite_patterns,64);
    upload(0xA800UL,sprite_colors,32);
    upload(0xAA00UL,sprite_sat,12);
    sms2msx_vdp_write_register(23,SPRITE_SCROLL_R23);
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xE2);
    RESULT[0]=0xA5;
    RESULT[1]=0x5A;
    RESULT[2]=SAT_FIRST_Y;
    RESULT[3]=SPRITE_SCROLL_R23;
    for(;;) {
#asm
        halt
#endasm
    }
    return 0;
}
