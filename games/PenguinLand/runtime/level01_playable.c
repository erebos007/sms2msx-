#include <stdint.h>
#include "../../../src/backend/msx2/vdp.h"
/* First playable Level 1: real G3 assets, existing PNT/VRAM/SAT engine. */
/* The actor silhouette and solid-ID table remain provisional. */
uint8_t row_buffer[32];
uint8_t banked_gfx_kind;
uint16_t banked_gfx_offset;
extern void sms_banked_stage_gfx(void) __banked;
extern void sms_banked_copy_world(uint8_t *dst) __banked;
static uint8_t level_world[3520];
#ifdef PL_REAL_LEVEL01_C0_ASSETS
/* The original packed class record and graphical phase IDs are staged from
 * bank 3 at boot; the visual tile IDs NEVER substitute for SMS classes. */
extern void sms_banked_copy_classes(uint8_t *dst) __banked;
extern void sms_banked_copy_c0_graphics(uint8_t *dst) __banked;
static uint8_t level_classes[3520];
static uint8_t c0_phase_graphics[32];
#if defined(PL_B2_DIAGNOSTIC) || defined(PL_B2_LIVE)
extern void sms_banked_copy_b2_graphics(uint8_t *dst) __banked;
extern void sms_banked_copy_b2_class40_graphics(uint8_t *dst) __banked;
static uint8_t b2_phase_graphics[24], b2_class40_graphics[12];
#endif
#ifdef PL_H32_TEST
#define PL_G3_BANK_SECTION_BYTES 912U
#elif defined(PL_B2_DIAGNOSTIC) || defined(PL_B2_LIVE)
#define PL_G3_BANK_SECTION_BYTES 880U
#else
#define PL_G3_BANK_SECTION_BYTES 848U
#endif
#else
#define PL_G3_BANK_SECTION_BYTES 720U
#endif
#include "level01_v9938_palette.h"
#include "../../../src/backend/msx2/sprite_sat_writer.h"
#include "../../../src/backend/msx2/vdp_burst.h"
/* Preserve the existing framework transfer selection (OUTI x8 or OTIR). */
#ifdef SMS2MSX_BENCH_OUTI8
#define SMS2MSX_VDP_TRANSFER8_STRATEGY 1
#endif
#include "../../../src/backend/msx2/vdp_transfer_policy.h"
#define PL_MUTABLE_BANKED 1
#include "pnt_frame_scheduler.h"
#include "pnt_chunk_upload.h"
#include "actor_sim.h"
#ifdef PL_B2_LIVE
#include "playable_sat.h"
#include "playable_gameplay.h"
#endif
#ifdef PL_EGG_PLAYABLE
#include "egg_preview.h"
#ifdef PL_GAMEPLAY_TRACE
#include "playable_trace.h"
#endif
#endif
#ifdef PL_B2_LIVE
#include "button2_live.h"
#endif
#ifdef PL_H32_TEST
#include "rock40_h32_world.h"
extern void sms_banked_copy_h32_rock_clear(uint8_t *dst) __banked;
#endif
#ifdef PL_B2_DIAGNOSTIC
#include "button2_terrain_diagnostic.h"
#endif
#ifdef PL_C0_DIAGNOSTIC
#ifndef PL_REAL_LEVEL01_C0_ASSETS
#error PL_C0_DIAGNOSTIC requires PL_REAL_LEVEL01_C0_ASSETS
#endif
#include "terrain_c0_world.h"
#include "terrain_c0_event.h"
#include "terrain_c0_diagnostic.h"
#endif

#define RESULT ((volatile uint8_t *)0xD800)
#define PNT_BASE 0x8000UL
#define WORLD_ROWS 110U
#define RING_ROWS 32U
#define RING_ROW_BYTES 32U
#define MAX_SCROLL_ROW 86U
#define TOTAL_SCROLL_PIXELS (MAX_SCROLL_ROW * 8U)


