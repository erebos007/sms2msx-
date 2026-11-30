#ifdef PL_MUTABLE_BANKED
#pragma bank 6
#endif
#include "actor_sim.h"
#include "egg_preview.h"
#include "world_collision.h"
#ifdef PL_ONEGG_EXPERIMENT
#include "onegg_runtime.h"
#endif

extern pl_actor penguin;
extern pl_world_collision world;
extern int16_t pl_player_vy_fp;
extern int16_t pl_player_vx_fp;
extern uint8_t pl_player_terrain_solid(uint16_t x,uint16_t y,void *ctx);

int16_t pl_egg_vx_fp;

static uint8_t source_range_overlap(uint8_t h,uint8_t l,
                                    uint8_t d,uint8_t e)
{
    /* Range_Overlap 0C88h: preserve the Z80 byte comparisons and carry. */
    return h>=d ? (uint8_t)(h<e) : (uint8_t)(l>=d);
}

static uint8_t egg_side_blocked(uint8_t x, uint16_t foot_y)
{
    return pl_player_terrain_solid(x>>3,(foot_y-1U)>>3,&world) ||
           pl_player_terrain_solid(x>>3,(foot_y-13U)>>3,&world);
}

static void egg_push_player(uint16_t egg_x_fp,uint16_t egg_foot_y)
{
    uint8_t egg_x=(uint8_t)(egg_x_fp>>8);
    uint8_t player_x=(uint8_t)(((uint32_t)penguin.x_fp>>8)+8U);
    uint8_t player_foot_y=(uint8_t)(((uint32_t)penguin.y_fp>>8)+16U);
    uint8_t point_x,probe_x,egg_top,player_top;

    /* Egg_Roll 1590h excludes Penguin_Air (state 3). State 5 (OnEgg) is
     * not implemented yet and cannot be entered by this runtime. */
#ifdef PL_ONEGG_EXPERIMENT
    if(pl_player_on_egg) return;
#endif
    if(!penguin.grounded)
        return;
    /* Collide_PenguinPush first requires overlap of the source -14/+0
     * vertical boxes, then tests the egg's leading point X +/-8 against
     * the player's source -7/+7 horizontal box. */
    egg_top=(uint8_t)egg_foot_y-14U;
    player_top=player_foot_y-14U;
    if(!source_range_overlap(egg_top,(uint8_t)(egg_top+14U),
                             player_top,(uint8_t)(player_top+14U)))
        return;
    point_x=(uint8_t)(egg_x+(pl_egg_vx_fp<0 ? -8 : 8));
    if(!source_range_overlap(point_x,point_x,(uint8_t)(player_x-7U),
                             (uint8_t)(player_x+7U)))
        return;

    /* 15ABh probes from the player anchor, in the egg's direction, eight
     * pixels above the foot. A hit stops both actors before the transfer. */
    probe_x=(uint8_t)(player_x+(pl_egg_vx_fp<0 ? -7 : 7));
    if(pl_player_terrain_solid(probe_x>>3,(uint8_t)(player_foot_y-8U)>>3,&world)) {
        pl_egg_vx_fp=0;
        pl_player_vx_fp=0;
        penguin.vx=0;
    }
    penguin.x_fp+=pl_egg_vx_fp;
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
#ifdef PL_ONEGG_EXPERIMENT
            if(pl_player_on_egg) pl_player_vx_fp=-pl_player_vx_fp;
#endif
            return;
        }
        egg_push_player(*x_fp,foot_y);
        vx=pl_egg_vx_fp;
        if(vx) {
            /* Egg_RollAnim accumulates old Vx before Egg_MoveX applies braking. */
            *roll_fp+=(uint16_t)vx;
            *x_fp+=(uint16_t)vx;
#ifdef PL_ONEGG_EXPERIMENT
            if(!pl_player_on_egg)
#endif
            vx+=vx<0 ? 0x10 : -0x10;
        }
    }
    /* Egg_SetHitbox 1820h selects the signed Vx increment at 1852h. */
#ifdef PL_ONEGG_EXPERIMENT
    if(pl_player_on_egg && vx) {pl_egg_vx_fp=vx;return;}
#endif
    angle=(uint8_t)(((*roll_fp>>8)+2U)&0x0fU);
    if (angle>=4U) vx+=angle<10U ? -0x20 : 0x20;
    pl_egg_vx_fp=vx;
}
