/* 688 pixel scroll over actual Penguin Land level01 map, with synthetic
 * terrain edits and one deliberately overflowing dirty queue. This is a
 * renderer/VDP test; no claims about authentic SMS breakable tile rules. */
#include <stdint.h>
#include <arch/z80.h>
#include "../../src/backend/msx2/vdp.h"
/* Level data and G3 tiles are immutable ROM bank 3, copied/staged in RAM. */
uint8_t row_buffer[32];
uint8_t banked_world_row;
uint16_t banked_gfx_offset;
uint8_t banked_gfx_kind;
extern void sms_banked_stage_gfx(void) __banked;
extern void sms_banked_copy_world(uint8_t *dst) __banked;
#include "level01_v9938_palette.h"
#include "pnt_frame_scheduler.h"

#define RESULT ((volatile uint8_t *)0xD800)
#define PNT_BASE 0x8000UL
#define MAX_PIXEL 688U

static uint8_t level[PL_WORLD_CELLS];
static pl_world_collision world;
static pl_pnt_dirty_queue changes;
static pl_pnt_frame_scheduler scheduler;
static uint16_t mismatch, frame_count, pixel, pnt_row_count, sat_vr, pnt_vr;
static uint8_t pnt_dirty_count, pnt_recovery_count, edit_events, sat_x;
static uint16_t gfx_mismatch, gfx_first_addr;
static const uint8_t pattern[32]={
  0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,
  0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,
  0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,
  0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa
};
static const uint8_t colors[16]={
  0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,
  0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,0x0e,0x0e
};
static const uint8_t sat[8]={39,100,0,0,0xd0,0,0,0};
static void bios_screen4(void) {
#asm
    ld a,4
    call 005fh
#endasm
}
static void upload(uint32_t addr,const uint8_t *data,uint16_t length) {
    uint16_t i;
    sms2msx_vdp_set_vram_write_address(addr);
    for(i=0;i<length;++i) sms2msx_vdp_write_vram_byte(data[i]);
}
static void upload_one_gfx(uint32_t address,uint8_t which) {
    uint16_t off; uint8_t j;
    banked_gfx_kind=which;
    for(off=0;off<720;off+=16) {
        banked_gfx_offset=off;
        sms_banked_stage_gfx();
#asm
        di
#endasm
        sms2msx_vdp_set_vram_write_address(address+(uint32_t)off);
        for(j=0;j<16;++j) sms2msx_vdp_write_vram_byte(row_buffer[j]);
#asm
        ei
#endasm
    }
}
static void upload_section(uint32_t pat,uint32_t col) {
    upload_one_gfx(pat,0);
    upload_one_gfx(col,1);
}
static void wait_vblank(void) {
    uint8_t status;
#asm
    di
#endasm
    do {status=sms2msx_vdp_read_status(0);} while(!(status&0x80));
#asm
    ei
#endasm
}
static uint8_t changed(uint8_t x,uint8_t y,uint8_t value,uint8_t row) {
    return pl_pnt_dirty_edit(&changes,&world,x,y,value,row)!=PL_PNT_EDIT_INVALID;
}
static void verify_ring(void) {
    uint8_t row,x;
    for(row=86;row<118;++row) {
        sms2msx_vdp_set_vram_read_address(PNT_BASE+(uint32_t)(row&31U)*32U);
        for(x=0;x<32;++x) {
            uint8_t expected=(row<110) ? level[(uint16_t)row*32U+x] : 0;
            if(sms2msx_vdp_read_vram_byte()!=expected) ++mismatch;
        }
    }
}

/* Independently reread all 8 rendered 720-byte G3 sectors after the
 * complete mutable-world/recovery stress run. Stage source outside DI. */
static void verify_g3_graphics(void) {
    uint8_t group,kind,j;
    uint16_t off;
    uint32_t vram;
    gfx_mismatch=0;
    gfx_first_addr=0;
    for(group=0;group<4;++group) for(kind=0;kind<2;++kind) {
        vram=(kind?0x6000UL:0x2000UL)+(uint32_t)group*0x800UL;
        banked_gfx_kind=kind;
        for(off=0;off<720;off+=16) {
            banked_gfx_offset=off;
            sms_banked_stage_gfx();
#asm
            di
#endasm
            sms2msx_vdp_set_vram_read_address(vram+(uint32_t)off);
            for(j=0;j<16;++j) {
                uint8_t got=sms2msx_vdp_read_vram_byte();
                if(got!=row_buffer[j]) {
                    if(!gfx_mismatch) gfx_first_addr=(uint16_t)(vram+off+j);
                    ++gfx_mismatch;
                }
            }
#asm
            ei
#endasm
        }
    }
}

