#include <assert.h>
#include <stdio.h>
#include "gangow_actor.h"

typedef struct {
    uint8_t floor,wall,ceiling;
} ground_shape;

static uint8_t class_at(uint8_t x,uint8_t y,void *ctx)
{
    ground_shape *g=ctx;
    if((g->floor && y==81U) || (g->wall && x==109U && y==72U) ||
       (g->ceiling && x==80U && y==72U)) return 0x20U;
    return 0U;
}

int main(void)
{
    pl_gangow_actor a;
    ground_shape map={1U,0U,0U};
    unsigned i;

    pl_gangow_spawn(&a,80U,208U,1U,1U);
    assert(a.active && a.dormant && a.ground.timed.descriptor==0x2c83U);
    assert(pl_gangow_tick(&a,0,0,0,0,0,0,class_at,&map)==PL_GANGOW_NO_EFFECT);
    assert(a.ground.screen_y==208U);
    pl_gangow_scroll(&a,8U);
    assert(a.dormant && a.ground.screen_y==200U);
    pl_gangow_scroll(&a,2U);
    assert(!a.dormant && a.ground.screen_y==198U);
    pl_gangow_scroll(&a,200U);
    assert(!a.active);

    pl_gangow_spawn(&a,80U,80U,1U,0U);
    assert(pl_gangow_tick(&a,80,80,1,1,200,80,class_at,&map)==PL_GANGOW_NO_EFFECT);
    assert(pl_gangow_tick(&a,80,80,1,0,80,80,class_at,&map)==PL_GANGOW_EGG_PUSH_RIGHT);
    assert(a.ground.timed.state==4U && a.ground.timed.animation_clock==31U);

    pl_gangow_spawn(&a,80U,80U,0U,0U);
    assert(pl_gangow_tick(&a,80,80,1,0,200,80,class_at,&map)==PL_GANGOW_PLAYER_TURN_LEFT);
    assert(a.ground.timed.descriptor==0x2c87U);
    pl_gangow_spawn(&a,80U,80U,1U,0U);
    a.contact_phase=255U;
    map.wall=1U;
    assert(pl_gangow_tick(&a,0,0,0,0,80,80,class_at,&map)==PL_GANGOW_EGG_LOST);

    map.wall=0U;
    map.floor=0U;
    pl_gangow_spawn(&a,80U,80U,0U,0U);
    assert(pl_gangow_tick(&a,0,0,0,0,80,82,class_at,&map)==PL_GANGOW_EGG_LOST);
    assert(a.ground.screen_y==82U);

    map.floor=map.ceiling=1U;
    pl_gangow_spawn(&a,80U,80U,1U,0U);
    for(i=0;i<127U;++i)
        assert(pl_gangow_tick(&a,0,0,0,0,200,80,class_at,&map)==PL_GANGOW_NO_EFFECT);
    assert(a.active && a.ground.timed.state==3U);
    assert(pl_gangow_tick(&a,0,0,0,0,200,80,class_at,&map)==PL_GANGOW_AWARD);
    assert(!a.active);
    puts("PASS Gangow activation, fall, alternating contacts, impact and award");
    return 0;
}
