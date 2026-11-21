#include <stdint.h>
#include "../../src/backend/msx2/vdp.h"
/* Bank3 resources are copied to RAM before any VBlank-critical transfer. */
uint8_t row_buffer[32];
uint8_t banked_gfx_kind;
uint16_t banked_gfx_offset;
extern void sms_banked_stage_gfx(void) __banked;
extern void sms_banked_copy_world(uint8_t *dst) __banked;
static uint8_t level_world[3520];
#include "level01_v9938_palette.h"
#include "../../src/backend/msx2/sprite_sat_writer.h"
#include "../../src/backend/msx2/vdp_burst.h"
/* Select a framework capability at compile time for this benchmark. */
#ifdef SMS2MSX_BENCH_OUTI8
#define SMS2MSX_VDP_TRANSFER8_STRATEGY 1
#endif
#include "../../src/backend/msx2/vdp_transfer_policy.h"

/* Benchmark-only synthetic CPU reserve INSIDE the DI VDP phase.
 * It is not an emulation of PSG writes or an ISR, only an explicit
 * sensitivity test against reduced VBlank CPU time.  DJNZ=13T when
 * taken, 8T on exit; add a NOP=4T in every iteration.
 * For N>0: 17*N-5 T-states, excluding LD B,N (7T).
 */
#ifndef SMS2MSX_BENCH_PAD_ITER
#define SMS2MSX_BENCH_PAD_ITER 0
#endif
#if SMS2MSX_BENCH_PAD_ITER < 0 || SMS2MSX_BENCH_PAD_ITER > 255
#error Padding iterations must be between 0 and 255
#endif
#define RESULT ((volatile uint8_t *)0xC000)
#define PNT_BASE 0x8000UL
#define WORLD_ROWS 110U
#define RING_ROWS 32U
#define RING_ROW_BYTES 32U
#define MAX_SCROLL_ROW 86U
#define TOTAL_SCROLL_PIXELS (MAX_SCROLL_ROW * 8U)


static uint8_t sat_shadow[SMS2MSX_SAT_BYTES];
static uint8_t color_shadow[48];
static uint16_t packed_indices[SMS2MSX_SAT_MAX_SPRITES];
static sms2msx_sat_actor actors[3];
static sms2msx_sat_pack_result packed;
static uint16_t dropped_d8, good_frames, line_overrun, color_updates;
static uint8_t prev_count=255, prev_indices[3]={255,255,255};
static uint8_t color_first, color_length;
static const uint8_t actor_palettes[3]={0x0e,0x0f,0x06};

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
#asm
    di
#endasm
    sms2msx_vdp_set_vram_write_address(address);
    for (i=0; i<length; ++i) sms2msx_vdp_write_vram_byte(data[i]);
#asm
    ei
#endasm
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

static void upload_banked_gfx(uint32_t base, uint8_t kind)
{
    uint16_t off;
    banked_gfx_kind=kind;
    for(off=0;off<720;off+=16) {
        banked_gfx_offset=off;
        sms_banked_stage_gfx(); /* mapper switch OUTSIDE critical section */
        sms2msx_vdp_upload_ram_atomic(base+(uint32_t)off,row_buffer,16);
    }
}
static void upload_g3_section(uint32_t pattern_base, uint32_t color_base)
{
    upload_banked_gfx(pattern_base,0);
    upload_banked_gfx(color_base,1);
}

/* After scrolling by k tile rows, world row k+31 is below the viewport.
 * Its physical ring slot is safe to replace before it enters the viewport. */

static void prepare_stream_row(uint8_t scroll_row)
{
    uint16_t world_row=(uint16_t)scroll_row+31U;
    uint8_t x;
    for(x=0; x<32;++x)
        row_buffer[x]=(world_row < WORLD_ROWS)
            ? level_world[world_row*32U+x] : 0;
}
static void upload_stream_chunk(uint8_t scroll_row,uint8_t chunk)
{
    uint16_t world_row=(uint16_t)scroll_row+31U;
    uint8_t offset=(uint8_t)(chunk*8U);
    uint8_t slot=(uint8_t)(world_row&31U);
    sms2msx_vdp_upload_fixed8_prepared(PNT_BASE+(uint32_t)slot*32U+offset,row_buffer+offset);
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
                ? level_world[(uint16_t)world_row*RING_ROW_BYTES+x] : 0;
        mismatches += verify(PNT_BASE+(uint32_t)slot*RING_ROW_BYTES,row_buffer,RING_ROW_BYTES);
    }
    return mismatches;
}

/* All frame transactions use the shared OTIR RAM-to-VDP primitive.
 * Precomputed world/sprite/color buffers are stable before entering DI. */
static void prepare_actors(uint16_t scroll)
{
    uint8_t i,j;
    uint16_t y;
    for (i=0;i<3;++i) {
        y=scroll+(uint16_t)(64U+(uint16_t)i*32U);
        actors[i].world_y=y;
        actors[i].screen_x=(uint8_t)(50U+(uint16_t)i*62U+((scroll>>3)&15U));
        actors[i].pattern=0;
        actors[i].attribute=0;
        actors[i].enabled=1;
    }
    for(i=0;i<3;++i) packed_indices[i]=255;
    sms2msx_sat_pack_fullscreen(actors,3,scroll,sat_shadow,packed_indices,&packed);
    dropped_d8+=packed.forbidden_y;
    color_first=255;
    color_length=0;
    for(i=0;i<packed.written;++i) {
        if(packed_indices[i]!=prev_indices[i] && color_first==255) color_first=i;
        prev_indices[i]=(uint8_t)packed_indices[i];
        for(j=0;j<16;++j) color_shadow[(uint16_t)i*16U+j]=actor_palettes[packed_indices[i]];
    }
    for(i=packed.written;i<3;++i) prev_indices[i]=255;
    prev_count=packed.written;
    if(color_first!=255) {
        color_length=(uint8_t)((packed.written-color_first)*16u);
        ++color_updates;
    }
}