#ifdef PL_B2_LIVE
#define PL_SHARED
#else
#define PL_SHARED static
static uint8_t prev_count=255,prev_indices[3]={255,255,255};
static const uint8_t actor_palettes[3]={0x0e,0x0f,0x06};
#endif
PL_SHARED uint8_t sat_shadow[SMS2MSX_SAT_BYTES];
PL_SHARED uint8_t color_shadow[48];
PL_SHARED uint16_t packed_indices[SMS2MSX_SAT_MAX_SPRITES];
PL_SHARED sms2msx_sat_actor actors[3];
PL_SHARED sms2msx_sat_pack_result packed;
PL_SHARED uint16_t dropped_d8, good_frames, line_overrun, color_updates;
PL_SHARED uint8_t color_first, color_length;

PL_SHARED pl_world_collision world;
static pl_pnt_dirty_queue dirty;
static pl_pnt_frame_scheduler scheduler;
static pl_pnt_chunk_upload slice;
#ifdef PL_B2_LIVE
static pl_b2_live b2_live;
PL_SHARED uint8_t player_facing_right=0U; /* provisional MSX actor orientation */
#endif
#ifdef PL_B2_DIAGNOSTIC
static pl_b2_diagnostic b2_diag;
#endif
#ifdef PL_C0_DIAGNOSTIC
static pl_c0_diag c0_diag;
#endif
static uint8_t edited_flags;
PL_SHARED uint16_t row_count, dirty_count, recovery_count, frame_count;
static uint16_t pending_failures, resync_count, edit_count, first_vblank_miss;
static uint16_t errors;
static uint32_t first_bad_address=0xffffffffUL;
static uint8_t first_bad_expected=0, first_bad_actual=0;
static uint8_t current_scroll_row=0, first_bad_scroll_row=0;

