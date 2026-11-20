#include <stdint.h>
#include <arch/z80.h>
#include "../../src/backend/msx2/vdp.h"
#include "level01_screen4_g3_assets.h"
#include "level01_v9938_palette.h"
#include "world_collision.h"
#include "pnt_dirty_queue.h"

#define RESULT ((volatile uint8_t *)0xC000)
#define PNT_BASE 0x8000UL
#define WORLD_ROWS 110U
#define RING_ROWS 32U
#define RING_ROW_BYTES 32U
#define MAX_SCROLL_ROW 86U
#define TOTAL_SCROLL_PIXELS (MAX_SCROLL_ROW * 8U)

static uint8_t row_buffer[RING_ROW_BYTES];
static uint8_t mutable_world[PL_WORLD_CELLS];
static pl_world_collision game_world;
static pl_pnt_dirty_queue dirty;
static uint8_t dirty_uploaded, edit_events, after_dirty_vr;
static uint8_t staged_valid, staged_value;
static uint16_t staged_address;
static void stage_dirty_vram(uint16_t address, uint8_t value, void *ctx)
{
    (void)ctx;
    staged_valid=1;
    staged_address=address;
    staged_value=value;
}
static void write_dirty_vram(uint16_t address, uint8_t value, void *ctx)
{
    (void)ctx;
    sms2msx_vdp_set_vram_write_address(address);
    sms2msx_vdp_write_vram_byte(value);
}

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
/* VR=bit 6 of S#2. Counts are over 688 active frames. */
static uint16_t vr_start=0, vr_after_r23=0, vr_after_sat=0;
static uint16_t vr_after_row=0, row_checks=0;
static uint8_t actor_x;
static uint32_t first_bad_address=0xffffffffUL;
static uint8_t first_bad_expected=0, first_bad_actual=0;
static uint8_t current_scroll_row=0, first_bad_scroll_row=0;

static void bios_screen4(void)
{
#asm
    ld a,4
    call 005fh
#endasm
}
static void upload(uint32_t address, const uint8_t *data, uint16_t length)
{
    uint16_t i;
    sms2msx_vdp_set_vram_write_address(address);
    for (i=0; i<length; ++i) sms2msx_vdp_write_vram_byte(data[i]);
}
static uint16_t verify(uint32_t address, const uint8_t *data, uint16_t length)
{
    uint16_t i, mismatches=0;
    sms2msx_vdp_set_vram_read_address(address);
    for (i=0; i<length; ++i) {
        uint8_t actual=sms2msx_vdp_read_vram_byte();
        if (actual!=data[i]) {
            if (first_bad_address==0xffffffffUL) {
                first_bad_address=address+i;
                first_bad_expected=data[i];
                first_bad_actual=actual;
                first_bad_scroll_row=current_scroll_row;
            }
            ++mismatches;
        }
    }
    return mismatches;
}
static void wait_vblank(void)
{
    uint8_t status;
#asm
    di
#endasm
    do { status=sms2msx_vdp_read_status(0); } while (!(status & 0x80));
#asm
    ei
#endasm
}
static void upload_g3_section(uint32_t pattern_base, uint32_t color_base)
{
    upload(pattern_base, level01_g3_patterns, 720);
    upload(color_base, level01_g3_colors, 720);
}
/* Preparation is scheduled before wait_vblank, never inside the critical
 * upload window. The ring slot is not modified until after R#23 advances. */
