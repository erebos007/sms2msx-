#if defined(PL_MUTABLE_BANKED) && defined(PL_EGG_PLAYABLE)
#pragma bank 7
#elif defined(PL_MUTABLE_BANKED)
#pragma bank 4
#endif
#include "button2_live.h"
#include "level01_results.h"
#ifdef PL_EGG_PLAYABLE
#include "egg_preview.h"
#include "gangow_level.h"
#include "moving_blocks.h"
#include "round_bonus.h"

/* Original Collide_BlockIX compares unsigned byte endpoints. */
static uint8_t overlaps(uint8_t start,uint8_t end,uint8_t low,uint8_t high)
{
    return start<low ? end>=low : start<high;
}

static uint8_t block_touches_actor(uint8_t x,uint8_t y,uint8_t actor_x,uint8_t actor_y)
{
    return (uint8_t)(overlaps(x,(uint8_t)(x+16U),
                              (uint8_t)(actor_x-7U),(uint8_t)(actor_x+7U)) &&
                     overlaps(y,(uint8_t)(y+16U),
                              (uint8_t)(actor_y-14U),actor_y));
}

static void apply_overlay(pl_b2_live *ctx,const pl_b2_terrain_write *write)
{
    uint16_t pos=(uint16_t)write->y*PL_WORLD_WIDTH+write->x;
    const uint8_t *pnt=ctx->terrain.world->world_pnt+pos;
    uint8_t art[4];
    /* Blocks 04/0C and 05/0D share pattern IDs. */
    art[0]=pnt[0]; art[1]=pnt[1];
    art[2]=pnt[PL_WORLD_WIDTH]; art[3]=pnt[PL_WORLD_WIDTH+1U];
    ctx->last_status=pl_terrain_world_set2x2(&ctx->terrain,write->x,write->y,
        ctx->scheduler->scroll_row,write->class_value,art);
}

static uint8_t begin_action(pl_b2_live *ctx,pl_h24_world_reader *reader)
{
    pl_c0_world_coord cell;
    pl_b2_terrain_write immediate;
    uint8_t action=pl_h24_live_target(&ctx->queued,reader,&cell);
    uint8_t class_value;
    if(!action) return PL_H24_NONE;
    class_value=reader->classes[(uint16_t)cell.y*PL_WORLD_WIDTH+cell.x];
    if(action==PL_H24_CLASS20)
        return pl_b2_request_natural20(&ctx->b2,class_value,cell.x,cell.y,1U)?
            action:PL_H24_NONE;
    if(action==PL_H24_CLASS40 && class_value==0x40U)
        return pl_blocks_begin(cell.x,cell.y,PL_BLOCK_FALL_START,0)?
            action:PL_H24_NONE;
    if(action==PL_H24_CLASS80 && class_value==0x80U) {
        /* $0F8E checks the macrocell shifted up by one tile row. */
        uint8_t y=(uint8_t)((uint16_t)cell.y*8U-ctx->queued_scroll_px-8U);
        if(((ctx->queued_egg_roll+2U)&0x0cU) ||
           !block_touches_actor((uint8_t)(cell.x*8U),y,ctx->queued_egg_x,
               (uint8_t)(ctx->queued_egg_y-ctx->queued_scroll_px))) return PL_H24_NONE;
    } else if(action!=PL_H24_A0 || class_value!=0xa0U) return PL_H24_NONE;
    if(!pl_b2_request(&ctx->b2,class_value,cell.x,cell.y,1U,&immediate))
        return PL_H24_NONE;
    apply_overlay(ctx,&immediate);
    return action;
}
#endif

