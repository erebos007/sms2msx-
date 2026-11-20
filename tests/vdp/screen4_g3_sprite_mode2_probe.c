#include <stdint.h>
#include "../../src/backend/msx2/vdp.h"
#include "level01_screen4_g3_assets.h"
#include "level01_v9938_palette.h"

#define RESULT ((volatile uint8_t *)0xC000)
#define SPRITE_PATTERN_BASE 0xA000UL
#define SPRITE_COLOR_BASE   0xA800UL
#define SPRITE_ATTR_BASE    0xAA00UL
#ifndef SCREEN4_G3_R23_OFFSET
#define SCREEN4_G3_R23_OFFSET 0
#endif

static const uint8_t sprite_pattern[32] = {
    0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,
    0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,
    0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,
    0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa
};
static const uint8_t sprite_color[16] = {
    0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,
    0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,0x0e
};
static const uint8_t sprite_attributes[8] = {
    79,100,0,0,
    0xd0,0,0,0
};
static void bios_screen4(void) {
#asm
    ld a,4
    call 005fh
#endasm
}
static void upload(uint32_t address,const uint8_t *data,uint16_t length) {
    uint16_t i; sms2msx_vdp_set_vram_write_address(address);
    for(i=0;i<length;++i) sms2msx_vdp_write_vram_byte(data[i]);
}
static uint16_t verify(uint32_t address,const uint8_t *data,uint16_t length) {
    uint16_t i,errors=0; sms2msx_vdp_set_vram_read_address(address);
    for(i=0;i<length;++i) if(sms2msx_vdp_read_vram_byte()!=data[i]) ++errors;
    return errors;
}
static void upload_g3_section(uint32_t pattern_base,uint32_t color_base) {
    upload(pattern_base,level01_g3_patterns,720); upload(color_base,level01_g3_colors,720);
}
int main(void) {
    uint16_t pattern_errors,color_errors,attr_errors;
    bios_screen4(); sms2msx_vdp_blank(); sms2msx_vdp_set_palette(level01_v9938_palette,16);
    sms2msx_vdp_write_register(2,0x20); sms2msx_vdp_write_register(3,0xff); sms2msx_vdp_write_register(4,0x07);
    sms2msx_vdp_write_register(5,0x54); sms2msx_vdp_write_register(6,0x14);
    sms2msx_vdp_write_register(10,0x01); sms2msx_vdp_write_register(11,0x01);
    upload_g3_section(0x2000UL,0x6000UL); upload_g3_section(0x2800UL,0x6800UL);
    upload_g3_section(0x3000UL,0x7000UL); upload_g3_section(0x3800UL,0x7800UL);
    upload(0x8000UL,level01_g3_pnt_32,1024);
    upload(SPRITE_PATTERN_BASE,sprite_pattern,sizeof(sprite_pattern));
    upload(SPRITE_COLOR_BASE,sprite_color,sizeof(sprite_color));
    upload(SPRITE_ATTR_BASE,sprite_attributes,sizeof(sprite_attributes));
    pattern_errors=verify(SPRITE_PATTERN_BASE,sprite_pattern,sizeof(sprite_pattern));
    color_errors=verify(SPRITE_COLOR_BASE,sprite_color,sizeof(sprite_color));
    attr_errors=verify(SPRITE_ATTR_BASE,sprite_attributes,sizeof(sprite_attributes));
    RESULT[0]=0xa5; RESULT[1]=(pattern_errors||color_errors||attr_errors)?0xe1:0x5a;
    RESULT[2]=(uint8_t)pattern_errors; RESULT[3]=(uint8_t)color_errors; RESULT[4]=(uint8_t)attr_errors; RESULT[5]=0x14;
    sms2msx_vdp_write_register(23,SCREEN4_G3_R23_OFFSET); sms2msx_vdp_unblank(); sms2msx_vdp_write_register(1,0xe2);
    for(;;) {
#asm
        halt
#endasm
    }
    return 0;
}