static uint8_t prepared_slot;
static void prepare_world_row(uint8_t scroll_row)
{
    uint16_t world_row=(uint16_t)scroll_row+31U;
    uint8_t x;
    prepared_slot=(uint8_t)(world_row & 31U);
    for (x=0; x<RING_ROW_BYTES; ++x)
        row_buffer[x]=(world_row < WORLD_ROWS)
            ? mutable_world[world_row*RING_ROW_BYTES+x] : 0;
}
static void upload_prepared_world_row(void)
{
    sms2msx_vdp_set_vram_write_address(PNT_BASE+(uint32_t)prepared_slot*RING_ROW_BYTES);
    z80_otir(row_buffer,0x98,32);
}
static uint16_t verify_final_ring(void)
{
    uint16_t mismatches=0;
    uint8_t world_row;
    for (world_row=MAX_SCROLL_ROW; world_row<MAX_SCROLL_ROW+RING_ROWS; ++world_row) {
        uint8_t x;
        uint8_t slot=(uint8_t)(world_row & 31U);
        for (x=0; x<RING_ROW_BYTES; ++x)
            row_buffer[x]=(world_row < WORLD_ROWS)
                ? mutable_world[(uint16_t)world_row*RING_ROW_BYTES+x] : 0;
        mismatches += verify(PNT_BASE+(uint32_t)slot*RING_ROW_BYTES,row_buffer,RING_ROW_BYTES);
    }
    return mismatches;
}
int main(void)
{
    uint8_t scroll_row=0;
    errors=0;
    for (scroll_row=0; scroll_row<29; ++scroll_row) RESULT[scroll_row]=0;
    {
        uint16_t i;
        for (i=0;i<PL_WORLD_CELLS;++i)
            mutable_world[i]=level01_g3_pnt_world[i];
    }
    game_world.world_pnt=mutable_world;
    game_world.solid_ids=0;
    pl_pnt_dirty_reset(&dirty);
    scroll_row=0;
    bios_screen4();
    sms2msx_vdp_blank();
    sms2msx_vdp_set_palette(level01_v9938_palette,16);
    sms2msx_vdp_write_register(2,0x20);
    sms2msx_vdp_write_register(3,0xff);
    sms2msx_vdp_write_register(4,0x07);
    sms2msx_vdp_write_register(5,0x54);
    sms2msx_vdp_write_register(6,0x14);
    sms2msx_vdp_write_register(10,0x01);
    sms2msx_vdp_write_register(11,0x01);
    upload_g3_section(0x2000UL,0x6000UL);
    upload_g3_section(0x2800UL,0x6800UL);
    upload_g3_section(0x3000UL,0x7000UL);
    upload_g3_section(0x3800UL,0x7800UL);
    upload(PNT_BASE,level01_g3_pnt_32,1024);
    upload(0xA000UL,actor_pattern,sizeof(actor_pattern));
    upload(0xA800UL,actor_color,sizeof(actor_color));
    upload(0xAA00UL,actor_sat,sizeof(actor_sat));
    sms2msx_vdp_write_register(23,0);
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
    {
        uint16_t pixel;
        for (pixel=1; pixel<=TOTAL_SCROLL_PIXELS; ++pixel) {
            /* Frame 8 modifies incoming row 32; frame 9 modifies not-yet
             * resident row 33; frame 12 modifies remote world row 109.
             * Frame 680 queues a resident tile in world row 100. */
            if (pixel==8) {
                uint8_t status=pl_pnt_dirty_edit(&dirty,&game_world,1,32,0x42,0);
                if (status==PL_PNT_EDIT_NONRESIDENT) ++edit_events;
            }
            if (pixel==9) {
                uint8_t status=pl_pnt_dirty_edit(&dirty,&game_world,2,33,0x43,1);
                if (status==PL_PNT_EDIT_NONRESIDENT) ++edit_events;
            }
            if (pixel==12) {
                uint8_t status=pl_pnt_dirty_edit(&dirty,&game_world,5,109,0x44,1);
                if (status==PL_PNT_EDIT_NONRESIDENT) ++edit_events;
            }
            if (pixel==680) {
                uint8_t status=pl_pnt_dirty_edit(&dirty,&game_world,3,100,0x45,84);
                if (status==PL_PNT_EDIT_QUEUED) ++edit_events;
            }
            if ((pixel & 7U)==0) prepare_world_row((uint8_t)(pixel>>3));
            /* Resolve/coalesce outside VBlank. The frame's only optional
             * additional VDP work is a precomputed single-byte upload.
             * Row-replacement frames have zero dirty-write allowance. */
            staged_valid=0;
            dirty_uploaded += pl_pnt_dirty_flush(&dirty,&game_world,
                (uint8_t)(pixel>>3),
                (pixel&7U)==0 ? (uint16_t)(pixel>>3)+31U : PL_PNT_NO_REPLACED_ROW,
                (pixel&7U)==0 ? 0 : 1,stage_dirty_vram,0);
            wait_vblank();
#asm
            di
#endasm
            if (sms2msx_vdp_read_status(2)&0x40) ++vr_start;
            sms2msx_vdp_write_register(23,(uint8_t)pixel);
            if (sms2msx_vdp_read_status(2)&0x40) ++vr_after_r23;
            if ((pixel & 7U)==0) {
                scroll_row=(uint8_t)(pixel >> 3);
                current_scroll_row=scroll_row;
                upload_prepared_world_row();
                ++row_checks;
                if (sms2msx_vdp_read_status(2)&0x40) ++vr_after_row;
            }
            if (staged_valid) write_dirty_vram(staged_address,staged_value,0);
            if ((pixel==681) && (sms2msx_vdp_read_status(2)&0x40)) ++after_dirty_vr;
            actor_x=(uint8_t)(96U+(pixel&31U));
            upload(0xAA01UL,&actor_x,1);
            if (sms2msx_vdp_read_status(2)&0x40) ++vr_after_sat;
            /* BIOS interrupt handler expects S#0 to remain selected. */
            sms2msx_vdp_write_register(15,0);
#asm
            ei
#endasm
        }
    }
    sms2msx_vdp_blank();
#asm
    di
#endasm
    errors += verify_final_ring();
    {
        uint8_t final_screen_y=(uint8_t)(40U-(uint8_t)TOTAL_SCROLL_PIXELS);
        row_buffer[0]=39;
        errors += verify(0xAA00UL,row_buffer,1);
        RESULT[11]=final_screen_y;
        RESULT[12]=39;
        row_buffer[0]=actor_x;
        errors += verify(0xAA01UL,row_buffer,1);
    }
#asm
    ei
#endasm
    RESULT[13]=(uint8_t)vr_start;
    RESULT[14]=(uint8_t)(vr_start>>8);
    RESULT[15]=(uint8_t)vr_after_r23;
    RESULT[16]=(uint8_t)(vr_after_r23>>8);
    RESULT[17]=(uint8_t)vr_after_row;
    RESULT[18]=(uint8_t)(vr_after_row>>8);
    RESULT[19]=(uint8_t)row_checks;
    RESULT[20]=(uint8_t)vr_after_sat;
    RESULT[21]=(uint8_t)(vr_after_sat>>8);
    RESULT[22]=actor_x;
    RESULT[23]=0xC7;
    RESULT[24]=dirty_uploaded;
    RESULT[25]=edit_events;
    RESULT[26]=dirty.count;
    RESULT[27]=dirty.needs_resync;
    RESULT[28]=after_dirty_vr;
    RESULT[0]=0xa5;
    RESULT[1]=errors ? 0xe1 : 0x5a;
    RESULT[2]=(uint8_t)errors;
    RESULT[3]=(uint8_t)(errors>>8);
    RESULT[4]=MAX_SCROLL_ROW;
    RESULT[5]=(uint8_t)TOTAL_SCROLL_PIXELS;
    RESULT[6]=(uint8_t)first_bad_address;
    RESULT[7]=(uint8_t)(first_bad_address>>8);
    RESULT[8]=first_bad_expected;
    RESULT[9]=first_bad_actual;
    RESULT[10]=first_bad_scroll_row;
    sms2msx_vdp_write_register(23,(uint8_t)TOTAL_SCROLL_PIXELS);
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
    for (;;) {
#asm
        halt
#endasm
    }
    return 0;
}
