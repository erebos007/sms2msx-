#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "button2_terrain.h"

#ifdef PL_EGG_PLAYABLE
/* The current MSX2 loop services gameplay about 19 times per second.
 * Four services keep the six phases close to the SMS elapsed time. */
#define PL_B2_NATURAL20_PHASE_TICKS 4U
#else
#define PL_B2_NATURAL20_PHASE_TICKS 12U
#endif
static uint8_t valid_cell(uint8_t x,uint8_t y)
{ return (uint8_t)(x<=30U && y<=108U && !(x&1U) && !(y&1U)); }
void pl_b2_init(pl_b2_terrain_state *s)
{
    uint8_t i;
    if(!s) return;
    s->class80.active=s->class80.timer=0U;
    s->classa0.active=s->classa0.timer=0U;
    s->natural20.active=s->natural20.timer=s->natural20.phase=0U;
    for(i=0;i<PL_B2_MAX_ACTORS;++i) {
        s->actors[i].state=s->actors[i].timer=0U;
        s->actors[i].intermediate_written=0U;
    }
}
uint8_t pl_b2_request(pl_b2_terrain_state *s,uint8_t source_class,
    uint8_t x,uint8_t y,uint8_t guards_passed,pl_b2_terrain_write *immediate)
{
    pl_b2_overlay *o;
    uint8_t i;
    if(immediate) immediate->effect=immediate->phase=0U;
    if(!s || !guards_passed || !valid_cell(x,y)) return 0U;
    if(source_class==0x40U) {
        for(i=0;i<PL_B2_MAX_ACTORS;++i) {
            if(s->actors[i].state==PL_B2_ACTOR_FREE) {
                s->actors[i].state=PL_B2_ACTOR_SETUP;
                s->actors[i].timer=s->actors[i].intermediate_written=0U;
                s->actors[i].x=x; s->actors[i].y=y;
                return 1U;
            }
        }
        return 0U;
    }
    if(!immediate) return 0U;
    if(source_class==0x80U) o=&s->class80;
    else if(source_class==0xa0U) o=&s->classa0;
    else return 0U;
    if(o->active) return 0U;
    o->active=1U; o->timer=32U;o->x=x;o->y=y;
    immediate->x=x;immediate->y=y;
    immediate->class_value=(uint8_t)(source_class+0x10U);
    immediate->effect=(source_class==0x80U)?
         PL_B2_EFFECT_OVERLAY80:PL_B2_EFFECT_OVERLAYA0;
    return 1U;
}
uint8_t pl_b2_request_natural20(pl_b2_terrain_state *s,uint8_t source_class,
                                 uint8_t x,uint8_t y,uint8_t guards_passed)
{
    if(!s||!guards_passed||source_class!=0x20U||!valid_cell(x,y)
       ||s->natural20.active) return 0U;
    s->natural20.active=1U;s->natural20.timer=3U;
    s->natural20.phase=0U;s->natural20.x=x;s->natural20.y=y;
    return 1U;
}
static uint8_t service_overlay(pl_b2_overlay *o,uint8_t restore,uint8_t effect,
                               pl_b2_terrain_write *w)
{
    if(!o->active) return 0U;
    if(--o->timer) return 0U;
    o->active=0U;w->x=o->x;w->y=o->y;
    w->class_value=restore;w->effect=effect;w->phase=0U;
    return 1U;
}
uint8_t pl_b2_service(pl_b2_terrain_state *s,uint8_t paths,
                      pl_b2_terrain_write writes[PL_B2_MAX_WRITES])
{
    uint8_t count=0U,i;
    if(!s||!writes) return 0U;
    if(paths&PL_B2_TICK_OVERLAYS) {
        count=(uint8_t)(count+service_overlay(&s->class80,0x80U,
                      PL_B2_EFFECT_OVERLAY80,&writes[count]));
        count=(uint8_t)(count+service_overlay(&s->classa0,0xa0U,
                      PL_B2_EFFECT_OVERLAYA0,&writes[count]));
    }
    if(paths&PL_B2_TICK_ACTORS) {
        for(i=0;i<PL_B2_MAX_ACTORS;++i) {
            pl_b2_actor *a=&s->actors[i];
            if(a->state==PL_B2_ACTOR_SETUP) {
                a->state=PL_B2_ACTOR_ACTIVE;a->timer=64U;
            } else if(a->state==PL_B2_ACTOR_ACTIVE) {
                --a->timer;
                if(!a->intermediate_written) {
                    /* Observed frame1499; writer PC not identified in H19. */
                    a->intermediate_written=1U;
                    writes[count].x=a->x;writes[count].y=a->y;
                    writes[count].class_value=0x60U;
                    writes[count].effect=PL_B2_EFFECT_CLEAR40;
                    writes[count].phase=1U;
                    ++count;
                }
                if(!a->timer) {
                    a->state=PL_B2_ACTOR_FINAL;
                    writes[count].x=a->x;writes[count].y=a->y;
                    writes[count].class_value=0U;
                    writes[count].effect=PL_B2_EFFECT_CLEAR40;
                    writes[count].phase=2U;
                    ++count;
                }
            }
        }
    }
    if((paths&PL_B2_TICK_NATURAL20)&&s->natural20.active) {
        pl_b2_natural20 *n=&s->natural20;
        if(!--n->timer) {
            ++n->phase;
            writes[count].x=n->x;writes[count].y=n->y;
            writes[count].class_value=(uint8_t)(n->phase<=4U?0x60U:0U);
            writes[count].effect=PL_B2_EFFECT_NATURAL20;
            writes[count].phase=n->phase;
            ++count;
            if(n->phase==6U) n->active=0U;
            else n->timer=PL_B2_NATURAL20_PHASE_TICKS;
        }
    }
    return count;
}
uint8_t pl_b2_restore_actor40(pl_b2_terrain_state *s,uint8_t slot,
                              uint8_t gate,pl_b2_terrain_write *out)
{
    pl_b2_actor *a;
    if(!s||!gate||!out||slot>=PL_B2_MAX_ACTORS) return 0U;
    a=&s->actors[slot];
    if(a->state!=PL_B2_ACTOR_FINAL) return 0U;
    out->x=a->x;out->y=a->y;out->class_value=0x40U;
    out->effect=PL_B2_EFFECT_CLEAR40;out->phase=3U;
    a->state=PL_B2_ACTOR_FREE;a->timer=0U;a->intermediate_written=0U;
    return 1U;
}
uint8_t pl_b2_retire_actor(pl_b2_terrain_state *s,uint8_t slot)
{
    if(!s||slot>=PL_B2_MAX_ACTORS||
       s->actors[slot].state!=PL_B2_ACTOR_FINAL) return 0U;
    s->actors[slot].state=PL_B2_ACTOR_FREE;
    s->actors[slot].timer=s->actors[slot].intermediate_written=0U;
    return 1U;
}