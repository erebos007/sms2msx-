#ifdef PL_MUTABLE_BANKED
#pragma bank 6
#endif
#include "actor_sim.h"
#include "egg_preview.h"
#include "world_collision.h"

extern pl_actor penguin;
extern pl_world_collision world;
extern int16_t pl_player_vy_fp;
extern uint8_t pl_player_terrain_solid(uint16_t x,uint16_t y,void *ctx);

int8_t pl_grounded_egg_push(void)
{
    uint16_t foot_y=(uint16_t)((uint32_t)penguin.y_fp>>8)+16U;
    int16_t player_x=(int16_t)((uint32_t)penguin.x_fp>>8)+8;
    int16_t egg_x=pl_preview_egg_x;
    int16_t front_x,probe_x;

    if (!penguin.vx || !penguin.grounded || pl_player_vy_fp<0 ||
        pl_preview_egg_state!=0x12U || foot_y!=pl_preview_egg_world_y)
        return 0;
    /* 0BB2/13E9: leading player point, followed by the egg's two side probes. */
    front_x=player_x+(penguin.vx>0 ? 13 : -13);
    if (front_x<egg_x-8 || front_x>=egg_x+8 ||
        (penguin.vx>0 ? player_x>=egg_x : player_x<=egg_x))
        return 0;
    probe_x=egg_x+(penguin.vx>0 ? 9 : -9);
    if (pl_player_terrain_solid((uint16_t)probe_x>>3,(foot_y-1U)>>3,&world) ||
        pl_player_terrain_solid((uint16_t)probe_x>>3,(foot_y-13U)>>3,&world)) {
        return -penguin.vx;
    }
    return penguin.vx;
}
