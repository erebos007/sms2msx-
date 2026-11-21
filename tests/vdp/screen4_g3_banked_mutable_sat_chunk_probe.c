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
/* SCREEN4/G3 uses OUTI×8 by default; test runner can override with
 * -DSMS2MSX_VDP_TRANSFER8_STRATEGY=0 for the OTIR reference. */
#include "../../src/backend/msx2/screen4_g3_transfer_policy.h"
#define PL_MUTABLE_BANKED 1
#include "pnt_frame_scheduler.h"
#include "pnt_chunk_upload.h"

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
#define RESULT ((volatile uint8_t *)0xD800)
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
static uint8_t prev_indices[3]={255,255,255};
static uint8_t color_first, color_length;
static const uint8_t actor_palettes[3]={0x0e,0x0f,0x06};

static const uint8_t actor_pattern[32] = {
    0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,
    0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,
    0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,
    0x55,0xaa,0x55,0xaa,0x55,0xaa,0x55,0xaa
};
static pl_world_collision world;
static pl_pnt_dirty_queue dirty;
static pl_pnt_frame_scheduler scheduler;
static pl_pnt_chunk_upload slice;
static uint8_t race_row_done, race_recovery_done;
#ifdef SMS2MSX_TEST_SLOT_ROLLOVER
static uint8_t slot_rollover_done;
#endif
#ifdef SMS2MSX_CAPTURE_MID_RECOVERY
static uint8_t mid_capture_done;
#endif
static uint8_t edited_flags;
static uint16_t row_count, dirty_count, recovery_count, frame_count;
static uint16_t pending_failures, resync_count, edit_count, first_vblank_miss;
static uint16_t errors;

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

static void record_pattern_start(uint8_t slot);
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
    if(color_first!=255) {
        color_length=(uint8_t)((packed.written-color_first)*16u);
        ++color_updates;
    }
}


/* Synthetic modifications intentionally scheduled when no ROW transfer is
 * partially uploaded. This is a bounded diagnostic, not a gameplay model.
 * A separate test must inject revision changes mid-transfer and verify the
 * recovery policy before accepting gameplay edits that occur at any time. */
