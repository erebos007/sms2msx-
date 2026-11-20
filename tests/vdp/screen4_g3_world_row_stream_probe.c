#include <stdint.h>
#include "../../src/backend/msx2/vdp.h"
#include "level01_screen4_g3_assets.h"
#include "level01_v9938_palette.h"

#define RESULT ((volatile uint8_t *)0xC000)
#define PNT_BASE 0x8000UL
#define WORLD_ROWS 110U
#define RING_ROWS 32U
#define ROW_BYTES 32U
#define MAX_SCROLL_ROW 86U
#define TOTAL_SCROLL_PIXELS (MAX_SCROLL_ROW * 8U)

static uint8_t row_buffer[ROW_BYTES];
static const uint8_t actor_pattern[32] = {
    0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,
    0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,
    0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,
    0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa
};
static const uint8_t actor_color[16] = {
    0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,
    0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,0x0e
};
static const uint8_t actor_sat[8] = {39,100,0,0,0xd0,0,0,0};
static uint16_t errors;
static uint32_t first_bad_address=0xffffffffUL;
static uint8_t first_bad_expected=0,first_bad_actual=0,current_scroll_row=0,first_bad_scroll_row=0;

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
    uint16_t i,mismatches=0; sms2msx_vdp_set_vram_read_address(address);
    for(i=0;i<length;++i) {
        uint8_t actual=sms2msx_vdp_read_vram_byte();
        if(actual!=data[i]) {
            if(first_bad_address==0xffffffffUL) {
                first_bad_address=address+i; first_bad_expected=data[i];
                first_bad_actual=actual; first_bad_scroll_row=current_scroll_row;
            }
            ++mismatches;
        }
    }
    return mismatches;
}
static void wait_vblank(void) {
    uint8_t status;
#asm
    di
#endasm
    do { status=sms2msx_vdp_read_status(0); } while(!(status&0x80));
#asm
    ei
#endasm
}
static void upload_g3_section(uint32_t pattern_base,uint32_t color_base) {
    upload(pattern_base,level01_g3_patterns,720); upload(color_base,level01_g3_colors,720);
}
/* At scroll row k, world row k+31 has just moved below the 192-line viewport.
 * Replace its physical ring slot before it re-enters at the bottom. */
static void stream_one_world_row(uint8_t scroll_row) {
    uint16_t world_row=(uint16_t)scroll_row+31U; uint8_t slot=(uint8_t)(world_row&31U),x;
    for(x=0;x<ROW_BYTES;++x)
        row_buffer[x]=(world_row<WORLD_ROWS)?level01_g3_pnt_world[world_row*ROW_BYTES+x]:0;
    upload(PNT_BASE+(uint32_t)slot*ROW_BYTES,row_buffer,ROW_BYTES);
}
static uint16_t verify_final_ring(void) {
    uint16_t mismatches=0; uint8_t world_row;
    for(world_row=MAX_SCROLL_ROW;world_row<MAX_SCROLL_ROW+RING_ROWS;++world_row) {
        uint8_t x,slot=(uint8_t)(world_row&31U);
        for(x=0;x<ROW_BYTES;++x)
            row_buffer[x]=(world_row<WORLD_ROWS)?level01_g3_pnt_world[(uint16_t)world_row*ROW_BYTES+x]:0;
        mismatches+=verify(PNT_BASE+(uint32_t)slot*ROW_BYTES,row_buffer,ROW_BYTES);
    }
    return mismatches;
}
int main(void) {
    uint8_t scroll_row=0; errors=0;
    for(scroll_row=0;scroll_row<13;++scroll_row) RESULT[scroll_row]=0;
    scroll_row=0;
    bios_screen4(); sms2msx_vdp_blank(); sms2msx_vdp_set_palette(level01_v9938_palette,16);
    sms2msx_vdp_write_register(2,0x20); sms2msx_vdp_write_register(3,0xff); sms2msx_vdp_write_register(4,0x07);
    sms2msx_vdp_write_register(5,0x54); sms2msx_vdp_write_register(6,0x14);
    sms2msx_vdp_write_register(10,0x01); sms2msx_vdp_write_register(11,0x01);
    upload_g3_section(0x2000UL,0x6000UL); upload_g3_section(0x2800UL,0x6800UL);
    upload_g3_section(0x3000UL,0x7000UL); upload_g3_section(0x3800UL,0x7800UL);
    upload(PNT_BASE,level01_g3_pnt_32,1024);
    upload(0xA000UL,actor_pattern,sizeof(actor_pattern));
    upload(0xA800UL,actor_color,sizeof(actor_color));
    upload(0xAA00UL,actor_sat,sizeof(actor_sat));
    sms2msx_vdp_write_register(23,0); sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
    {
        uint16_t pixel;
        for(pixel=1;pixel<=TOTAL_SCROLL_PIXELS;++pixel) {
            wait_vblank();
#asm
            di
#endasm
            sms2msx_vdp_write_register(23,(uint8_t)pixel);
            if((pixel&7U)==0) {
                scroll_row=(uint8_t)(pixel>>3); current_scroll_row=scroll_row;
                stream_one_world_row(scroll_row);
            }
#asm
            ei
#endasm
        }
    }
    sms2msx_vdp_blank();
#asm
    di
#endasm
    errors+=verify_final_ring();
    {
        uint8_t final_screen_y=(uint8_t)(40U-(uint8_t)TOTAL_SCROLL_PIXELS);
        row_buffer[0]=39;
        errors+=verify(0xAA00UL,row_buffer,1);
        RESULT[11]=final_screen_y; RESULT[12]=39;
    }
#asm
    ei
#endasm
    RESULT[0]=0xa5; RESULT[1]=errors?0xe1:0x5a;
    RESULT[2]=(uint8_t)errors; RESULT[3]=(uint8_t)(errors>>8);
    RESULT[4]=MAX_SCROLL_ROW; RESULT[5]=(uint8_t)TOTAL_SCROLL_PIXELS;
    RESULT[6]=(uint8_t)first_bad_address; RESULT[7]=(uint8_t)(first_bad_address>>8);
    RESULT[8]=first_bad_expected; RESULT[9]=first_bad_actual; RESULT[10]=first_bad_scroll_row;
    sms2msx_vdp_write_register(23,(uint8_t)TOTAL_SCROLL_PIXELS);
    sms2msx_vdp_unblank(); sms2msx_vdp_write_register(1,0xe2);
    for(;;) {
#asm
        halt
#endasm
    }
    return 0;
}
