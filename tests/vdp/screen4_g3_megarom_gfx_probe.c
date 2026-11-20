/* Direct bank3 Level01 row staging and safe SCREEN4 PNT streaming.
 * Full-screen Penguin Land: no HUD, no R#19 split, synthetic sprite X.
 */
#include <stdint.h>
#include <arch/z80.h>
#include "../../src/backend/msx2/vdp.h"
#define RESULT ((volatile uint8_t*)0xD800)
uint8_t row_buffer[32];
uint8_t banked_world_row;
uint16_t banked_gfx_offset;
uint8_t banked_gfx_kind;
extern void sms_banked_stage_gfx(void) __banked;
#include "level01_v9938_palette.h"
extern void sms_banked_stage_row(void) __banked;
static uint16_t errors, vblank_rows, vblank_sat;
static uint16_t row_count;
static uint16_t gfx_errors;
static uint16_t first_gfx_error_addr;
static uint8_t first_gfx_expected,first_gfx_actual,first_gfx_group;
static uint8_t ring_readback[1024];
static const uint8_t sat[8]={39,100,0,0,0xd0,0,0,0};
static const uint8_t sprite[32]={0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,
 0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,0xaa,0x55,0xaa,0x55,
 0xaa,0x55,0xaa,0x55,0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa};