void pl_b2_live_init(pl_b2_live *ctx,uint8_t *classes,
    pl_world_collision *world,pl_pnt_dirty_queue *dirty,
    pl_pnt_frame_scheduler *scheduler,const uint8_t *art20)
{
 if(!ctx)return;
 pl_b2_init(&ctx->b2);
 ctx->terrain.classes=classes;ctx->terrain.world=world;
 ctx->terrain.dirty=dirty;ctx->scheduler=scheduler;
 ctx->art20=art20;
 ctx->a_last=ctx->b_last=ctx->pending=ctx->edges=ctx->accepted=0;
 ctx->phases=ctx->dropped=ctx->unsupported=0;
 ctx->last_action=ctx->last_status=0;
#ifdef PL_EGG_PLAYABLE
 pl_blocks_reset();
#endif
}
void pl_b2_live_step(pl_b2_live *ctx,uint8_t button1_down,
    uint8_t button2_down,uint8_t contact_ready,
    uint8_t player_x,uint16_t player_y,uint8_t facing_right,
    uint16_t scroll_px)
{
 uint8_t a,b,edged,a_edge;
 pl_b2_terrain_write writes[PL_B2_MAX_WRITES];
 uint8_t count,i;
 if(!ctx||!ctx->scheduler||!ctx->terrain.classes||!ctx->art20)return;
 a=(uint8_t)(button1_down!=0);
 b=(uint8_t)(button2_down!=0);
 a_edge=(uint8_t)(a&&!ctx->a_last);
 edged=(uint8_t)(b&&!ctx->b_last);
 ctx->a_last=a; ctx->b_last=b;
 if(edged) {
   ++ctx->edges;
   if(!a_edge && contact_ready && !ctx->pending &&
      scroll_px<=PL_WORLD_MAX_SCROLL_ROW*8U && (scroll_px&7U)==0U &&
      player_y>=scroll_px && (uint16_t)(player_y-scroll_px)<192U) {
     ctx->queued_scroll_px=scroll_px;
     ctx->queued.actor_state=2U; /* provisional state adapter */
     ctx->queued.button1_edge=0U;
     ctx->queued.button2_edge=1U;
     ctx->queued.player_x=player_x;
     ctx->queued.player_y=(uint8_t)(player_y-scroll_px);
     ctx->queued.field21=(uint8_t)(facing_right!=0);
     ctx->queued.scroll_c15b=(uint8_t)(scroll_px%224U);
     ctx->queued.c19c=0U; /* current MSX gameplay has no E0 mode */
#ifdef PL_EGG_PLAYABLE
     ctx->queued_egg_x=pl_preview_egg_x;
     ctx->queued_egg_y=pl_preview_egg_world_y;
     ctx->queued_egg_roll=pl_preview_egg_roll_high();
#endif
     ctx->pending=1U;
   } else ++ctx->dropped;
 }
 /* Preserve the input edge until the in-flight row transaction commits.
  * Do not write mutable WORLD while scheduler.pending is nonzero. */
 if(ctx->scheduler->pending)return;
#ifdef PL_EGG_PLAYABLE
 if(ctx->b2.class80.active || ctx->b2.classa0.active) {
    count=pl_b2_service(&ctx->b2,PL_B2_TICK_OVERLAYS,writes);
    for(i=0;i<count;++i) {
        uint8_t x=(uint8_t)(writes[i].x*8U);
        uint8_t y=(uint8_t)((uint16_t)writes[i].y*8U-scroll_px);
        apply_overlay(ctx,&writes[i]);
        if(writes[i].effect==PL_B2_EFFECT_OVERLAY80) {
            if(block_touches_actor(x,y,pl_preview_egg_x,
                                  (uint8_t)(pl_preview_egg_world_y-scroll_px)))
                pl_preview_round_lost=1U;
        } else if(block_touches_actor(x,y,player_x,(uint8_t)(player_y-scroll_px)))
            pl_level_player_begin_hit();
    }
 }
#endif
 if(ctx->pending) {
    pl_h24_world_reader reader;
#ifndef PL_EGG_PLAYABLE
    pl_h24_result result;
#endif
    uint8_t action;
    ctx->pending=0;
    reader.classes=ctx->terrain.classes;
    reader.invalid_read=0;
    if(!pl_sms_make_anchor(ctx->queued_scroll_px,ctx->queued.scroll_c15b,&reader.anchor)) {
       ++ctx->dropped;
    } else {
       /* Resolve the press against its original SCREEN-to-WORLD mapping.
        * Terrain writes below use the current scheduler row for display. */
#ifdef PL_EGG_PLAYABLE
       action=begin_action(ctx,&reader);
#else
       action=pl_h24_begin_world_natural20(&ctx->queued,&reader,
                                               &ctx->b2,&result);
#endif
       ctx->last_action=action;
#ifdef PL_EGG_PLAYABLE
       if(action) ++ctx->accepted;
#else
       if(action==PL_H24_CLASS20) ++ctx->accepted;
       else if(action) ++ctx->unsupported;
#endif
       else ++ctx->dropped;
    }
 }
#ifdef PL_EGG_PLAYABLE
 if(!ctx->b2.natural20.active)return;
#endif
 count=pl_b2_service(&ctx->b2,PL_B2_TICK_NATURAL20,writes);
 for(i=0;i<count;++i) {
    if(writes[i].effect!=PL_B2_EFFECT_NATURAL20)continue;
    ctx->last_status=pl_terrain_world_set2x2(&ctx->terrain,
        writes[i].x,writes[i].y,ctx->scheduler->scroll_row,
        writes[i].class_value,ctx->art20+(uint8_t)(4U*(writes[i].phase-1U)));
    if(ctx->last_status&PL_TERRAIN_APPLY_OK) {
        ++ctx->phases;
#ifdef PL_EGG_PLAYABLE
        if(writes[i].phase==6U) pl_round_bonus_reveal(writes[i].x,writes[i].y);
#endif
    }
 }
}

/* GTTRIG A=3 joystick1 B; SNSMAT row6 bit1 is CTRL (layout-invariant).
 * This provides an actual MSX keyboard Button2 alternative, not a synthetic
 * state flag. Never modify PSG R7/R15 direction bits. */
static uint8_t pl_read_bios_b(void) {
#ifdef PL_B2_LIVE_HOST_TEST
    return 0U;
#else
#asm
    ld a,3
    call 00d8h
    or a
    jr nz, pl_b2_live_key_pressed
    ld a,6
    call 0141h
    bit 1,a
    jr z, pl_b2_live_key_pressed
    xor a
    jr pl_b2_live_key_done
pl_b2_live_key_pressed:
    ld a,0ffh
pl_b2_live_key_done:
    ld l,a
#endasm
#endif
}
void pl_b2_live_step_bios(pl_b2_live *ctx,uint8_t button1_down,
    uint8_t contact_ready,uint8_t player_x,uint16_t player_y,
    uint8_t facing_right,uint16_t scroll_px)
{
 uint8_t raw=pl_read_bios_b();
 pl_b2_live_step(ctx,button1_down,raw,contact_ready,
                 player_x,player_y,facing_right,scroll_px);
}
void pl_b2_live_report(const pl_b2_live *ctx)
{
 volatile uint8_t *r=pl_level01_results;
 if(!ctx)return;
 r[40]=ctx->edges;r[41]=ctx->accepted;r[42]=ctx->phases;
 r[43]=ctx->last_action;r[44]=ctx->dropped;r[45]=ctx->unsupported;
 r[46]=ctx->pending;r[47]=ctx->last_status;
}