/* Temporary 16x16 two-frame penguin silhouettes. Not the original SMS art. */
static const uint8_t playable_patterns[
#if defined(PL_EGG_PLAYABLE) && defined(PL_H32_TEST)
128
#elif defined(PL_EGG_PLAYABLE) || defined(PL_H32_TEST)
96
#else
64
#endif
] = {
  0x00,0x00,0x03,0x0f,0x1f,0x3f,0x3f,0x7f,
  0x7f,0x7f,0x3f,0x3f,0x1f,0x1b,0x13,0x31,
  0x00,0x00,0xc0,0xf0,0xf8,0xfc,0xfc,0xfe,
  0xfe,0xfe,0xfc,0xfc,0xf8,0xd8,0xc8,0x8c,
  0x00,0x00,0x03,0x0f,0x1f,0x3f,0x3f,0x7f,
  0x7f,0x7f,0x3f,0x3f,0x1f,0x1b,0x31,0x23,
  0x00,0x00,0xc0,0xf0,0xf8,0xfc,0xfc,0xfe,
  0xfe,0xfe,0xfc,0xfc,0xf8,0xd8,0x8c,0xc4
#ifdef PL_EGG_PLAYABLE
  ,0x00,0x00,0x01,0x03,0x07,0x0f,0x0f,0x1f,
  0x1f,0x0f,0x0f,0x07,0x03,0x01,0x00,0x00,
  0x00,0x00,0x80,0xc0,0xe0,0xf0,0xf0,0xf8,
  0xf8,0xf0,0xf0,0xe0,0xc0,0x80,0x00,0x00
#endif
#ifdef PL_H32_TEST
  /* DIAGNOSTIC ONLY: provisional 16x16 rock silhouette, not original art. */
  ,0x00,0x01,0x03,0x07,0x0f,0x1f,0x3f,0x7f,
  0xff,0xff,0x7f,0x3f,0x1f,0x0f,0x07,0x00,
  0x00,0x80,0xc0,0xe0,0xf0,0xf8,0xfc,0xfe,
  0xff,0xff,0xfe,0xfc,0xf8,0xf0,0xe0,0x00
#endif
};
PL_SHARED pl_actor penguin;
#ifdef PL_H32_TEST
PL_SHARED pl_h32_rock pl_h32_rock_actor;
static pl_terrain_world h32_terrain;
static pl_h32_world_bridge h32_bridge;
static uint8_t h32_clear_art[4],h32_demo_started,h32_demo_cleared,h32_demo_culled;
#endif
static uint8_t solid_ids[256];
PL_SHARED uint8_t previous_trigger=0;
PL_SHARED uint8_t gravity_clock=0;
PL_SHARED uint8_t idle_clock=0;
PL_SHARED uint8_t input_last=0;
PL_SHARED uint8_t input_trig=0;
PL_SHARED uint8_t penguin_frame=0;
PL_SHARED uint8_t read_direction(void)
{
#asm
    xor a
    call 00d5h
    or a
    jr nz, read_direction_ready
    ld a,1
    call 00d5h
read_direction_ready:
    ld l,a
#endasm
}
PL_SHARED uint8_t read_jump(void)
{
#asm
    xor a
    call 00d8h
    or a
    jr nz, read_jump_ready
    ld a,1
    call 00d8h
read_jump_ready:
    ld l,a
#endasm
}
static void gameplay_init(void) {
    uint16_t i;
    /* Only the base blank tiles (0..4) are confirmed here as walkable.
     * Everything else is conservatively solid until SMS collision lookup
     * is recovered and verified. This is NOT final collision fidelity. */
    for(i=0;i<256U;++i) solid_ids[i]=(i>4U);
    world.solid_ids=solid_ids;
    pl_actor_init(&penguin,176,80);
    /* Force floor-contact query on first stationary frame. */
    /* Ground contact established during first simulation step. */
}
#ifndef PL_B2_LIVE
static void gameplay_step(void) {
    uint8_t stick=read_direction();
    uint8_t trig=read_jump();
    input_last=stick;input_trig=trig;
#ifdef PL_B2_LIVE
    if(stick==7 || stick==6 || stick==8) player_facing_right=0U;
    else if(stick==3 || stick==2 || stick==4) player_facing_right=1U;
#endif
    if(stick==7 || stick==6 || stick==8) {penguin.vx=-2;idle_clock=0;}
    else if(stick==3 || stick==2 || stick==4) {penguin.vx=2;idle_clock=0;}
    else if (++idle_clock>=2) {penguin.vx=0;idle_clock=2;}
    if(trig && !previous_trigger && penguin.grounded) {
        penguin.vy=-6;penguin.grounded=0;
    }
    previous_trigger=trig;
    if(++gravity_clock>=3) {
        gravity_clock=0;
        if(penguin.vy<4) ++penguin.vy;
    }
    pl_actor_step(&penguin,pl_world_is_solid,&world);
    penguin_frame=(uint8_t)((frame_count>>3)&1U);
}



