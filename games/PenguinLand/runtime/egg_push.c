#ifdef PL_MUTABLE_BANKED
#pragma bank 6
#endif
#include "actor_sim.h"
#include "egg_preview.h"
#include "world_collision.h"

extern pl_actor penguin;
extern pl_world_collision world;
extern int16_t pl_player_vy_fp;
extern int16_t pl_player_vx_fp;
extern uint8_t pl_player_terrain_solid(uint16_t x,uint16_t y,void *ctx);

int16_t pl_egg_vx_fp;

static uint8_t egg_side_blocked(uint8_t x, uint16_t foot_y)
{
    return pl_player_terrain_solid(x>>3,(foot_y-1U)>>3,&world) ||
           pl_player_terrain_solid(x>>3,(foot_y-13U)>>3,&world);
}

void pl_grounded_egg_push(void)
{
    uint16_t foot_y=(uint16_t)((uint32_t)penguin.y_fp>>8)+16U;
    int16_t player_x=(int16_t)((uint32_t)penguin.x_fp>>8)+8;
    int16_t egg_x=pl_preview_egg_x;
    uint16_t egg_y=pl_preview_egg_world_y;
    int16_t front_x,probe_x;

    if (!pl_player_vx_fp || !penguin.grounded || pl_player_vy_fp<0 ||
        pl_preview_egg_state!=0x12U)
        return;

    /* Penguin_Init and Egg_Init: Y offsets -14/0, X offsets -7/+7.
     * Range_Overlap treats the lower bound as inclusive for a point. */
    if (foot_y+14U<=egg_y || egg_y+14U<=foot_y)
        return;
    /* Collide_PenguinPush: one pixel past the leading edge. */
    front_x=player_x+(pl_player_vx_fp>0 ? 8 : -8);
    if (front_x<egg_x-7 || front_x>=egg_x+7)
        return;
    /* Penguin_PushEgg probes relative to the egg, not the player. */
    probe_x=egg_x+(pl_player_vx_fp>0 ? 9 : -9);
    if (egg_side_blocked((uint8_t)probe_x,egg_y)) {
        pl_egg_vx_fp=0;
        pl_player_vx_fp=0;
        penguin.vx=0;
    } else {
        /* Penguin_PushEgg copies the signed 8.8 player velocity verbatim. */
        pl_egg_vx_fp=pl_player_vx_fp;
    }
}

void pl_egg_roll_x(uint16_t *x_fp, uint16_t *roll_fp, uint16_t foot_y)
{
    int16_t vx=pl_egg_vx_fp;
    uint8_t angle;

    if (vx) {
        /* Egg_Roll 155Eh: object 1 uses the side offset 9 from table 0828h. */
        uint8_t probe_x=(uint8_t)((*x_fp>>8)+(vx<0 ? -9 : 9));
        if (egg_side_blocked(probe_x,foot_y)) {
            pl_egg_vx_fp=-vx;
            return;
        }
        /* Egg_RollAnim accumulates old Vx before Egg_MoveX applies braking. */
        *roll_fp+=(uint16_t)vx;
        *x_fp+=(uint16_t)vx;
        vx+=vx<0 ? 0x10 : -0x10;
    }
    /* Egg_SetHitbox 1820h selects the signed Vx increment at 1852h. */
    angle=(uint8_t)(((*roll_fp>>8)+2U)&0x0fU);
    if (angle>=4U) vx+=angle<10U ? -0x20 : 0x20;
    pl_egg_vx_fp=vx;
}