int main(void)
{
    uint16_t pixel;
    uint8_t scroll_row=0, i;
    uint16_t ring_errors, sat_errors=0, color_errors=0;
    for(i=0;i<24;++i) RESULT[i]=0;
    sms_banked_copy_world(level_world); /* staged from bank 3 before display */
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
    upload_g3_section(0x2000UL,0x6000UL);
    upload_g3_section(0x2800UL,0x6800UL);
    upload_g3_section(0x3000UL,0x7000UL);
    upload_g3_section(0x3800UL,0x7800UL);
    upload(PNT_BASE,level_world,1024);
    upload(0xA000UL,actor_pattern,sizeof(actor_pattern));
    prepare_actors(0);
    sms2msx_vdp_upload_ram_atomic(0xA800UL,color_shadow,(uint8_t)(packed.written*16u));
    sms2msx_vdp_upload_ram_atomic(0xAA00UL,sat_shadow,16);
    sms2msx_vdp_write_register(23,0);
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
    for(pixel=1;pixel<=TOTAL_SCROLL_PIXELS+3U;++pixel) {
        uint16_t scroll=(pixel>TOTAL_SCROLL_PIXELS)?TOTAL_SCROLL_PIXELS:pixel;
        uint8_t n,phase=(uint8_t)(pixel&7U);
        prepare_actors(scroll);
        n=packed.written;
        /* Stage new PNT row in RAM BEFORE VBlank; write four 8-byte pieces
         * across frames (k*8)..(k*8+3). Slot is >30 rows ahead of viewport.
         * Three extra frames finish the last replacement after pixel 688. */
        if(phase==0 && pixel<=TOTAL_SCROLL_PIXELS) {
            scroll_row=(uint8_t)(pixel>>3);
            current_scroll_row=scroll_row;
            prepare_stream_row(scroll_row);
        }
        wait_vblank();
        {
            uint8_t vstatus;
#asm
            di
#endasm
            sms2msx_vdp_write_register(23,(uint8_t)scroll);
            if(scroll_row && phase<4U) upload_stream_chunk(scroll_row,phase);
            sms2msx_vdp_upload_ram_prepared(0xAA00UL,sat_shadow,(uint8_t)((n<3 ? n+1 : n)*4));
            if(color_length) {
                sms2msx_vdp_upload_ram_prepared(0xA800UL+(uint32_t)color_first*16U,
                                     color_shadow+(uint16_t)color_first*16U,color_length);
            }
#if SMS2MSX_BENCH_PAD_ITER > 0
#asm
            ld b,SMS2MSX_BENCH_PAD_ITER
bench_pad_loop:
            nop
            djnz bench_pad_loop
#endasm
#endif
            vstatus=sms2msx_vdp_read_status(2);
            sms2msx_vdp_write_register(15,0);
#asm
            ei
#endasm
            if(vstatus&0x40u) ++good_frames;
            else ++line_overrun;
        }
    }
    sms2msx_vdp_blank();
#asm
    di
#endasm
    ring_errors=verify_final_ring();
    /* Final SAT and colors readback: test-side verification only. */
    for(i=0;i<12;++i) {
        uint8_t v;
        sms2msx_vdp_set_vram_read_address(0xAA00UL+(uint32_t)i);
        v=sms2msx_vdp_read_vram_byte();
        if(v!=sat_shadow[i]) ++sat_errors;
    }
    for(i=0;i<48;++i) {
        uint8_t v;
        sms2msx_vdp_set_vram_read_address(0xA800UL+(uint32_t)i);
        v=sms2msx_vdp_read_vram_byte();
        if(v!=color_shadow[i]) ++color_errors;
    }
#asm
    ei
#endasm
    RESULT[0]=0xa5;
    RESULT[1]=(ring_errors || sat_errors || color_errors) ? 0xe1 : 0x5a;
    RESULT[2]=(uint8_t)ring_errors;
    RESULT[3]=(uint8_t)(ring_errors>>8);
    RESULT[4]=(uint8_t)sat_errors;
    RESULT[5]=(uint8_t)color_errors;
    RESULT[6]=(uint8_t)dropped_d8;
    RESULT[7]=(uint8_t)(dropped_d8>>8);
    RESULT[8]=(uint8_t)good_frames;
    RESULT[9]=(uint8_t)(good_frames>>8);
    RESULT[10]=(uint8_t)line_overrun;
    RESULT[11]=(uint8_t)(line_overrun>>8);
    RESULT[12]=(uint8_t)color_updates;
    RESULT[13]=(uint8_t)(color_updates>>8);
    RESULT[14]=packed.written;
    RESULT[15]=sat_shadow[0];
    RESULT[16]=sat_shadow[4];
    RESULT[17]=sat_shadow[8];
    RESULT[18]=86;
    RESULT[19]=(uint8_t)TOTAL_SCROLL_PIXELS;
    sms2msx_vdp_write_register(23,(uint8_t)TOTAL_SCROLL_PIXELS);
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
    for(;;) {
#asm
        halt
#endasm
    }
    return 0;
}