static void setup_screen4(void){
#asm
 ld a,4
 call 005fh
#endasm
}
static void stage_gfx(uint8_t which,uint16_t offset){
 banked_gfx_kind=which;banked_gfx_offset=offset; sms_banked_stage_gfx();
}
static void upload_gfx(uint32_t dest,uint8_t which){
 uint16_t off;uint8_t j;
 for(off=0;off<720;off+=16){
  stage_gfx(which,off);
  sms2msx_vdp_set_vram_write_address(dest+(uint32_t)off);
  for(j=0;j<16;++j) sms2msx_vdp_write_vram_byte(row_buffer[j]);
 }
}
static void stage_row(uint8_t y){
 banked_world_row=y;
 sms_banked_stage_row();
}
static void wait_vblank(void){
 uint8_t status;
#asm
 di
#endasm
 do {status=sms2msx_vdp_read_status(0);} while(!(status&0x80));
#asm
 ei
#endasm
}
int main(void){
 uint8_t y,x;uint16_t i,pixel; uint8_t actor_x;
 for(i=0;i<16;++i) RESULT[i]=0;
 RESULT[0]=0xA1;
 setup_screen4();
 sms2msx_vdp_blank();
 sms2msx_vdp_set_palette(level01_v9938_palette,16);
 sms2msx_vdp_write_register(2,0x20);
 sms2msx_vdp_write_register(3,0xff);
 sms2msx_vdp_write_register(4,7);
 sms2msx_vdp_write_register(5,0x54);
 sms2msx_vdp_write_register(6,0x14);
 sms2msx_vdp_write_register(10,1);
 sms2msx_vdp_write_register(11,1);
 sms2msx_vdp_write_register(23,0);
 upload_gfx(0x2000UL,0); upload_gfx(0x6000UL,1);
 upload_gfx(0x2800UL,0); upload_gfx(0x6800UL,1);
 upload_gfx(0x3000UL,0); upload_gfx(0x7000UL,1);
 upload_gfx(0x3800UL,0); upload_gfx(0x7800UL,1);
 for(y=0;y<32;++y){
  stage_row(y);
  sms2msx_vdp_set_vram_write_address(0x8000UL+(uint32_t)y*32UL);
  for(x=0;x<32;++x) sms2msx_vdp_write_vram_byte(row_buffer[x]);
 }
 sms2msx_vdp_set_vram_write_address(0xA000UL);
 for(i=0;i<32;++i) sms2msx_vdp_write_vram_byte(sprite[i]);
 sms2msx_vdp_set_vram_write_address(0xAA00UL);
 for(i=0;i<8;++i) sms2msx_vdp_write_vram_byte(sat[i]);
 sms2msx_vdp_unblank();
 sms2msx_vdp_write_register(1,0xe2);
 RESULT[0]=0xA2;
 for(pixel=1;pixel<=688;++pixel){
  y=(uint8_t)(pixel>>3);
  if((pixel&7U)==0U) stage_row((uint8_t)(y+31U));
  wait_vblank();
#asm
 di
#endasm
  sms2msx_vdp_write_register(23,(uint8_t)pixel);
  if((pixel&7U)==0U){
   sms2msx_vdp_set_vram_write_address(0x8000UL+(uint32_t)((y+31U)&31U)*32UL);
   z80_otir(row_buffer,0x98,32);
   ++row_count;
  }
  if(sms2msx_vdp_read_status(2)&0x40) ++vblank_rows;
  actor_x=(uint8_t)(100+(pixel&31U));
  sms2msx_vdp_set_vram_write_address(0xAA01UL);
  sms2msx_vdp_write_vram_byte(actor_x);
  if(sms2msx_vdp_read_status(2)&0x40) ++vblank_sat;
  sms2msx_vdp_write_register(15,0);
#asm
 ei
#endasm
 }
 sms2msx_vdp_blank();
#asm
 di
#endasm
 sms2msx_vdp_set_vram_read_address(0x8000UL);
 for(i=0;i<1024U;++i) ring_readback[i]=sms2msx_vdp_read_vram_byte();
#asm
 ei
#endasm
 for(y=86;y<118;++y){
  stage_row(y);
  for(x=0;x<32;++x)
   if(ring_readback[(uint16_t)(y&31U)*32U+x]!=row_buffer[x]) ++errors;
 }
 /* VRAM graphics readback. Separate bank staging from VDP reads.
  * Verify all four 720-byte pattern/color sections, no bank switch in DI.
  */
 {
  uint8_t group,which,j;uint16_t off;uint32_t addr;
  for(group=0;group<4;++group) for(which=0;which<2;++which) {
   addr=(which?0x6000UL:0x2000UL)+(uint32_t)group*0x800UL;
   for(off=0;off<720;off+=16){
    stage_gfx(which,off);
    sms2msx_vdp_set_vram_read_address(addr+(uint32_t)off);
    for(j=0;j<16;++j) {
     uint8_t got=sms2msx_vdp_read_vram_byte();
     if(got!=row_buffer[j]) {
       if(!gfx_errors) {first_gfx_error_addr=(uint16_t)(addr+off+j); first_gfx_expected=row_buffer[j];first_gfx_actual=got;first_gfx_group=(uint8_t)((group<<1)|which);}
       ++gfx_errors;
     }
    }
   }
  }
 }
 RESULT[0]=0xA5;RESULT[1]=(errors||gfx_errors)?0xE1:0x5A;
 RESULT[2]=(uint8_t)errors;RESULT[3]=(uint8_t)(errors>>8);
 RESULT[4]=(uint8_t)(pixel-1U);RESULT[5]=(uint8_t)((pixel-1U)>>8);
 RESULT[6]=(uint8_t)row_count;
 RESULT[7]=(uint8_t)vblank_rows;RESULT[8]=(uint8_t)(vblank_rows>>8);
 RESULT[9]=(uint8_t)vblank_sat;RESULT[10]=(uint8_t)(vblank_sat>>8);
 RESULT[11]=actor_x;
 RESULT[12]=0xDA;
 RESULT[13]=(uint8_t)gfx_errors;RESULT[14]=(uint8_t)(gfx_errors>>8);
RESULT[15]=0x47;
 RESULT[16]=(uint8_t)first_gfx_error_addr;RESULT[17]=(uint8_t)(first_gfx_error_addr>>8);
 RESULT[18]=first_gfx_expected;RESULT[19]=first_gfx_actual;RESULT[20]=first_gfx_group;
 for(;;){
#asm
 halt
#endasm
 }
 return 0;
}
