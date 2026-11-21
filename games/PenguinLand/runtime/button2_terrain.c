#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "button2_terrain.h"

static uint8_t valid_cell(uint8_t x, uint8_t y)
{
    return (uint8_t)(x<=30U && y<=108U && (x&1U)==0U && (y&1U)==0U);
}

void pl_b2_init(pl_b2_terrain_state *s)
{
    uint8_t i;
    if(!s) return;
    s->class80.active=0U; s->class80.timer=0U;
    s->classa0.active=0U; s->classa0.timer=0U;
    for(i=0U;i<PL_B2_MAX_ACTORS;++i) {
        s->actors[i].state=PL_B2_ACTOR_FREE;
        s->actors[i].timer=0U;
    }
}

uint8_t pl_b2_request(pl_b2_terrain_state *s, uint8_t source_class,
                      uint8_t x, uint8_t y, uint8_t guards_passed,
                      pl_b2_terrain_write *immediate)
{
    pl_b2_overlay *overlay;
    uint8_t i;
    if(immediate) immediate->effect=0U;
    if(!s || !guards_passed || !valid_cell(x,y)) return 0U;
    if(source_class==0x40U) {
        for(i=0U;i<PL_B2_MAX_ACTORS;++i) {
            if(s->actors[i].state==PL_B2_ACTOR_FREE) {
                s->actors[i].state=PL_B2_ACTOR_SETUP;
                s->actors[i].timer=0U;
                s->actors[i].x=x; s->actors[i].y=y;
                return 1U;
            }
        }
        return 0U;
    }
    if(!immediate) return 0U;
    if(source_class==0x80U) overlay=&s->class80;
    else if(source_class==0xa0U) overlay=&s->classa0;
    else return 0U;
    if(overlay->active) return 0U;
    overlay->active=1U; overlay->timer=32U;
    overlay->x=x; overlay->y=y;
    immediate->x=x; immediate->y=y;
    immediate->class_value=(uint8_t)(source_class+0x10U);
    immediate->effect=(source_class==0x80U) ?
                         PL_B2_EFFECT_OVERLAY80:PL_B2_EFFECT_OVERLAYA0;
    return 1U;
}

static uint8_t service_overlay(pl_b2_overlay *overlay, uint8_t restore,
                               uint8_t kind, pl_b2_terrain_write *effect)
{
    if(!overlay->active) return 0U;
    if(--overlay->timer) return 0U;
    overlay->active=0U;
    effect->x=overlay->x; effect->y=overlay->y;
    effect->class_value=restore; effect->effect=kind;
    return 1U;
}

uint8_t pl_b2_service(pl_b2_terrain_state *s, uint8_t serviced_paths,
                      pl_b2_terrain_write writes[PL_B2_MAX_WRITES])
{
    uint8_t count=0U,i;
    if(!s || !writes) return 0U;
    if(serviced_paths & PL_B2_TICK_OVERLAYS) {
        count=(uint8_t)(count+service_overlay(&s->class80,0x80U,
                      PL_B2_EFFECT_OVERLAY80,&writes[count]));
        count=(uint8_t)(count+service_overlay(&s->classa0,0xa0U,
                      PL_B2_EFFECT_OVERLAYA0,&writes[count]));
    }
    if(serviced_paths & PL_B2_TICK_ACTORS) {
        for(i=0U;i<PL_B2_MAX_ACTORS;++i) {
            pl_b2_actor *actor=&s->actors[i];
            if(actor->state==PL_B2_ACTOR_SETUP) {
                actor->state=PL_B2_ACTOR_ACTIVE;
                actor->timer=64U;
            } else if(actor->state==PL_B2_ACTOR_ACTIVE) {
                if(!--actor->timer) {
                    actor->state=PL_B2_ACTOR_FINAL;
                    writes[count].x=actor->x; writes[count].y=actor->y;
                    writes[count].class_value=0U;
                    writes[count].effect=PL_B2_EFFECT_CLEAR40;
                    ++count;
                }
            }
        }
    }
    return count;
}

uint8_t pl_b2_retire_actor(pl_b2_terrain_state *s, uint8_t slot)
{
    if(!s || slot>=PL_B2_MAX_ACTORS ||
       s->actors[slot].state!=PL_B2_ACTOR_FINAL) return 0U;
    s->actors[slot].state=PL_B2_ACTOR_FREE;
    s->actors[slot].timer=0U;
    return 1U;
}