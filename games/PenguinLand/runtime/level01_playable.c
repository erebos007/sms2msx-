#include <stdint.h>
#include "../../../src/backend/msx2/vdp.h"
#include "bg_anim.h"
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
#ifdef PL_EGG_PLAYABLE
uint8_t level_classes[3520];
#else
static uint8_t level_classes[3520];
#endif
static uint8_t c0_phase_graphics[32];
#if defined(PL_B2_DIAGNOSTIC) || defined(PL_B2_LIVE)
extern void sms_banked_copy_b2_graphics(uint8_t *dst) __banked;
extern void sms_banked_copy_b2_class40_graphics(uint8_t *dst) __banked;
static uint8_t b2_phase_graphics[24], b2_class40_graphics[12];
#endif
#if defined(PL_B2_DIAGNOSTIC) || defined(PL_B2_LIVE)
#define PL_G3_BANK_SECTION_BYTES 880U
#else
#define PL_G3_BANK_SECTION_BYTES 848U
#endif
#else
#define PL_G3_BANK_SECTION_BYTES 720U
#endif
#ifdef PL_EGG_PLAYABLE
#include "level01_v9938_play_palette.h"
#else
#include "level01_v9938_palette.h"
#endif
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
#include "playable_sat.h"
#ifdef PL_B2_LIVE
#include "playable_gameplay.h"
#endif
#ifdef PL_EGG_PLAYABLE
#include "egg_preview.h"
#include "round_status.h"
#include "cameel_actors.h"
#include "gangow_level.h"
#include "ending.h"
#include "terrain_c0_live.h"
#ifdef PL_GAMEPLAY_TRACE
#include "playable_trace.h"
#endif
#endif
#ifdef PL_B2_LIVE
#include "button2_live.h"
#ifdef PL_EGG_PLAYABLE
#include "moving_blocks.h"
#endif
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

#include "level01_results.h"
#ifdef PL_REAL_LEVEL01_C0_ASSETS
volatile uint8_t pl_level01_results[PL_LEVEL01_RESULT_BYTES];
#endif
#define RESULT pl_level01_results
#define PNT_BASE 0x8000UL
#define WORLD_ROWS 110U
#define RING_ROWS 32U
#define RING_ROW_BYTES 32U
#define TOTAL_SCROLL_PIXELS (PL_WORLD_MAX_SCROLL_ROW * 8U)


#ifdef PL_B2_LIVE
#define PL_SHARED
#else
#define PL_SHARED static
static uint8_t prev_count=255,prev_indices[3]={255,255,255};
static const uint8_t actor_palettes[3]={0x0e,0x0f,0x06};
#endif
PL_SHARED uint8_t sat_shadow[SMS2MSX_SAT_BYTES];
PL_SHARED uint8_t color_shadow[PL_PLAYABLE_SPRITES*16U];
PL_SHARED uint16_t packed_indices[SMS2MSX_SAT_MAX_SPRITES];
PL_SHARED sms2msx_sat_actor actors[PL_PLAYABLE_SPRITES];
PL_SHARED sms2msx_sat_pack_result packed;
PL_SHARED uint16_t dropped_d8, good_frames, line_overrun, color_updates;
#ifndef PL_EGG_PLAYABLE
PL_SHARED uint8_t color_first,color_length;
#endif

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

