#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "button2_terrain_diagnostic.h"
/* Strictly optional synthetic diagnostic; does not read Button2 input, nor
 * claim to duplicate original H23 triggering geometry. It exercises the
 * production state kernel + WORLD/PNT as source-derived graphics are staged. */
void pl_b2_diag_init(pl_b2_diagnostic *ctx,uint8_t *classes,
                     pl_world_collision *world,pl_pnt_dirty_queue *dirty,
                     pl_pnt_frame_scheduler *scheduler,const uint8_t *class20,
                     const uint8_t *class40)
{
 ctx->terrain.classes=classes;ctx->terrain.world=world;
 ctx->terrain.dirty=dirty;ctx->scheduler=scheduler;
 ctx->class20_art=class20;ctx->class40_art=class40;
 ctx->started=ctx->class20_changes=ctx->class40_changes=ctx->final_restore=0U;
}
void pl_b2_diag_step(pl_b2_diagnostic *ctx)
{
 uint8_t count,i,restore_eligible;
 pl_b2_terrain_write writes[PL_B2_MAX_WRITES];
 if(!ctx || !ctx->scheduler || ctx->scheduler->pending) return;
 if(!ctx->started) {
   if(ctx->scheduler->scroll_row<43U ||
      ctx->terrain.classes[50U*32U+4U]!=0x20U ||
      ctx->terrain.classes[66U*32U+10U]!=0x40U) return;
   pl_b2_init(&ctx->state);
   if(!pl_b2_request_natural20(&ctx->state,0x20U,4U,50U,1U)) return;
   if(!pl_b2_request(&ctx->state,0x40U,10U,66U,1U,&writes[0]))return;
   ctx->started=1U;
 }
 restore_eligible=(uint8_t)(ctx->state.actors[0].state==PL_B2_ACTOR_FINAL);
 count=pl_b2_service(&ctx->state,PL_B2_TICK_NATURAL20|PL_B2_TICK_ACTORS,writes);
 for(i=0U;i<count;++i) {
    const uint8_t *gfx;
    if(writes[i].effect==PL_B2_EFFECT_NATURAL20) {
      gfx=ctx->class20_art+(uint8_t)(4U*(writes[i].phase-1U));
      ++ctx->class20_changes;
    } else if(writes[i].effect==PL_B2_EFFECT_CLEAR40) {
      gfx=ctx->class40_art+(uint8_t)(4U*(writes[i].phase-1U));
      ++ctx->class40_changes;
    } else continue;
    pl_terrain_world_set2x2(&ctx->terrain,writes[i].x,writes[i].y,
                            ctx->scheduler->scroll_row,writes[i].class_value,gfx);
 }
 /* The real original geometry gate is still unknown. For this controlled
  * harness only, simulate the exercised H19 successful state25 branch. */
 if(restore_eligible && !ctx->final_restore) {
   if(pl_b2_restore_actor40(&ctx->state,0U,1U,&writes[0])) {
     pl_terrain_world_set2x2(&ctx->terrain,writes[0].x,writes[0].y,
                             ctx->scheduler->scroll_row,0x40U,ctx->class40_art+8U);
     ++ctx->class40_changes;
     ctx->final_restore=1U;
   }
 }
 { volatile uint8_t *r=(volatile uint8_t *)0xD800;
   r[28]=ctx->class20_changes;
   r[29]=ctx->terrain.classes[50U*32U+4U];
   r[30]=ctx->terrain.world->world_pnt[50U*32U+4U];
   r[31]=ctx->class40_changes;
   r[32]=ctx->terrain.classes[66U*32U+10U];
   r[33]=ctx->terrain.world->world_pnt[66U*32U+10U];
   r[34]=(uint8_t)(ctx->started && ctx->class20_changes==6U &&
                   ctx->class40_changes==3U && ctx->final_restore);
 }

}