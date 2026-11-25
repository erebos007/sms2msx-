#include <assert.h>
#include <stddef.h>
#include "actor_sim.h"
#include "egg_preview.h"
#include "world_collision.h"

pl_actor penguin;
pl_world_collision world;
int16_t pl_player_vy_fp;
uint16_t pl_preview_egg_world_y;
uint8_t pl_preview_egg_x, pl_preview_egg_state;
static uint8_t blocked;

uint8_t pl_player_terrain_solid(uint16_t x,uint16_t y,void *ctx)
{
    (void)x;
    (void)y;
    (void)ctx;
    return blocked;
}

int main(void)
{
    uint16_t x=0xb800U, angle=0x5000U;
    pl_egg_vx_fp=0x0200;
    pl_egg_roll_x(&x,&angle,80);
    assert(x==0xba00U && angle==0x5200U && pl_egg_vx_fp==0x01d0);

    blocked=1;
    pl_egg_roll_x(&x,&angle,80);
    assert(x==0xba00U && angle==0x5200U && pl_egg_vx_fp==-0x01d0);

    blocked=0;
    pl_egg_roll_x(&x,&angle,80);
    assert(x==0xb830U && angle==0x5030U && pl_egg_vx_fp==-0x01c0);

    pl_egg_vx_fp=0;
    angle=0x5400;
    pl_egg_roll_x(&x,&angle,80);
    assert(x==0xb830U && angle==0x5400U && pl_egg_vx_fp==-0x0020);
    return 0;
}
