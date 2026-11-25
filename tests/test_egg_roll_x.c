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
    /* The original leading edge is X+8, the egg starts at X-7.
     * The feet can differ by 13 pixels, but touching edges do not overlap. */
    penguin.x_fp=160L*256L; /* Player anchor 168, point 176. */
    penguin.y_fp=51L*256L;  /* Player foot 67. */
    penguin.grounded=1;
    penguin.vx=2;
    pl_preview_egg_x=184;
    pl_preview_egg_world_y=80;
    pl_preview_egg_state=0x12;
    pl_egg_vx_fp=0;
    pl_grounded_egg_push();
    assert(pl_egg_vx_fp==0);
    penguin.x_fp+=256;
    penguin.y_fp-=256;
    pl_grounded_egg_push();
    assert(pl_egg_vx_fp==0);
    penguin.y_fp+=256;
    pl_grounded_egg_push();
    assert(pl_egg_vx_fp==0x0200);
    return 0;
}
