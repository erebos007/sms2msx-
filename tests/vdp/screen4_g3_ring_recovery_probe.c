#include <stdint.h>
#include <arch/z80.h>
#include "../../src/backend/msx2/vdp.h"
#include "pnt_ring_recovery.h"
#define RESULT ((volatile uint8_t *)0xC000)
#define PNT_BASE 0x8000UL
static uint8_t world_pnt[PL_WORLD_CELLS];
static pl_world_collision world;
static pl_pnt_dirty_queue queue;
static pl_pnt_ring_recovery recovery;
static pl_pnt_ring_transfer transfer;
static uint16_t errors;
static uint8_t vr_after_row, vr_after_sat, committed, uploads, sat_x;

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
int main(void) {
    uint16_t i;
    uint8_t frame;
    uint8_t count_result;
    for(i=0;i<13;++i) RESULT[i]=0;
    for(i=0;i<PL_WORLD_CELLS;++i)
        world_pnt[i]=(uint8_t)((i*13U+7U)&0xffU);
    world.world_pnt=world_pnt;
    world.solid_ids=0;
    pl_pnt_dirty_reset(&queue);
    pl_pnt_ring_recovery_init(&recovery);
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
    /* Write the previous ring state, then mutate >16 resident tiles. */
    sms2msx_vdp_set_vram_write_address(PNT_BASE);
    for(i=0;i<1024U;++i) sms2msx_vdp_write_vram_byte(world_pnt[i]);
    for(frame=0;frame<17;++frame)
        pl_pnt_dirty_edit(&queue,&world,frame,0,(uint8_t)(0x40+frame),0);
    if(!queue.needs_resync) { RESULT[0]=0xE1; for(;;) {} }
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
    for(frame=0;frame<32;++frame) {
        /* Gameplay and camera are frozen during this bounded 32-frame pass. */
        count_result=pl_pnt_ring_recovery_prepare(&recovery,&queue,&world,0,&transfer);
        if(!count_result) { ++errors; break; }
        wait_vblank();
#asm
        di
#endasm
        sms2msx_vdp_set_vram_write_address(transfer.vram_address);
        z80_otir(transfer.row,0x98,32);
        if(sms2msx_vdp_read_status(2)&0x40) ++vr_after_row;
        sat_x=(uint8_t)(100+frame);
        sms2msx_vdp_set_vram_write_address(0xAA01UL);
        sms2msx_vdp_write_vram_byte(sat_x);
        if(sms2msx_vdp_read_status(2)&0x40) ++vr_after_sat;
        sms2msx_vdp_write_register(15,0);
#asm
        ei
#endasm
        ++uploads;
        if(pl_pnt_ring_recovery_commit(&recovery,&queue,0)) ++committed;
    }
    sms2msx_vdp_blank();
#asm
    di
#endasm
    sms2msx_vdp_set_vram_read_address(PNT_BASE);
    for(i=0;i<1024U;++i) {
        uint16_t src=(uint16_t)((i&31U)*32U+(i>>5));
        /* Because scroll=0, slot order is also world row order. */
        (void)src;
        if(sms2msx_vdp_read_vram_byte()!=world_pnt[i]) ++errors;
    }
    sms2msx_vdp_set_vram_read_address(0xAA01UL);
    if(sms2msx_vdp_read_vram_byte()!=131) ++errors;
#asm
    ei
#endasm
    RESULT[0]=0xA5;
    RESULT[1]=errors ? 0xE1 : 0x5A;
    RESULT[2]=(uint8_t)errors;
    RESULT[3]=(uint8_t)(errors>>8);
    RESULT[4]=uploads;
    RESULT[5]=committed;
    RESULT[6]=queue.needs_resync;
    RESULT[7]=queue.count;
    RESULT[8]=vr_after_row;
    RESULT[9]=vr_after_sat;
    RESULT[10]=sat_x;
    RESULT[11]=recovery.active;
    RESULT[12]=0xC8;
    for(;;) {
#asm
        halt
#endasm
    }
    return 0;
}
