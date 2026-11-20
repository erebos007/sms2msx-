#include <stdint.h>
#include "actor_sim.h"
#include "cameel_timer.h"
#include "world_collision.h"
#include "actor_pair.h"
static uint8_t map[PL_WORLD_CELLS];
static uint8_t solids[256];
static pl_world_collision world;
static pl_actor player,egg;
static pl_cameel_timer timer;
static pl_sms_pair_actor source,target;
int main(void) {
    volatile uint8_t *result=(volatile uint8_t *)0xC000;
    world.world_pnt=map; world.solid_ids=solids;
    pl_actor_init(&player,32,16); pl_actor_init(&egg,48,16);
    pl_cameel_timer_init(&timer);
    player.vy=1;
    pl_actor_step(&player,pl_world_is_solid,&world);
    result[0]=(uint8_t)(player.y_fp/256L);
    result[1]=pl_actor_push_egg(&player,&egg,1,pl_world_is_solid,&world);
    result[2]=pl_cameel_timer_tick(&timer,1,0,0);
    result[3]=(uint8_t)timer.ticks;
    result[4]=(uint8_t)(timer.ticks>>8);
    source.subtype=0x35; source.y=10; source.y_extent=8;
    source.x=20; source.x_extent=8;
    target.y=12; target.y_extent=12;
    target.x=24; target.x_extent=12;
    result[5]=pl_sms_actor_pair_check(&source,&target);
    result[6]=target.interaction;
    result[7]=target.other_subtype;
    for(;;) { }
    return 0;
}
