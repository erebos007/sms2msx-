#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "button2_live.h"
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
     ctx->pending=1U;
   } else ++ctx->dropped;
 }
 /* Preserve the input edge until the in-flight row transaction commits.
  * Do not write mutable WORLD while scheduler.pending is nonzero. */
 if(ctx->scheduler->pending)return;
 if(ctx->pending) {
    pl_h24_world_reader reader;
    pl_h24_result result;
    uint8_t action;
    ctx->pending=0;
    reader.classes=ctx->terrain.classes;
    reader.invalid_read=0;
    if(ctx->queued_scroll_px!=scroll_px ||
       !pl_sms_make_anchor(ctx->queued_scroll_px,ctx->queued.scroll_c15b,&reader.anchor)) {
       ++ctx->dropped;
    } else {
       /* Preserve the press-epoch position and first/neighbor geometry.
        * A new scroll epoch requires rechecking the same physical anchor;
        * we drop rather than mutate the wrong WORLD row. */
       action=pl_h24_begin_world_natural20(&ctx->queued,&reader,
                                               &ctx->b2,&result);
       ctx->last_action=action;
       if(action==PL_H24_CLASS20) ++ctx->accepted;
       else if(action) ++ctx->unsupported;
       else ++ctx->dropped;
    }
 }
 /* Only the H23 timer is enabled in live gameplay. The C0 egg path,
  * H19 state25 restoration and actor-specific collision remain separate. */
 count=pl_b2_service(&ctx->b2,PL_B2_TICK_NATURAL20,writes);
 for(i=0;i<count;++i) {
    if(writes[i].effect!=PL_B2_EFFECT_NATURAL20)continue;
    ctx->last_status=pl_terrain_world_set2x2(&ctx->terrain,
        writes[i].x,writes[i].y,ctx->scheduler->scroll_row,
        writes[i].class_value,ctx->art20+(uint8_t)(4U*(writes[i].phase-1U)));
    if(ctx->last_status&PL_TERRAIN_APPLY_OK) ++ctx->phases;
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
 volatile uint8_t *r=(volatile uint8_t*)0xD800;
 if(!ctx)return;
 r[40]=ctx->edges;r[41]=ctx->accepted;r[42]=ctx->phases;
 r[43]=ctx->last_action;r[44]=ctx->dropped;r[45]=ctx->unsupported;
 r[46]=ctx->pending;r[47]=ctx->last_status;
}