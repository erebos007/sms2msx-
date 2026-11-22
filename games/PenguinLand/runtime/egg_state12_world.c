#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "egg_state12_world.h"
uint8_t pl_egg12_world_class(uint8_t x,uint8_t y,void *context)
{
    pl_egg12_world *w=(pl_egg12_world *)context;
    uint16_t world_y;
    uint8_t klass;
    if(!w || !w->classes)return 0U;
    /* 0744h: Y>=C0 returns 0 without reading name table. */
    if(y>=0xc0U)return 0U;
    world_y=(uint16_t)(w->scroll_px+y);
    if(world_y>=880U) {
        w->invalid_read=1U;
        return 0U;
    }
    klass=(uint8_t)(w->classes[(world_y>>3)*32U+(x>>3)]&0xF0U);
    /* 0744: stores C2A6=E0 on every E0 read, even if C19C masks it. */
    if(klass==0xe0U) {
        w->saw_e0=1U;
        if(w->c19c!=0U)return 0U;
    }
    return klass;
}
uint8_t pl_egg12_probe_world(uint8_t egg_state,uint8_t screen_x,
    uint8_t screen_y,pl_egg12_world *world,
    const pl_egg12_actor_slot *actors,pl_egg12_decision *decision)
{
    uint8_t route;
    if(!world||!world->classes||!decision)return PL_EGG12_INVALID;
    world->saw_e0=world->invalid_read=0U;
    route=pl_egg12_probe(egg_state,screen_x,screen_y,
                          pl_egg12_world_class,world,actors,decision);
    if(world->invalid_read && route!=PL_EGG12_INVALID) {
        decision->route=PL_EGG12_UNKNOWN;
        return PL_EGG12_UNKNOWN;
    }
    return route;
}