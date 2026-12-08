#ifdef PL_MUTABLE_BANKED
#pragma bank 7
#endif
#include "gangow_actor.h"
#include <string.h>

static uint8_t overlaps(uint8_t start,uint8_t end,uint8_t low,uint8_t high)
{
    return start<low ? end>=low : start<high;
}

static uint8_t touches(const pl_gangow_actor *actor,uint8_t x,uint8_t y)
{
    uint8_t gx=(uint8_t)(actor->ground.x_fp>>8),gy=actor->ground.screen_y;
    return overlaps((uint8_t)(gy-13U),(uint8_t)(gy-2U),(uint8_t)(y-14U),y) &&
           overlaps((uint8_t)(gx-8U),(uint8_t)(gx+8U),(uint8_t)(x-7U),(uint8_t)(x+7U));
}

static uint8_t probe(const pl_gangow_actor *actor,int8_t dx,int8_t dy,
    pl_gangow_tile_fn tile,void *ctx)
{
    return tile((uint8_t)((actor->ground.x_fp>>8)+dx),
                (uint8_t)(actor->ground.screen_y+dy),ctx)&0xe0U;
}

void pl_gangow_spawn(pl_gangow_actor *actor,uint8_t x,uint8_t y,
    uint8_t direction,uint8_t dormant)
{
    pl_gangow_timed *timed=&actor->ground.timed;
    memset(actor,0,sizeof(*actor));
    actor->active=1U;
    actor->dormant=dormant;
    actor->ground.x_fp=(uint16_t)x<<8;
    actor->ground.screen_y=y;
    timed->direction=direction;
    timed->descriptor=0x2c83U;
    timed->state=2U;
    timed->frame_limit=2U;
    timed->frame_period=8U;
    timed->timer33=0x40U;
}

void pl_gangow_scroll(pl_gangow_actor *actor,uint8_t pixels)
{
    if(!actor->active) return;
    if(actor->ground.screen_y<pixels) {
        actor->active=0U;
        return;
    }
    actor->ground.screen_y-=pixels;
    if(actor->ground.screen_y<0xc8U) actor->dormant=0U;
}

void pl_gangow_splash(pl_gangow_actor *actor)
{
    pl_gangow_timed *timed=&actor->ground.timed;
    timed->descriptor=0x2c93U;
    timed->animation_frame=timed->animation_clock=0U;
    timed->frame_limit=2U;
    timed->frame_period=0x0cU;
    timed->timer33=0x80U;
    timed->state=3U;
}

pl_gangow_effect pl_gangow_tick(pl_gangow_actor *actor,
    uint8_t player_x,uint8_t player_y,uint8_t player_walking,uint8_t player_busy,
    uint8_t egg_x,uint8_t egg_y,pl_gangow_tile_fn tile,void *ctx)
{
    pl_gangow_timed *timed=&actor->ground.timed;
    pl_gangow_effect outcome=PL_GANGOW_NO_EFFECT;

    if(!actor->active || actor->dormant) return PL_GANGOW_NO_EFFECT;
    if(!actor->ground.screen_y || actor->ground.screen_y>=0xc8U) {
        actor->active=0U;
        return PL_GANGOW_NO_EFFECT;
    }
    if(!probe(actor,-5,1,tile,ctx) && !probe(actor,4,1,tile,ctx)) {
        actor->ground.screen_y+=2U;
        return touches(actor,egg_x,egg_y) ? PL_GANGOW_EGG_LOST : PL_GANGOW_NO_EFFECT;
    }

    if(actor->ground.cooldown58) --actor->ground.cooldown58;
    if(timed->state!=3U && probe(actor,0,-8,tile,ctx)) pl_gangow_splash(actor);
    if(timed->state<3U) {
        actor->contact_phase=(uint8_t)~actor->contact_phase;
        if(actor->contact_phase) {
            if(player_walking && !player_busy && touches(actor,player_x,player_y))
                outcome=timed->direction ? PL_GANGOW_PLAYER_TURN_RIGHT : PL_GANGOW_PLAYER_TURN_LEFT;
        } else if(touches(actor,egg_x,egg_y)) {
            if(probe(actor,timed->direction?29:-29,-8,tile,ctx))
                outcome=PL_GANGOW_EGG_LOST;
            else
                outcome=timed->direction ? PL_GANGOW_EGG_PUSH_RIGHT : PL_GANGOW_EGG_PUSH_LEFT;
        }
        if(outcome!=PL_GANGOW_NO_EFFECT && outcome!=PL_GANGOW_EGG_LOST) {
            timed->state=4U;
            timed->descriptor=timed->direction?0x2c89U:0x2c87U;
            timed->animation_frame=0U;
            timed->animation_clock=0x20U;
        }
    }

    actor->ground.screen_y&=0xf0U;
    if(timed->state==3U) {
        if(++timed->animation_clock>=timed->frame_period) {
            timed->animation_clock=0U;
            if(++timed->animation_frame>=timed->frame_limit) timed->animation_frame=0U;
        }
        if(!(--timed->timer33)) {
            actor->active=0U;
            return PL_GANGOW_AWARD;
        }
    } else {
        pl_gangow_step_ground(&actor->ground,player_x,player_y,egg_x,egg_y,tile,ctx);
    }
    return outcome;
}