#ifndef PL_EGG_PLAYABLE
static const uint8_t playable_patterns[64] = {
  0x00,0x00,0x03,0x0f,0x1f,0x3f,0x3f,0x7f,
  0x7f,0x7f,0x3f,0x3f,0x1f,0x1b,0x13,0x31,
  0x00,0x00,0xc0,0xf0,0xf8,0xfc,0xfc,0xfe,
  0xfe,0xfe,0xfc,0xfc,0xf8,0xd8,0xc8,0x8c,
  0x00,0x00,0x03,0x0f,0x1f,0x3f,0x3f,0x7f,
  0x7f,0x7f,0x3f,0x3f,0x1f,0x1b,0x31,0x23,
  0x00,0x00,0xc0,0xf0,0xf8,0xfc,0xfc,0xfe,
  0xfe,0xfe,0xfc,0xfc,0xf8,0xd8,0x8c,0xc4

};
#endif
PL_SHARED pl_actor penguin;
#ifndef PL_EGG_PLAYABLE
static uint8_t solid_ids[256];
#endif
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
#ifdef PL_EGG_PLAYABLE
extern int16_t pl_player_vy_fp;
extern int16_t pl_player_vx_fp;
extern uint8_t pl_player_run_counter,pl_player_run_flag;
extern uint8_t pl_player_horizontal_previous;
uint16_t pl_player_scroll_px;
#ifdef PL_ONEGG_EXPERIMENT
extern uint8_t pl_player_on_egg;
extern uint8_t pl_onegg_stun,pl_onegg_jump_modifier;
extern uint8_t pl_onegg_contact,pl_onegg_contact_id;
/* Tile_AtPoint: SCREEN cutoff, then WORLD class plane and E0 gate.
   C2A6 side effect is not consumed by this experimental slice. */
