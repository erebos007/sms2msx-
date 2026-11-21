#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "terrain_c0_diagnostic.h"
void pl_c0_diag_step(pl_c0_diag *ctx,uint16_t frame_count)
{
    pl_pnt_frame_scheduler *scheduler;
    if(!ctx || !ctx->adapter.logical_classes || !ctx->phase_graphics) return;
    scheduler=ctx->scheduler;
    if(!scheduler || scheduler->pending) return;
    if(!ctx->started && frame_count>=40U &&
       scheduler->scroll_row>=27U && scheduler->scroll_row<=50U &&
       ctx->adapter.logical_classes[50U*32U+2U]==0xc0U) {
        uint16_t abs_scroll=(uint16_t)scheduler->scroll_row*8U;
        uint8_t sms_scroll=(uint8_t)(abs_scroll%224U);
        uint8_t sms_y=(uint8_t)((50U-scheduler->scroll_row)*8U);
        uint16_t sms_addr=pl_sms_name_address_0766(16U,sms_y,sms_scroll);
        pl_sms_world_anchor anchor;
        pl_c0_world_coord target;
        if(sms_addr!=PL_SMS_NAME_INVALID &&
           pl_sms_make_anchor(abs_scroll,sms_scroll,&anchor) &&
           pl_c0_name_to_world(sms_addr,&anchor,&target) &&
           target.x==2U && target.y==50U)
            ctx->started=pl_c0_event_enqueue(&ctx->event,sms_addr);
    }
    if(ctx->started && ctx->event.tag) {
        pl_c0_transition phase;
        pl_c0_event_service(&ctx->event,&phase);
        if(phase.changed) {
            uint8_t ids[4],offset,i;
            offset=(uint8_t)((phase.phase==1U)?
                    (16U+4U*(frame_count&3U)):
                    (4U*(5U-phase.phase)));
            for(i=0;i<4U;++i) ids[i]=ctx->phase_graphics[offset+i];
            ctx->last_status=pl_c0_world_apply(&ctx->adapter,2U,50U,
                                        scheduler->scroll_row,&phase,ids);
            ++ctx->phase_count;
        }
    }
}
