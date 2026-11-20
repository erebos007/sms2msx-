#include <stdint.h>
#include "actor_sim.h"
#include "cameel_timer.h"
#include "world_collision.h"
#include "actor_pair.h"
#include "pnt_dirty_queue.h"
static uint8_t map[PL_WORLD_CELLS];
static uint8_t solids[256];
static pl_world_collision world;
static pl_actor player,egg;
static pl_cameel_timer timer;
static pl_sms_pair_actor source,target;
static uint16_t dirty_vram_address;
static pl_pnt_dirty_queue changes;
static uint16_t callback_address;
static uint8_t callback_value;
static void sample_write(uint16_t address,uint8_t value,void *ctx) {
    (void)ctx; callback_address=address; callback_value=value;
}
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
    result[10]=pl_world_ring_pnt_address(1,0,32,&dirty_vram_address);
    if (pl_world_ring_pnt_address(31,86,86,&dirty_vram_address)) {
        result[8]=(uint8_t)dirty_vram_address;
        result[9]=(uint8_t)(dirty_vram_address>>8);
    }
    pl_pnt_dirty_reset(&changes);
    result[11]=pl_pnt_dirty_edit(&changes,&world,31,86,0x27,86);
    result[12]=pl_pnt_dirty_edit(&changes,&world,31,86,0x2a,86);
    result[13]=pl_pnt_dirty_flush(&changes,&world,86,PL_PNT_NO_REPLACED_ROW,
                                  1,sample_write,0);
    result[14]=(uint8_t)callback_address;
    result[15]=(uint8_t)(callback_address>>8);
    result[16]=callback_value;
    result[17]=changes.count;
    for(;;) { }
    return 0;
}