uint8_t pl_onegg_tile_class(uint8_t x,uint8_t screen_y) {
    uint16_t row; uint8_t klass;
    if(screen_y>=0xc0U) return 0;
    row=(pl_player_scroll_px+screen_y)>>3;
    if(row>=PL_WORLD_HEIGHT) return 0;
    klass=level_classes[row*PL_WORLD_WIDTH+(x>>3)]&0xf0U;
    return (klass==0xe0U && pl_bg_anim_frame)?0:klass;
}
#endif
uint8_t pl_player_floor_support(uint16_t x,uint16_t y)
{
    uint16_t row=y>>3;
    uint8_t left,right,center;
    if(pl_level_rock.active && y>=pl_player_scroll_px &&
       y-pl_player_scroll_px<192U &&
       pl_level_rock_at_point((uint8_t)(x+8U),(uint8_t)(y-pl_player_scroll_px)))
        return 1U;
    if(row>=PL_WORLD_HEIGHT) return 1U;
    /* Convert the box corner to its foot anchor, then probe at X ± 5. */
    left=level_classes[row*PL_WORLD_WIDTH+((x+3U)>>3)];
    right=level_classes[row*PL_WORLD_WIDTH+((x+13U)>>3)];
    if(pl_bg_anim_frame) {
        if((left&0xf0U)==0xe0U) left=0U;
        if((right&0xf0U)==0xe0U) right=0U;
    }
    if (((left|right)&0xe0U)==0U) return 0U;
    /* Penguin_Walk (0D3E) and Penguin_Air (11D2) check B0 at the center. */
    center=level_classes[row*PL_WORLD_WIDTH+((x+8U)>>3)];
    return (center&0xf0U)!=0xb0U;
}
uint8_t pl_player_terrain_solid(uint16_t x,uint16_t y,void *ctx)
{
    (void)ctx;
    if(x>=PL_WORLD_WIDTH || y>=PL_WORLD_HEIGHT) return 1U;
    {
        uint8_t klass=level_classes[y*PL_WORLD_WIDTH+x];
        if(pl_bg_anim_frame && (klass&0xf0U)==0xe0U) return 0U;
        return (klass&0xe0U)!=0U;
    }
}
#endif
static void gameplay_init(void) {
#ifdef PL_EGG_PLAYABLE
    /* Convert source foot anchor (136,80) to the current 16x16 box. */
    pl_actor_init(&penguin,128,64);
#ifdef PL_ONEGG_EXPERIMENT
    pl_player_on_egg=0;
    pl_onegg_stun=pl_onegg_jump_modifier=0;
    pl_onegg_contact=pl_onegg_contact_id=0;
#endif
    pl_player_vy_fp=0;
    pl_player_vx_fp=0;
    pl_player_stride=0;
    pl_player_ground_frame=1U;
    pl_player_idle_phase=idle_clock=0U;
    pl_player_air_phase=0U;
    pl_player_air_clock=4U;
    pl_player_run_counter=pl_player_run_flag=0U;
    pl_player_horizontal_previous=0U;
#else
    uint16_t i;
    /* Only the base blank tiles (0..4) are confirmed here as walkable.
     * Everything else is conservatively solid until SMS collision lookup
     * is recovered and verified. This is NOT final collision fidelity. */
    for(i=0;i<256U;++i) solid_ids[i]=(i>4U);
    world.solid_ids=solid_ids;
    pl_actor_init(&penguin,176,80);
#endif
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
#ifndef PL_EGG_PLAYABLE
    uint8_t status;
#endif
#asm
    di
#endasm
#ifdef PL_EGG_PLAYABLE
    /* Select status 0 once, clear the old latch and catch the new edge
     * directly on the control port while interrupts are held. */
    sms2msx_vdp_write_register(15U,0U);
#asm
    in a,(099h)
pl_wait_vblank_edge:
    in a,(099h)
    add a,a
    jr nc,pl_wait_vblank_edge
#endasm
#else
    do { status=sms2msx_vdp_read_status(0); } while (!(status & 0x80));
#endif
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
#ifdef PL_EGG_PLAYABLE
extern void pl_postmap_upload_gfx(void) __banked;
extern void sms_banked_load_round02(uint8_t *tiles,uint8_t *classes) __banked;
extern void sms_banked_copy_bg_anim(uint8_t frame,uint8_t *patterns,
                                    uint8_t *colors) __banked;
static uint8_t bg_anim_patterns[64],bg_anim_colors[64];
static uint8_t bg_anim_upload_sections;
#endif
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
#ifdef PL_EGG_PLAYABLE
static uint16_t egg_camera_target;
#endif
#ifdef PL_EGG_PLAYABLE
static void record_vblank(uint8_t status)
{
    if(status&0x40U) ++good_frames;
    else {
        ++line_overrun;
        if(!first_vblank_miss) first_vblank_miss=frame_count;
    }
}

static void present_playable_frame(uint16_t wanted,uint8_t scroll_changed,
                                    uint16_t address,const uint8_t *bytes,uint8_t size)
{
    uint8_t n=packed.written,status;
    uint8_t switch_page=(uint8_t)(pl_sprite_stage_page!=pl_sprite_active_page);
    if(switch_page) pl_upload_staged_sprites();
    wait_vblank();
#asm
    di
#endasm
    if(bg_anim_upload_sections && !size && (switch_page || !pl_color_run_count)) {
        pl_bg_anim_upload_vram(bg_anim_patterns,bg_anim_colors);
        --bg_anim_upload_sections;
    }
    /* Publish the inactive Mode 2 SAT and its color page together. */
    sms2msx_vdp_write_register(14,2U);
    if(size) sms2msx_vdp_upload_page_prepared(address,bytes,size);
    if(scroll_changed) sms2msx_vdp_write_register(23,(uint8_t)wanted);
    if(switch_page) {
        sms2msx_vdp_write_register(5,pl_sprite_stage_page?0x5FU:0x57U);
        pl_sprite_active_page=pl_sprite_stage_page;
    } else {
        uint16_t base=pl_sprite_active_page?0xAC00U:0xA800U;
        sms2msx_vdp_upload_page_prepared(base+0x200U,sat_shadow,
            (uint8_t)((n<PL_PLAYABLE_SPRITES?n+1U:n)*4U));
        for(n=0U;n<pl_color_run_count;++n) {
            uint16_t offset=(uint16_t)pl_color_run_first[n]<<4;
            sms2msx_vdp_upload_page_prepared(base+offset,color_shadow+offset,
                (uint8_t)(pl_color_run_size[n]<<4));
        }
    }
    status=sms2msx_vdp_read_status(2);
    sms2msx_vdp_write_register(15,0);
#asm
    ei
#endasm
    record_vblank(status);
}
#endif

static uint8_t run_one_frame(uint16_t *pixel) {
    uint16_t wanted=*pixel;
    uint8_t kind=PL_PNT_TX_NONE, done=0;
#ifndef PL_EGG_PLAYABLE
    uint8_t n,vstatus;
#endif
    uint16_t address;
    const uint8_t *bytes;
    uint8_t size;
    ++frame_count;
#ifdef PL_EGG_PLAYABLE
    pl_round_time_tick();
    pl_player_scroll_px=*pixel;
    if(!scheduler.pending) pl_c0_live_service(&b2_live.terrain,scheduler.scroll_row);
#endif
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
#if defined(PL_EGG_PLAYABLE) && !defined(PL_B2_LIVE_TEST_POSITION)
        /* SMS digs at the foot anchor, not the top-left of the MSX box. */
        (uint8_t)(penguin.x_fp/256L+8L),(uint16_t)(penguin.y_fp/256L+16L),
#else
        (uint8_t)(penguin.x_fp/256L),(uint16_t)(penguin.y_fp/256L),
#endif
        player_facing_right,(uint16_t)scheduler.scroll_row*8U);
#endif
#ifdef PL_EGG_PLAYABLE
    {
        uint8_t previous_state=pl_preview_egg_state;
        pl_preview_egg_tick(level_classes,*pixel);
        /* The SMS landing handler requests a two-pixel scroll while the
         * egg is below screen Y80. Retry through the existing PNT budget. */
        if(previous_state==0x13U && pl_preview_egg_state!=0x13U &&
           pl_preview_egg_world_y>*pixel+80U)
            egg_camera_target=pl_preview_egg_world_y-80U;
    }
    pl_blocks_service(&b2_live,penguin.grounded,
        (uint8_t)((penguin.x_fp>>8)+8),(uint16_t)((penguin.y_fp>>8)+16),*pixel);
#ifdef PL_GAMEPLAY_TRACE
    pl_trace_capture(&penguin,input_last,input_trig,&b2_live,*pixel);
#endif
    if(pl_bg_anim_tick()) {
        sms_banked_copy_bg_anim(pl_bg_anim_frame,bg_anim_patterns,bg_anim_colors);
        bg_anim_upload_sections=6U;
    }
#endif
#ifdef PL_C0_DIAGNOSTIC
    pl_c0_diag_step(&c0_diag,frame_count);
#endif
#ifdef PL_B2_DIAGNOSTIC
    pl_b2_diag_step(&b2_diag);
#endif
    {
#ifdef PL_EGG_PLAYABLE
      /* Scroll_Update follows Egg_Y once a landing requests a scroll. */
      if(egg_camera_target>wanted) wanted=egg_camera_target;
      if(wanted>*pixel+2U) wanted=*pixel+2U;
#else
      uint16_t py=(uint16_t)(penguin.y_fp/256L);
      if (py>112U && py-112U>wanted) wanted=py-112U;
#endif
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
#ifdef PL_EGG_PLAYABLE
    if(!scheduler.pending) pl_level_apply_hazard_terrain(&b2_live.terrain,scheduler.scroll_row);
#endif
    if(!scheduler.pending) {
        kind=pl_pnt_frame_prepare(&scheduler,&dirty,&world,(uint8_t)(wanted>>3));
        if(!scheduler.pending) { ++pending_failures;return 0; }
        if(kind!=PL_PNT_TX_NONE) {
#ifdef PL_EGG_PLAYABLE
            /* A streamed row is outside the viewport. Upload it as a
             * single transaction so the camera never waits across frames
             * for the tail of a row while following the falling actor. */
            if(!pl_pnt_chunk_begin_limited(&slice,scheduler.transfer.vram_address,
                       scheduler.transfer.bytes,scheduler.transfer.size,
                       kind==PL_PNT_TX_ROW ? 32U : PL_PNT_CHUNK_BYTES)) {
#else
            if(!pl_pnt_chunk_begin(&slice,scheduler.transfer.vram_address,
                       scheduler.transfer.bytes,scheduler.transfer.size)) {
#endif
                ++pending_failures; return 0;
            }
        }
    }
    if(dirty.revision!=scheduler.transfer.revision) {
        /* Test purposely avoids this case; never silently ack a stale row. */
        ++pending_failures; return 0;
    }
#ifdef PL_EGG_PLAYABLE
    pl_level_gangow_service(*pixel,(uint8_t)(wanted==*pixel));
    pl_level_cameel_service(*pixel,(uint8_t)(wanted==*pixel));
#endif
    pl_prepare_actors(wanted);
#ifdef PL_EGG_PLAYABLE
    address=0U;
    bytes=0;
    size=0;
    if(slice.active && !pl_pnt_chunk_peek(&slice,&address,&bytes,&size)) {
        ++pending_failures;
        return 0;
    }
    present_playable_frame(wanted,(uint8_t)(wanted!=*pixel),address,bytes,size);
#else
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
    sms2msx_vdp_upload_ram_prepared(0xAA00UL,sat_shadow,(uint8_t)((n<PL_PLAYABLE_SPRITES ? n+1 : n)*4));
    if(color_length)
        sms2msx_vdp_upload_ram_prepared(0xA800UL+(uint32_t)color_first*16U,
                           color_shadow+(uint16_t)color_first*16U,color_length);
    vstatus=sms2msx_vdp_read_status(2);
    sms2msx_vdp_write_register(15,0);
#asm
    ei
#endasm
    if(vstatus&0x40U) ++good_frames; else { ++line_overrun; if(!first_vblank_miss) first_vblank_miss=frame_count; }
#endif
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

#ifdef PL_EGG_PLAYABLE
volatile uint8_t pl_round_lives, pl_miss_ticks;
#endif

int main(void)
{
    uint16_t pixel=0, ring_errors, sat_errors=0, color_errors=0;
    uint8_t i;
#ifdef PL_EGG_PLAYABLE
    pl_round_lives=3U;
    pl_round_number=1U;
reset_round:
    pixel=0U;
    frame_count=row_count=dirty_count=recovery_count=0U;
    pending_failures=first_vblank_miss=0U;
    dropped_d8=good_frames=line_overrun=color_updates=0U;
    previous_trigger=gravity_clock=idle_clock=0U;
    input_last=input_trig=penguin_frame=player_facing_right=0U;
    pl_bg_anim_init();
    bg_anim_upload_sections=0U;
#ifdef PL_GAMEPLAY_TRACE
    pl_trace_reset();
#endif
#endif
    for(i=0;i<PL_LEVEL01_RESULT_BYTES;++i) RESULT[i]=0;
#ifdef PL_EGG_PLAYABLE
    if(pl_round_number==2U) sms_banked_load_round02(level_world,level_classes);
    else
#endif
        sms_banked_copy_world(level_world);
    world.world_pnt=level_world; world.solid_ids=0;
#ifdef PL_REAL_LEVEL01_C0_ASSETS
#ifdef PL_EGG_PLAYABLE
    if(pl_round_number==1U)
#endif
    sms_banked_copy_classes(level_classes);
    sms_banked_copy_c0_graphics(c0_phase_graphics);
#if defined(PL_B2_DIAGNOSTIC) || defined(PL_B2_LIVE)
    sms_banked_copy_b2_graphics(b2_phase_graphics);
    sms_banked_copy_b2_class40_graphics(b2_class40_graphics);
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
    gameplay_init();
#ifdef PL_EGG_PLAYABLE
    pl_c0_live_reset(c0_phase_graphics);
    pl_preview_egg_init();
    pl_round_time_reset();
    pl_level_cameel_reset();
    pl_level_gangow_reset(level_classes);
    egg_camera_target=0U;
#endif
    bios_screen4();
#ifdef PL_EGG_PLAYABLE
    /* A BIOS IRQ can consume half of a control-port command. Reset the
     * latch and keep palette and table initialization in one transaction. */
#asm
    di
    in a,(099h)
#endasm
#endif
    sms2msx_vdp_blank();
#ifdef PL_EGG_PLAYABLE
    sms2msx_vdp_set_palette(pl_round_number==2U ? level02_v9938_play_palette :
                            level01_v9938_play_palette,16);
    sms2msx_vdp_write_register(7,0U);
#else
    sms2msx_vdp_set_palette(level01_v9938_palette,16);
#endif
    sms2msx_vdp_write_register(2,0x20);
    sms2msx_vdp_write_register(3,0xff);
    sms2msx_vdp_write_register(4,0x07);
#ifdef PL_EGG_PLAYABLE
    /* Sprite Mode 2: low R#5 bits enable all color-table address bits.
     * SAT still starts at AA00h, with its color table at A800h. */
    sms2msx_vdp_write_register(5,0x57);
#else
    sms2msx_vdp_write_register(5,0x54);
#endif
    sms2msx_vdp_write_register(6,0x14);
    sms2msx_vdp_write_register(10,1);
    sms2msx_vdp_write_register(11,1);
#ifndef PL_EGG_PLAYABLE
#asm
    di
#endasm
#endif
    (void)sms2msx_vdp_read_status(0);
    sms2msx_vdp_write_register(15,0);
#asm
    ei
#endasm
    upload_g3_section(0x2000UL,0x6000UL);
    upload_g3_section(0x2800UL,0x6800UL);
    upload_g3_section(0x3000UL,0x7000UL);
    upload_g3_section(0x3800UL,0x7800UL);
#ifdef PL_EGG_PLAYABLE
    pl_postmap_upload_gfx();
#endif
    upload(PNT_BASE,level_world,1024);
    pl_pnt_dirty_reset(&dirty);
    pl_pnt_frame_scheduler_init(&scheduler,0);
    pl_pnt_chunk_reset(&slice);
#ifdef PL_EGG_PLAYABLE
    pl_sprite_cache_reset();
#else
    upload(0xA000UL,playable_patterns,sizeof(playable_patterns));
#endif
#ifdef PL_EGG_PLAYABLE
    pl_sprite_active_page=0U;
    pl_prepare_actors(0);
    pl_upload_staged_sprites();
    pl_sprite_active_page=pl_sprite_stage_page;
    sms2msx_vdp_write_register(5,pl_sprite_active_page?0x5FU:0x57U);
#else
    pl_prepare_actors(0);
    sms2msx_vdp_upload_ram_atomic(0xA800UL,color_shadow,(uint8_t)(packed.written*16U));
    sms2msx_vdp_upload_ram_atomic(0xAA00UL,sat_shadow,(PL_PLAYABLE_SPRITES+1U)*4U);
#endif
#ifdef PL_EGG_PLAYABLE
#asm
    di
    in a,(099h)
#endasm
#endif
    sms2msx_vdp_write_register(23,0);
    sms2msx_vdp_unblank();
    sms2msx_vdp_write_register(1,0xe2);
#ifdef PL_EGG_PLAYABLE
#asm
    ei
#endasm
#endif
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
#ifdef PL_B2_LIVE
        pl_b2_live_report(&b2_live);
#ifdef PL_EGG_PLAYABLE
        RESULT[35]=pl_preview_egg_state;
        RESULT[36]=pl_preview_egg_y;
        RESULT[37]=pl_preview_egg_outcome;
        RESULT[38]=pl_preview_egg_falls;
        if(pl_preview_round_won) {
            RESULT[39]=2U;
            bg_anim_upload_sections=0U;
            pl_ending_begin(pixel);
            while(!pl_ending_done) {
                ++frame_count;
                pl_ending_step();
                pl_prepare_actors(pixel);
                present_playable_frame(pixel,0U,pl_ending_address,pl_ending_bytes,pl_ending_size);
            }
            RESULT[10]=(uint8_t)line_overrun;
            RESULT[11]=(uint8_t)(line_overrun>>8);
            RESULT[39]=3U;
            if(pl_round_number==1U) {
                for(i=0U;i<8U;++i) wait_vblank();
                pl_round_number=2U;
                goto reset_round;
            }
            for(;;) wait_vblank();
        }
        if(pl_preview_round_lost) {
            --pl_round_lives;
            RESULT[39]=1U;
            wait_vblank();
#asm
            di
#endasm
            sms2msx_vdp_write_register(7,pl_round_lives ? 0x08U : 0x06U);
#asm
            ei
#endasm
            /* B007: the SMS miss handler waits for 240 subsequent services.
             * This port services the frozen scene once per VBlank. */
            for(pl_miss_ticks=240U;pl_miss_ticks;--pl_miss_ticks)
                wait_vblank();
            if(pl_round_lives) goto reset_round;

            /* Game over waits for a fresh press and consumes its release. */
            while(read_jump()) wait_vblank();
            while(!read_jump()) wait_vblank();
            while(read_jump()) wait_vblank();
            pl_round_lives=3U;
            pl_round_number=1U;
            pl_round_score_bcd[0]=pl_round_score_bcd[1]=pl_round_score_bcd[2]=0U;
            goto reset_round;
        }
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
