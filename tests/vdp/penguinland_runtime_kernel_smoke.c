#include <stdint.h>
#include "actor_sim.h"
#include "cameel_timer.h"
#include "world_collision.h"
static uint8_t map[PL_WORLD_CELLS];
static uint8_t solids[256];
static pl_world_collision world;
static pl_actor player,egg;
static pl_cameel_timer timer;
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
    for(;;) { }
    return 0;
}
