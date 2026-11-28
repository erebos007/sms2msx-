#include <assert.h>
#include <stddef.h>
#include "actor_sim.h"
#include "egg_preview.h"
#include "world_collision.h"

pl_actor penguin;
pl_world_collision world;
int16_t pl_player_vy_fp;
int16_t pl_player_vx_fp;
uint16_t pl_preview_egg_world_y;
uint8_t pl_preview_egg_x, pl_preview_egg_state;
static uint8_t blocked;

uint8_t pl_player_terrain_solid(uint16_t x,uint16_t y,void *ctx)
{
    (void)ctx;
    if(blocked==2U) return (uint8_t)(x==20U && y==9U);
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
    pl_player_vx_fp=0x0200;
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

    /* Egg_Roll 1590h: the egg's leading point overlaps the player, so its
     * exact signed 8.8 velocity is added to the player's X before braking. */
    blocked=0;
    penguin.x_fp=168L*256L; /* Player anchor 176, box [169,183). */
    penguin.y_fp=64L*256L;  /* Foot 80, vertically aligned with the egg. */
    penguin.grounded=1U;
    pl_player_vx_fp=0x0010;
    x=0xb800U; angle=0x5000U; pl_egg_vx_fp=-0x0100;
    pl_egg_roll_x(&x,&angle,80U);
    assert(penguin.x_fp==167L*256L);
    assert(x==0xb700U && angle==0x4f00U);
    assert(pl_egg_vx_fp==-0x00f0);

    /* The source terrain probe at player X-7/Y-8 stops both velocities and
     * prevents either X transfer when occupied. */
    blocked=2;
    penguin.x_fp=162L*256L; penguin.vx=-1; /* Anchor 170, probe X163. */
    pl_player_vx_fp=-0x0080;
    x=0xb800U; angle=0x5000U; pl_egg_vx_fp=-0x0100;
    pl_egg_roll_x(&x,&angle,80U);
    assert(penguin.x_fp==162L*256L && x==0xb800U);
    assert(pl_player_vx_fp==0);
    assert(pl_egg_vx_fp==0);
    assert(penguin.vx==0);

    /* Air (state 3) is excluded from the inverse collision. */
    blocked=0;
    penguin.grounded=0U; penguin.x_fp=168L*256L;
    x=0xb800U; angle=0x5000U; pl_egg_vx_fp=-0x0100;
    pl_egg_roll_x(&x,&angle,80U);
    assert(penguin.x_fp==168L*256L && x==0xb700U);
    return 0;
}
