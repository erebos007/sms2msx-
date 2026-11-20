#include <stdint.h>
#include <arch/z80.h>
#include "../../src/backend/msx2/vdp.h"
#include "pnt_frame_scheduler.h"
#define RESULT ((volatile uint8_t *)0xC000)
static uint8_t tiles[PL_WORLD_CELLS];
static pl_world_collision world;
static pl_pnt_dirty_queue changes;
static pl_pnt_frame_scheduler scheduler;
static uint16_t mismatches;
static uint8_t vr_after_transfer, vr_after_sat;
static uint8_t recovery_count, row_count, dirty_count;
static uint8_t actor_x;
static void bios_screen4(void) {
#asm
    ld a,4
    call 005fh
#endasm
}
static void wait_vblank(void) {
    uint8_t status;
#asm
    di
#endasm
    do { status=sms2msx_vdp_read_status(0); } while (!(status&0x80));
#asm
    ei
#endasm
}
static void setup_vdp(void) {
    uint16_t i;
    bios_screen4();
    sms2msx_vdp_blank();
    sms2msx_vdp_write_register(2,0x20);
    sms2msx_vdp_write_register(3,0xff);
    sms2msx_vdp_write_register(4,0x07);
    sms2msx_vdp_write_register(5,0x54);
    sms2msx_vdp_write_register(6,0x14);
    sms2msx_vdp_write_register(10,1);
    sms2msx_vdp_write_register(11,1);
    sms2msx_vdp_write_register(23,0);
    sms2msx_vdp_set_vram_write_address(0x8000UL);
    for (i=0;i<1024;++i) sms2msx_vdp_write_vram_byte(tiles[i]);
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
}
int main(void) {
    uint16_t i;
    uint8_t frame;
    for(i=0;i<18;++i) RESULT[i]=0;
    for(i=0;i<PL_WORLD_CELLS;++i)
        tiles[i]=(uint8_t)((i*17U+3U)&0xffU);
    world.world_pnt=tiles;
    world.solid_ids=0;
    pl_pnt_dirty_reset(&changes);
    pl_pnt_frame_scheduler_init(&scheduler,0);
    setup_vdp();
    for (frame=0;frame<35;++frame) {
        uint8_t kind,requested;
        if (frame==0) pl_pnt_dirty_edit(&changes,&world,10,10,0xe1,0);
        if (frame==2) pl_pnt_dirty_edit(&changes,&world,5,10,0xe2,1);
        if (frame==3) {
            uint8_t x;
            for (x=0;x<17;++x)
                pl_pnt_dirty_edit(&changes,&world,x,1,(uint8_t)(0x40+x),1);
        }
        requested=(frame==0)?0:(frame<=2)?1:2;
        kind=pl_pnt_frame_prepare(&scheduler,&changes,&world,requested);
        if (!scheduler.pending) { ++mismatches; break; }
        wait_vblank();
#asm
        di
#endasm
        /* Advance hardware scroll before replacing the ring slot. */
        sms2msx_vdp_write_register(23,(uint8_t)(scheduler.transfer.scroll_row<<3));
        if (kind) {
            sms2msx_vdp_set_vram_write_address(scheduler.transfer.vram_address);
            if (scheduler.transfer.size==32)
                z80_otir(scheduler.transfer.bytes,0x98,32);
            else sms2msx_vdp_write_vram_byte(scheduler.transfer.bytes[0]);
        }
        if (sms2msx_vdp_read_status(2)&0x40) ++vr_after_transfer;
        actor_x=(uint8_t)(100+frame);
        sms2msx_vdp_set_vram_write_address(0xAA01UL);
        sms2msx_vdp_write_vram_byte(actor_x);
        if (sms2msx_vdp_read_status(2)&0x40) ++vr_after_sat;
        sms2msx_vdp_write_register(15,0);
#asm
        ei
#endasm
        if (kind==PL_PNT_TX_ROW) ++row_count;
        else if (kind==PL_PNT_TX_DIRTY) ++dirty_count;
        else if (kind==PL_PNT_TX_RECOVERY) ++recovery_count;
        if (!pl_pnt_frame_commit(&scheduler,&changes,&world)) ++mismatches;
    }
    sms2msx_vdp_blank();
#asm
    di
#endasm
    sms2msx_vdp_set_vram_read_address(0x8000UL);
    for (i=0;i<1024;++i) {
        uint16_t world_row=(uint16_t)((i>>5)==0 ? 32U : (i>>5));
        uint8_t expected=tiles[world_row*32U+(i&31U)];
        if (sms2msx_vdp_read_vram_byte()!=expected) ++mismatches;
    }
    sms2msx_vdp_set_vram_read_address(0xAA01UL);
    if(sms2msx_vdp_read_vram_byte()!=134) ++mismatches;
#asm
    ei
#endasm
    RESULT[0]=0xA5;
    RESULT[1]=mismatches ? 0xE1 : 0x5A;
    RESULT[2]=(uint8_t)mismatches;
    RESULT[3]=(uint8_t)(mismatches>>8);
    RESULT[4]=scheduler.scroll_row;
    RESULT[5]=recovery_count;
    RESULT[6]=dirty_count;
    RESULT[7]=row_count;
    RESULT[8]=vr_after_transfer;
    RESULT[9]=vr_after_sat;
    RESULT[10]=changes.count;
    RESULT[11]=changes.needs_resync;
    RESULT[12]=actor_x;
    RESULT[13]=0xC9;
    RESULT[14]=scheduler.recovery.active;
    RESULT[15]=scheduler.pending;
    RESULT[16]=scheduler.recovery.next_row;
    RESULT[17]=0x55;
    sms2msx_vdp_write_register(23,8);
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
    for(;;) {
#asm
       halt
#endasm
    }
    return 0;
}