static uint8_t mutate(uint8_t x, uint8_t y, uint8_t tile) {
    uint8_t status=pl_pnt_dirty_edit(&dirty,&world,x,y,tile,scheduler.scroll_row);
    if (status!=PL_PNT_EDIT_INVALID) ++edit_count;
    return status;
}
static void scripted_mutations(void) {
#ifdef SMS2MSX_TEST_SLOT_ROLLOVER
    /* Interrupted incoming ROW 63 aliases outgoing WORLD row 31 in slot 31.
     * Concurrent edits affect the outgoing line, a different resident line,
     * and the not-yet-resident incoming line. */
    if(!slot_rollover_done && scheduler.scroll_row==31 && slice.active &&
       slice.sent==8 && scheduler.transfer.kind==PL_PNT_TX_ROW) {
        mutate(3,31,0x91);
        mutate(4,63,0x92);
        mutate(7,36,0x93);
        slot_rollover_done=1;
    }
    return;
#else
    uint8_t x;
#ifdef SMS2MSX_TEST_REVISION_RACE
    /* Inject exactly after the FIRST 8-byte chunk of a pending PNT ROW.
     * Target a resident tile not contained in that row. */
    if (!race_row_done && slice.active && slice.sent==8 &&
        scheduler.transfer.kind==PL_PNT_TX_ROW) {
        mutate(4,(uint8_t)(scheduler.scroll_row+5U),0x5a);
        race_row_done=1;
        return;
    }
    /* A second revision change AFTER a recovery row's first chunk.
     * Only run once in the deliberately overflow-triggered recovery. */
    if (race_row_done && !race_recovery_done && edited_flags==31U &&
#ifdef SMS2MSX_TEST_RECOVERY32
        slice.active && slice.sent==32 &&
#elif defined(SMS2MSX_TEST_RECOVERY16)
        slice.active && slice.sent==16 &&
#else
        slice.active && slice.sent==8 &&
#endif
        scheduler.transfer.kind==PL_PNT_TX_RECOVERY &&
        #ifdef PL_PNT_SPARSE_RECOVERY
        scheduler.recovery.next_row<32) {
#else
        scheduler.recovery.next_row>=16) {
#endif
        mutate(7,45,0x5b);
        race_recovery_done=1;
        return;
    }
#endif
    if (scheduler.pending || slice.active || dirty.needs_resync) return;
    if (!(edited_flags&1) && frame_count>=12) {
        mutate(4,10,0x51); edited_flags|=1;
    }
    if (!(edited_flags&2) && frame_count>=14) {
        mutate(4,10,0x52); edited_flags|=2;
    }
    if (!(edited_flags&4) && frame_count>=35) {
        mutate(9,77,0x53); edited_flags|=4;
    }
    if (!(edited_flags&8) && frame_count>=100) {
        mutate(5,30,0x54); edited_flags|=8;
    }
    if (!(edited_flags&16) && frame_count>=320) {
#ifdef SMS2MSX_TEST_DISTRIBUTED_EDITS
        for (x=0;x<17;++x)
            mutate((uint8_t)(x/3U),(uint8_t)(45U+x%3U),(uint8_t)(0x60U+x));
#else
        for (x=0;x<17;++x) mutate(x,45,(uint8_t)(0x60+x));
#endif
        edited_flags|=16;
        ++resync_count;
    }
#endif /* !SMS2MSX_TEST_SLOT_ROLLOVER */
}
static uint8_t run_one_frame(uint16_t *pixel) {
    uint16_t wanted=*pixel;
    uint8_t kind=PL_PNT_TX_NONE, done=0, n, vstatus;
    uint16_t address;
    const uint8_t *bytes;
    uint8_t size, has_slice;
    ++frame_count;
    scripted_mutations();
    if(!dirty.needs_resync && wanted<TOTAL_SCROLL_PIXELS) ++wanted;
    if(scheduler.pending && wanted/8U>(uint16_t)scheduler.scroll_row+1U)
        wanted=*pixel; /* backpressure, never skip a tile row */
    if(!scheduler.pending) {
        kind=pl_pnt_frame_prepare(&scheduler,&dirty,&world,(uint8_t)(wanted>>3));
        if(!scheduler.pending) { ++pending_failures;return 0; }
        if(kind!=PL_PNT_TX_NONE) {
            if(!pl_pnt_chunk_begin_limited(&slice,scheduler.transfer.vram_address,
                       scheduler.transfer.bytes,scheduler.transfer.size,
#ifdef SMS2MSX_TEST_RECOVERY32
                       kind==PL_PNT_TX_RECOVERY ? 32 : 8
#elif defined(SMS2MSX_TEST_RECOVERY16)
                       kind==PL_PNT_TX_RECOVERY ? 16 : 8
#else
                       8
#endif
                       )) {
                ++pending_failures; return 0;
            }
        }
    }
    if(dirty.revision!=scheduler.transfer.revision) {
        /* A torn row may already be in physical VRAM; do not merely drop
         * pending state and leave mixed old/new data. Fail closed and force
         * full-ring resync at the currently committed camera position. */
        pl_pnt_chunk_abort(&slice);
        if(!pl_pnt_frame_abort_partial(&scheduler,&dirty)) {
            ++pending_failures; return 0;
        }
        wanted=*pixel; /* freeze camera before preparing recovery */
        kind=pl_pnt_frame_prepare(&scheduler,&dirty,&world,(uint8_t)(wanted>>3));
        if(!scheduler.pending || kind!=PL_PNT_TX_RECOVERY ||
           !pl_pnt_chunk_begin_limited(&slice,scheduler.transfer.vram_address,
                          scheduler.transfer.bytes,scheduler.transfer.size,
#ifdef SMS2MSX_TEST_RECOVERY32
                          32
#elif defined(SMS2MSX_TEST_RECOVERY16)
                          16
#else
                          8
#endif
                          )) {
            ++pending_failures;return 0;
        }
    }
    /* Banked chunker ABI must not execute in the VBlank DI section.
     * Prepare the stable RAM chunk and physical address ahead of time. */
    has_slice=slice.active;
    if(has_slice && !pl_pnt_chunk_peek(&slice,&address,&bytes,&size)) {
        ++pending_failures;return 0;
    }
    prepare_actors(wanted);
    n=packed.written;
    wait_vblank();
#asm
    di
#endasm
    sms2msx_vdp_write_register(23,(uint8_t)wanted);
    if(has_slice) {
        if(size==8) sms2msx_vdp_upload_fixed8_prepared(address,bytes);
        else sms2msx_vdp_upload_ram_prepared(address,bytes,size);
    }
    sms2msx_vdp_upload_ram_prepared(0xAA00UL,sat_shadow,(uint8_t)((n<3 ? n+1 : n)*4));
    if(color_length)
        sms2msx_vdp_upload_ram_prepared(0xA800UL+(uint32_t)color_first*16U,
                           color_shadow+(uint16_t)color_first*16U,color_length);
    vstatus=sms2msx_vdp_read_status(2);
    sms2msx_vdp_write_register(15,0);
#asm
    ei
#endasm
    if(vstatus&0x40U) ++good_frames; else { ++line_overrun; if(!first_vblank_miss) first_vblank_miss=frame_count; }
    if(slice.active) {
        done=pl_pnt_chunk_ack(&slice);
#ifdef SMS2MSX_CAPTURE_MID_RECOVERY
        /* Emulator handshake at a precisely staged *half-written* row.
         * Outside the DI critical section. This pause exists only in the
         * diagnostic ROM and must never be linked into actual gameplay. */
        if(!mid_capture_done && edited_flags==31U && dirty.needs_resync &&
           scheduler.transfer.kind==PL_PNT_TX_RECOVERY &&
           slice.active && slice.sent==16U) {
            RESULT[42]=scheduler.scroll_row;
            RESULT[43]=(uint8_t)(((scheduler.transfer.vram_address-PNT_BASE)>>5)&31U);
            RESULT[40]=0x6c;
            /* Dedicated capture-only ROM: Tcl reads VRAM on marker and
             * terminates. Do not attempt to resume a stopped transaction. */
            for(;;) {
#asm
                halt
#endasm
            }
        }
#endif
    } else done=1;
    if(done) {
        uint8_t committed_kind=scheduler.transfer.kind;
        if(!pl_pnt_frame_commit(&scheduler,&dirty,&world)) {
            ++pending_failures;return 0;
        }
        if(committed_kind==PL_PNT_TX_ROW) ++row_count;
        else if(committed_kind==PL_PNT_TX_DIRTY) ++dirty_count;
        else if(committed_kind==PL_PNT_TX_RECOVERY) ++recovery_count;
#ifdef SMS2MSX_CAPTURE_SLOT_ROLLOVER
        if(slot_rollover_done && !dirty.needs_resync &&
           committed_kind==PL_PNT_TX_RECOVERY) {
            RESULT[42]=scheduler.scroll_row;
            RESULT[43]=(uint8_t)recovery_count;
            RESULT[40]=0x6e;
            for(;;) {
#asm
                halt
#endasm
            }
        }
#endif
#ifdef SMS2MSX_CAPTURE_AFTER_RECOVERY
        /* Capture only after all deliberately modified rows were restored,
         * before scrolling can evict them from the physical ring. */
        if(edited_flags==31U && !dirty.needs_resync && recovery_count==3U) {
            RESULT[42]=scheduler.scroll_row;
            RESULT[43]=(uint8_t)recovery_count;
            RESULT[40]=0x6d;
            for(;;) {
#asm
                halt
#endasm
            }
        }
#endif
    }
    *pixel=wanted;
    return 1;
}