int main(void) {
    uint16_t i;
    uint8_t kind,desired,actor_status;
    for(i=0;i<24;++i) RESULT[i]=0;
    sms_banked_copy_world(level);
    world.world_pnt=level;
    world.solid_ids=0;
    pl_pnt_dirty_reset(&changes);
    pl_pnt_frame_scheduler_init(&scheduler,0);
    bios_screen4();
    sms2msx_vdp_blank();
    sms2msx_vdp_set_palette(level01_v9938_palette,16);
    sms2msx_vdp_write_register(2,0x20);
    sms2msx_vdp_write_register(3,0xff);
    sms2msx_vdp_write_register(4,0x07);
    sms2msx_vdp_write_register(5,0x54);
    sms2msx_vdp_write_register(6,0x14);
    sms2msx_vdp_write_register(10,1);
    sms2msx_vdp_write_register(11,1);
    upload_section(0x2000UL,0x6000UL);
    upload_section(0x2800UL,0x6800UL);
    upload_section(0x3000UL,0x7000UL);
    upload_section(0x3800UL,0x7800UL);
    upload(PNT_BASE,level,1024);
    upload(0xA000UL,pattern,32);
    upload(0xA800UL,colors,16);
    upload(0xAA00UL,sat,8);
    sms2msx_vdp_write_register(23,0);
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
    while(pixel<MAX_PIXEL && frame_count<750) {
        uint16_t next_pixel=pixel;
        ++frame_count;
        if(frame_count==12 && changed(4,10,0x51,scheduler.scroll_row)) ++edit_events;
        if(frame_count==14 && changed(4,10,0x52,scheduler.scroll_row)) ++edit_events;
        if(frame_count==35 && changed(9,77,0x53,scheduler.scroll_row)) ++edit_events;
        if(frame_count==100 && changed(5,30,0x54,scheduler.scroll_row)) ++edit_events;
        if(frame_count==320) {
            uint8_t x;
            for(x=0;x<17;++x)
                if(changed(x,45,(uint8_t)(0x60+x),scheduler.scroll_row)) ++edit_events;
        }
        if(!changes.needs_resync) ++next_pixel;
        desired=(uint8_t)(next_pixel>>3);
        kind=pl_pnt_frame_prepare(&scheduler,&changes,&world,desired);
        if(!scheduler.pending) {++mismatch;break;}
        /* Only the prepared VDP transaction is performed inside VBlank.
         * Sprite coordinates and world edits were computed beforehand. */
        sat_x=(uint8_t)(96U+(frame_count&31U));
        wait_vblank();
#asm
        di
#endasm
        sms2msx_vdp_write_register(23,(uint8_t)next_pixel);
        if(kind!=PL_PNT_TX_NONE) {
            sms2msx_vdp_set_vram_write_address(scheduler.transfer.vram_address);
            if(scheduler.transfer.size==32U)
                z80_otir(scheduler.transfer.bytes,0x98,32);
            else sms2msx_vdp_write_vram_byte(scheduler.transfer.bytes[0]);
        }
        if(sms2msx_vdp_read_status(2)&0x40) ++pnt_vr;
        sms2msx_vdp_set_vram_write_address(0xAA01UL);
        sms2msx_vdp_write_vram_byte(sat_x);
        actor_status=sms2msx_vdp_read_status(2);
        if(actor_status&0x40) ++sat_vr;
        sms2msx_vdp_write_register(15,0);
#asm
        ei
#endasm
        if(!pl_pnt_frame_commit(&scheduler,&changes,&world)) ++mismatch;
        if(kind!=PL_PNT_TX_RECOVERY) pixel=next_pixel;
        if(kind==PL_PNT_TX_ROW) ++pnt_row_count;
        else if(kind==PL_PNT_TX_DIRTY) ++pnt_dirty_count;
        else if(kind==PL_PNT_TX_RECOVERY) ++pnt_recovery_count;
    }
    sms2msx_vdp_blank();
#asm
    di
#endasm
    verify_ring();
    sms2msx_vdp_set_vram_read_address(0xAA01UL);
    if(sms2msx_vdp_read_vram_byte()!=sat_x) ++mismatch;
#asm
    ei
#endasm
    RESULT[0]=0xa5;
    RESULT[1]=mismatch?0xe1:0x5a;
    RESULT[2]=(uint8_t)mismatch;
    RESULT[3]=(uint8_t)(mismatch>>8);
    RESULT[4]=(uint8_t)pixel;
    RESULT[5]=(uint8_t)(pixel>>8);
    RESULT[6]=(uint8_t)frame_count;
    RESULT[7]=(uint8_t)(frame_count>>8);
    RESULT[8]=(uint8_t)pnt_row_count;
    RESULT[9]=pnt_dirty_count;
    RESULT[10]=pnt_recovery_count;
    RESULT[11]=edit_events;
    RESULT[12]=(uint8_t)pnt_vr;
    RESULT[13]=(uint8_t)(pnt_vr>>8);
    RESULT[14]=(uint8_t)sat_vr;
    RESULT[15]=(uint8_t)(sat_vr>>8);
    RESULT[16]=scheduler.scroll_row;
    RESULT[17]=changes.count;
    RESULT[18]=changes.needs_resync;
    RESULT[19]=scheduler.recovery.active;
    RESULT[20]=sat_x;
    RESULT[21]=0xcb;
    RESULT[22]=0;
    RESULT[23]=0;
    verify_g3_graphics();
    RESULT[24]=(uint8_t)gfx_mismatch;
    RESULT[25]=(uint8_t)(gfx_mismatch>>8);
    RESULT[26]=(uint8_t)gfx_first_addr;
    RESULT[27]=(uint8_t)(gfx_first_addr>>8);
    if(gfx_mismatch) RESULT[1]=0xE1;
    RESULT[28]=0x7E; /* audit fully complete; emulator may capture now */
    sms2msx_vdp_write_register(23,(uint8_t)pixel);
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
    for(;;) {
#asm
        halt
#endasm
    }
    return 0;
}