#define pl_gameplay_step gameplay_step
#endif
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
    for(off=0;off<PL_G3_BANK_SECTION_BYTES;off+=16) {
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

/* All frame transactions use the shared OTIR RAM-to-VDP primitive.
 * Precomputed world/sprite/color buffers are stable before entering DI. */
#ifndef PL_B2_LIVE
static void prepare_actors(uint16_t scroll)
{
    uint8_t i,j;
    uint16_t y;
    actors[0].world_y=(uint16_t)(penguin.y_fp/256L);
    actors[0].screen_x=(uint8_t)(penguin.x_fp/256L);
    actors[0].pattern=(uint8_t)(penguin_frame*4U);
    actors[0].attribute=0; actors[0].enabled=1;
    actors[1].enabled=0; actors[2].enabled=0;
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


#define pl_prepare_actors prepare_actors
#endif
/* Synthetic modifications intentionally scheduled when no ROW transfer is
 * partially uploaded. Recovery must be tested before uncontrolled edits. */
static uint8_t run_one_frame(uint16_t *pixel) {
    uint16_t wanted=*pixel;
    uint8_t kind=PL_PNT_TX_NONE, done=0, n, vstatus;
    uint16_t address;
    const uint8_t *bytes;
    uint8_t size;
    ++frame_count;
    pl_gameplay_step();
#ifdef PL_B2_LIVE
#ifdef PL_B2_LIVE_TEST_POSITION
    /* OPENMSX INPUT TEST ONLY: anchor player to a source-verified natural
     * H22/H23 contact so the REAL joystick B edge can be replayed without
     * reimplementing 3020 original SMS frames. No change in normal game. */
    if(!b2_live.accepted) {
        penguin.x_fp=122L*256L; penguin.y_fp=80L*256L;
        penguin.grounded=1U;penguin.vy=0;
        player_facing_right=0U;
    }
#endif
    pl_b2_live_step_bios(&b2_live,input_trig,
        (uint8_t)(penguin.grounded && penguin.vy==0),
        (uint8_t)(penguin.x_fp/256L),(uint16_t)(penguin.y_fp/256L),
        player_facing_right,(uint16_t)scheduler.scroll_row*8U);
#endif
#ifdef PL_H32_TEST
    /* Explicit synthetic H32 integration scenario, NEVER production gating.
     * The source push-eligibility predicate is not yet reconstructed.
     * Service the edit only when no in-flight PNT transaction exists. */
    if(frame_count==50U && pl_h32_rock_actor.state==PL_H32_ROCK_INACTIVE) {
        h32_demo_started=pl_h32_begin(&pl_h32_rock_actor,level_classes,
                       18U,18U,
#ifdef PL_H32_NEGATIVE
                       0U
#else
                       1U
#endif
                       );
    }
    if(pl_h32_rock_actor.state==PL_H32_ROCK_FALL)
        h32_demo_culled=pl_h32_step_demo_fall(&pl_h32_rock_actor,
            (uint16_t)scheduler.scroll_row*8U);
    if(frame_count>50U && pl_h32_rock_actor.state==PL_H32_ROCK_PUSH) {
        if(!pl_h32_rock_actor.removed_terrain) {
            if(!scheduler.pending)
                h32_demo_cleared=pl_h32_clear_rock_world(&pl_h32_rock_actor,&h32_bridge);
        } else if(pl_h32_rock_actor.x>136U)
            (void)pl_h32_push_left(&pl_h32_rock_actor,136U);
    }
#endif
#ifdef PL_EGG_PLAYABLE
    pl_preview_egg_tick(level_classes,(uint16_t)scheduler.scroll_row*8U);
#ifdef PL_GAMEPLAY_TRACE
    pl_trace_capture(&penguin,input_last,input_trig,&b2_live,
                     (uint16_t)scheduler.scroll_row*8U);
#endif
#endif
#ifdef PL_C0_DIAGNOSTIC
    pl_c0_diag_step(&c0_diag,frame_count);
#endif
#ifdef PL_B2_DIAGNOSTIC
    pl_b2_diag_step(&b2_diag);
#endif
    { uint16_t py=(uint16_t)(penguin.y_fp/256L);
      if (py>112U && py-112U>wanted) wanted=py-112U;
      if(wanted>TOTAL_SCROLL_PIXELS) wanted=TOTAL_SCROLL_PIXELS;
#ifdef PL_C0_DIAGNOSTIC
      /* Deterministic camera sweep for the opt-in emulator acceptance test:
       * advance 2 px/frame until WORLD row 27 is the top visible row,
       * placing the original C0 macrocell at WORLD (2,50) on-screen.
       * Strictly excluded from production/non-diagnostic builds. */
      if(frame_count>=60U && wanted<
#ifdef PL_B2_DIAGNOSTIC
        344U
#else
        216U
#endif
        ) {
          uint16_t next=(uint16_t)(*pixel+
#ifdef PL_B2_H24_DIAGNOSTIC
              1U /* Slow synthetic camera so DIRTY edits can drain. */
#else
              2U
#endif
          );
          if(next>wanted) wanted=next;
      }
#endif
      if(wanted/8U>(uint16_t)scheduler.scroll_row+1U)
          wanted=(uint16_t)(scheduler.scroll_row+1U)*8U;
    }
    if(scheduler.pending && wanted/8U>(uint16_t)scheduler.scroll_row+1U)
        wanted=*pixel; /* backpressure, never skip a tile row */
    if(!scheduler.pending) {
        kind=pl_pnt_frame_prepare(&scheduler,&dirty,&world,(uint8_t)(wanted>>3));
        if(!scheduler.pending) { ++pending_failures;return 0; }
        if(kind!=PL_PNT_TX_NONE) {
            if(!pl_pnt_chunk_begin(&slice,scheduler.transfer.vram_address,
                       scheduler.transfer.bytes,scheduler.transfer.size)) {
                ++pending_failures; return 0;
            }
        }
    }
    if(dirty.revision!=scheduler.transfer.revision) {
        /* Test purposely avoids this case; never silently ack a stale row. */
        ++pending_failures; return 0;
    }
    pl_prepare_actors(wanted);
    n=packed.written;
    wait_vblank();
#asm
    di
#endasm
    sms2msx_vdp_write_register(23,(uint8_t)wanted);
    if(slice.active) {
        if(!pl_pnt_chunk_peek(&slice,&address,&bytes,&size)) { ++pending_failures; }
        else if(size==8) sms2msx_vdp_upload_fixed8_prepared(address,bytes);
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
    } else done=1;
    if(done) {
        uint8_t committed_kind=scheduler.transfer.kind;
        if(!pl_pnt_frame_commit(&scheduler,&dirty,&world)) {
            ++pending_failures;return 0;
        }
        if(committed_kind==PL_PNT_TX_ROW) ++row_count;
        else if(committed_kind==PL_PNT_TX_DIRTY) ++dirty_count;
        else if(committed_kind==PL_PNT_TX_RECOVERY) ++recovery_count;
    }
    *pixel=wanted;
    return 1;
}

int main(void)
{
    uint16_t pixel=0, ring_errors, sat_errors=0, color_errors=0;
    uint8_t i;
    for(i=0;i<48;++i) RESULT[i]=0;
    sms_banked_copy_world(level_world);
    world.world_pnt=level_world; world.solid_ids=0;
#ifdef PL_REAL_LEVEL01_C0_ASSETS
    sms_banked_copy_classes(level_classes);
    sms_banked_copy_c0_graphics(c0_phase_graphics);
#if defined(PL_B2_DIAGNOSTIC) || defined(PL_B2_LIVE)
    sms_banked_copy_b2_graphics(b2_phase_graphics);
    sms_banked_copy_b2_class40_graphics(b2_class40_graphics);
#ifdef PL_H32_TEST
    sms_banked_copy_h32_rock_clear(h32_clear_art);
#endif
#endif
#endif
#ifdef PL_C0_DIAGNOSTIC
    c0_diag.adapter.logical_classes=level_classes;
    c0_diag.adapter.world=&world;
    c0_diag.adapter.dirty=&dirty;
    c0_diag.phase_graphics=c0_phase_graphics;
    c0_diag.scheduler=&scheduler;
    c0_diag.started=0; c0_diag.phase_count=0; c0_diag.last_status=0;
    c0_diag.event.tag=0; c0_diag.event.timer=0;
#endif
#ifdef PL_B2_DIAGNOSTIC
    pl_b2_diag_init(&b2_diag,level_classes,&world,&dirty,&scheduler,
                    b2_phase_graphics,b2_class40_graphics);
#endif
#ifdef PL_B2_LIVE
    pl_b2_live_init(&b2_live,level_classes,&world,&dirty,&scheduler,
                    b2_phase_graphics);
#endif
#ifdef PL_H32_TEST
    h32_terrain.classes=level_classes;
    h32_terrain.world=&world;
    h32_terrain.dirty=&dirty;
    h32_bridge.terrain=&h32_terrain;
    h32_bridge.scheduler=&scheduler;
    h32_bridge.empty_art=h32_clear_art;
    h32_bridge.result=0U;
#endif
    gameplay_init();
#ifdef PL_EGG_PLAYABLE
    pl_preview_egg_init();
#endif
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
    upload(PNT_BASE,level_world,1024);
    pl_pnt_dirty_reset(&dirty);
    pl_pnt_frame_scheduler_init(&scheduler,0);
    pl_pnt_chunk_reset(&slice);
    upload(0xA000UL,playable_patterns,sizeof(playable_patterns));
    pl_prepare_actors(0);
    sms2msx_vdp_upload_ram_atomic(0xA800UL,color_shadow,(uint8_t)(packed.written*16U));
    sms2msx_vdp_upload_ram_atomic(0xAA00UL,sat_shadow,16);
    sms2msx_vdp_write_register(23,0);
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
    for (;;) {
        if(!run_one_frame(&pixel)) { /* explicit failure marker */
            RESULT[0]=0xE1;RESULT[1]=(uint8_t)pending_failures;
            RESULT[2]=(uint8_t)frame_count; RESULT[3]=(uint8_t)(frame_count>>8);
            for(;;) {
#asm
                halt
#endasm
            }
        }
        RESULT[0]=0xC7;RESULT[1]=(uint8_t)(penguin.x_fp/256L);
        RESULT[2]=(uint8_t)(penguin.y_fp/256L);
        RESULT[3]=(uint8_t)pixel;
        RESULT[4]=(uint8_t)(pixel>>8);
        RESULT[5]=input_last;RESULT[6]=input_trig;
        RESULT[7]=(uint8_t)frame_count;
        RESULT[8]=(uint8_t)(frame_count>>8);
        RESULT[9]=penguin.grounded;
        RESULT[10]=(uint8_t)line_overrun;
        RESULT[11]=(uint8_t)(line_overrun>>8);
        RESULT[12]=scheduler.scroll_row;
        RESULT[13]=(uint8_t)pending_failures;
        RESULT[14]=(uint8_t)row_count;
        RESULT[15]=packed.written;
#ifdef PL_H32_TEST
        RESULT[16]=pl_h32_rock_actor.state;
        RESULT[17]=pl_h32_rock_actor.x;
        RESULT[18]=(uint8_t)(pl_h32_rock_actor.y_fp>>8);
        RESULT[19]=pl_h32_rock_actor.removed_terrain;
        RESULT[31]=h32_demo_started;
        RESULT[32]=h32_demo_cleared;
        RESULT[33]=h32_bridge.result;
        RESULT[34]=h32_demo_culled;
#endif
#ifdef PL_B2_LIVE
        pl_b2_live_report(&b2_live);
#ifdef PL_EGG_PLAYABLE
        RESULT[35]=pl_preview_egg_state;
        RESULT[36]=pl_preview_egg_y;
        RESULT[37]=pl_preview_egg_outcome;
        RESULT[38]=pl_preview_egg_falls;
#endif
#endif
#ifdef PL_C0_DIAGNOSTIC
        RESULT[20]=(uint8_t)((c0_diag.started && !c0_diag.event.tag &&
                    c0_diag.phase_count==5U)?0xa5U:0U);
        RESULT[21]=c0_diag.phase_count;
        RESULT[22]=level_classes[50U*32U+2U];
        RESULT[23]=level_world[50U*32U+2U];
        RESULT[24]=(uint8_t)dirty.revision;
        RESULT[25]=c0_diag.last_status;
        RESULT[26]=c0_diag.event.tag;
        RESULT[27]=(uint8_t)frame_count;
#endif

    }
    return 0;
}