static void record_pattern_start(uint8_t slot) {
    uint8_t j;
#asm
    di
#endasm
    sms2msx_vdp_set_vram_read_address(0x2000UL);
    for(j=0;j<16;++j) RESULT[(uint8_t)(slot+j)]=sms2msx_vdp_read_vram_byte();
#asm
    ei
#endasm
}

int main(void)
{
    uint16_t pixel=0, ring_errors, sat_errors=0, color_errors=0;
    uint8_t i;
    for(i=0;i<48;++i) RESULT[i]=0;
    sms_banked_copy_world(level_world);
    world.world_pnt=level_world; world.solid_ids=0;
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
#asm
    di
#endasm
    (void)sms2msx_vdp_read_status(0);
    sms2msx_vdp_write_register(15,0);
#asm
    ei
#endasm
    upload_g3_section(0x2000UL,0x6000UL);
    upload_g3_section(0x2800UL,0x6800UL);
    upload_g3_section(0x3000UL,0x7000UL);
    upload_g3_section(0x3800UL,0x7800UL);
    record_pattern_start(32);
    upload(PNT_BASE,level_world,1024);
    pl_pnt_dirty_reset(&dirty);
    pl_pnt_frame_scheduler_init(&scheduler,0);
    pl_pnt_chunk_reset(&slice);
    upload(0xA000UL,actor_pattern,sizeof(actor_pattern));
    prepare_actors(0);
    sms2msx_vdp_upload_ram_atomic(0xA800UL,color_shadow,(uint8_t)(packed.written*16U));
    sms2msx_vdp_upload_ram_atomic(0xAA00UL,sat_shadow,16);
    sms2msx_vdp_write_register(23,0);
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
    while(frame_count<1200U && (pixel<TOTAL_SCROLL_PIXELS ||
             scheduler.pending || slice.active || edited_flags!=31U ||
#if !defined(SMS2MSX_TEST_RECOVERY16) && !defined(SMS2MSX_TEST_RECOVERY32)
             frame_count<820U
#else
             0
#endif
             )) {
        if(!run_one_frame(&pixel)) break;
    }
    sms2msx_vdp_blank();
#asm
    di
#endasm
    ring_errors=verify_final_ring();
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
    RESULT[0]=0xA5;
    RESULT[1]=(ring_errors || sat_errors || color_errors || pending_failures ||
       pixel!=TOTAL_SCROLL_PIXELS || scheduler.scroll_row!=86 || dirty.needs_resync ||
       scheduler.pending || slice.active || edited_flags!=31U ||
       row_count!=86 ||
#ifdef PL_PNT_SPARSE_RECOVERY
#ifdef SMS2MSX_TEST_REVISION_RACE
#ifdef SMS2MSX_TEST_RECOVERY32
       !race_row_done || race_recovery_done || recovery_count!=3U ||
#else
       !race_row_done || !race_recovery_done || recovery_count!=3U ||
#endif
#else
#ifdef SMS2MSX_TEST_DISTRIBUTED_EDITS
       recovery_count!=3U ||
#else
       recovery_count!=1U ||
#endif
#endif
#else
#ifdef SMS2MSX_TEST_REVISION_RACE
       !race_row_done || !race_recovery_done || recovery_count!=80U ||
#else
       recovery_count!=32 ||
#endif
#endif
       0) ? 0xE1 : 0x5A;
    RESULT[2]=(uint8_t)ring_errors;
    RESULT[3]=(uint8_t)(ring_errors>>8);
    RESULT[4]=(uint8_t)sat_errors;
    RESULT[5]=(uint8_t)color_errors;
    RESULT[6]=(uint8_t)pixel;
    RESULT[7]=(uint8_t)(pixel>>8);
    RESULT[8]=(uint8_t)frame_count;
    RESULT[9]=(uint8_t)(frame_count>>8);
    RESULT[10]=(uint8_t)row_count;
    RESULT[11]=(uint8_t)recovery_count;
    RESULT[12]=(uint8_t)dirty_count;
    RESULT[13]=(uint8_t)edit_count;
    RESULT[14]=(uint8_t)good_frames;
    RESULT[15]=(uint8_t)(good_frames>>8);
    RESULT[16]=(uint8_t)line_overrun;
    RESULT[17]=(uint8_t)(line_overrun>>8);
    RESULT[18]=(uint8_t)pending_failures;
    RESULT[19]=(uint8_t)resync_count;
    RESULT[20]=(uint8_t)dropped_d8;
    RESULT[21]=(uint8_t)color_updates;
    RESULT[22]=scheduler.scroll_row;
    RESULT[23]=edited_flags;
    RESULT[24]=sat_shadow[0];
    RESULT[25]=sat_shadow[4];
    RESULT[26]=sat_shadow[8];
    RESULT[27]=(uint8_t)first_vblank_miss;
    RESULT[28]=(uint8_t)(first_vblank_miss>>8);
    RESULT[29]=race_row_done;
    RESULT[30]=race_recovery_done;
    RESULT[31]=0x7e; /* completion after all Z80 readbacks */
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
