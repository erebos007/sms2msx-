#ifdef PL_MUTABLE_BANKED
#ifdef PL_ONEGG_EXPERIMENT
#pragma bank 6
#else
#pragma bank 4
#endif
#endif
#include <stdint.h>
#include "playable_gameplay.h"
#include "actor_sim.h"
#include "egg_preview.h"
#include "player_walk_input.h"
#include "world_collision.h"
#ifdef PL_EGG_PLAYABLE
#include "gangow_level.h"
#endif
#ifdef PL_ONEGG_EXPERIMENT
#include "onegg_runtime.h"
#endif
extern pl_world_collision world;
extern pl_actor penguin;
extern uint8_t previous_trigger,gravity_clock,idle_clock,input_last,input_trig,penguin_frame;
extern uint16_t frame_count;
extern uint8_t read_direction(void),read_jump(void);
#ifdef PL_B2_LIVE
extern uint8_t player_facing_right;
#endif
#ifdef PL_EGG_PLAYABLE
int16_t pl_player_vy_fp;
uint16_t pl_player_stride;
uint8_t pl_player_ground_frame,pl_player_idle_phase;
uint8_t pl_player_air_phase,pl_player_air_clock;
uint8_t pl_player_dig_frame,pl_player_dig_ticks;
static uint8_t dig_phase,dig_clock;

void pl_player_reset_dig(void)
{
    pl_player_dig_frame=pl_player_dig_ticks=0U;
}

void pl_player_start_dig(void)
{
    /* SMS 0FD1h aligns the foot X to the center of the macrocell. */
    penguin.x_fp=(penguin.x_fp+0x800L)&~0xfffL;
    penguin.vx=penguin.vy=0;
    pl_player_vx_fp=pl_player_vy_fp=0;
    pl_player_dig_ticks=40U;
    pl_player_dig_frame=0x1bU;
    dig_phase=0U;
    dig_clock=5U;
}
extern uint16_t pl_player_scroll_px;
extern uint8_t pl_player_floor_support(uint16_t x,uint16_t y);
extern uint8_t pl_player_terrain_solid(uint16_t x,uint16_t y,void *ctx);

uint8_t pl_player_side_blocked(uint16_t x,uint16_t y)
{
    x>>=3;
    return pl_player_terrain_solid(x,(y+15U)>>3,&world) ||
           pl_player_terrain_solid(x,(y+3U)>>3,&world);
}
#endif
void pl_gameplay_step(void) {
    uint8_t stick=read_direction();
    uint8_t trig=read_jump();
    uint8_t left=(uint8_t)(stick==7 || stick==6 || stick==8);
    uint8_t right=(uint8_t)(stick==3 || stick==2 || stick==4);
#ifdef PL_ONEGG_EXPERIMENT
    int32_t old_x=penguin.x_fp;
#endif
    input_last=stick;input_trig=trig;
#ifdef PL_EGG_PLAYABLE
    if(pl_level_gangow_player_tick(pl_player_scroll_px)) {
        pl_player_reset_dig();
        previous_trigger=trig;
        return;
    }
    if(pl_player_dig_ticks) {
        static const uint8_t dig_frames[4]={0x1b,0x1d,0x1f,0x1d};
        if(!--dig_clock) {
            ++dig_phase;
            dig_clock=5U;
        }
        pl_player_dig_frame=dig_frames[dig_phase&3U];
        --pl_player_dig_ticks;
        previous_trigger=trig;
        return;
    }
    pl_player_dig_frame=0U;
    /* StartJump/StartFall load four services. Penguin_Air then
     * advances the 11h,13h,15h,13h sequence every six services. */
    if(penguin.grounded) {
        pl_player_air_phase=0U;
        pl_player_air_clock=4U;
    }
#ifdef PL_ONEGG_EXPERIMENT
    else if(!pl_player_on_egg && !--pl_player_air_clock) {
#else
    else if(!--pl_player_air_clock) {
#endif
        pl_player_air_phase=(uint8_t)((pl_player_air_phase+1U)&3U);
        pl_player_air_clock=6U;
    }
#endif
#ifdef PL_ONEGG_EXPERIMENT
    if(pl_onegg_runtime_service(trig,previous_trigger)) {
        if(trig&&!previous_trigger) {
            pl_player_air_phase=0U;
            pl_player_air_clock=4U;
        }
        previous_trigger=trig;
        return;
    }
#endif
#ifdef PL_EGG_PLAYABLE
    if(penguin.grounded && pl_level_rock.active && !pl_level_rock.wait &&
       pl_level_rock_at_point((uint8_t)((penguin.x_fp>>8)+8),
                            (uint8_t)((penguin.y_fp>>8)+16-pl_player_scroll_px)))
        penguin.x_fp+=pl_level_rock.phase?0x80:-0x80;
    if(trig && !previous_trigger && penguin.grounded) {
        uint16_t y=(uint16_t)((uint32_t)penguin.y_fp>>8);
        uint16_t x=(uint16_t)((uint32_t)penguin.x_fp>>8);
        /* Penguin_Walk checks current support before dispatching StartJump. */
        if(pl_player_floor_support(x,y+16U)) {
#ifdef PL_ONEGG_EXPERIMENT
            pl_player_vy_fp=pl_player_start_jump_velocity();
#else
            pl_player_vy_fp=-(int16_t)0x0380;
            if(y>=pl_player_scroll_px+24U &&
               pl_player_terrain_solid((x+8U)>>3,(y-24U)>>3,&world))
                pl_player_vy_fp=-(int16_t)0x0280;
#endif
            penguin.grounded=0;
            previous_trigger=trig;
            /* StartJump returns to the dispatcher. Air integrates next tick. */
            return;
        }
    }
#endif
#ifdef PL_EGG_PLAYABLE
    pl_player_walk_service(left,right);
#ifdef PL_ONEGG_EXPERIMENT
    if(pl_onegg_runtime_enter(old_x)) {previous_trigger=trig;return;}
#endif
#else
#ifdef PL_B2_LIVE
    if(left) player_facing_right=0U;
    else if(right) player_facing_right=1U;
#endif
    if(left) {penguin.vx=-2;idle_clock=0;}
    else if(right) {penguin.vx=2;idle_clock=0;}
    else if (++idle_clock>=2) {penguin.vx=0;idle_clock=2;}
#endif
#ifdef PL_EGG_PLAYABLE
    {
        int16_t next_y;
        int8_t dy;
#ifndef PL_EGG_H28_START
        pl_grounded_egg_push();
#endif
        if(penguin.grounded) {
            static const uint8_t walk_frames[8]={7,9,11,9,7,13,15,13};
            static const uint8_t idle_frames[4]={1,3,5,3};
            /* Penguin_Walk adds signed 8.8 Vx to C28Eh before Object_MoveX. */
            pl_player_stride+=(uint16_t)pl_player_vx_fp;
            if(left || right || pl_player_vx_fp)
                pl_player_ground_frame=walk_frames[(pl_player_stride>>10)&7U];
            else if(++idle_clock==8U) {
                idle_clock=0U;
                pl_player_idle_phase=(uint8_t)((pl_player_idle_phase+1U)&3U);
                pl_player_ground_frame=idle_frames[pl_player_idle_phase];
            }
        }
        next_y=(uint8_t)penguin.y_fp+pl_player_vy_fp;
        dy=(int8_t)((uint16_t)next_y>>8);
        penguin.vy=dy;
        pl_player_vy_fp+=0x20;
        if(pl_player_vy_fp>=0x0700)
            pl_player_vy_fp=(int16_t)(pl_player_vy_fp&0xff00);
        if(!trig && previous_trigger && pl_player_vy_fp<0)
            pl_player_vy_fp=(pl_player_vy_fp-1)/2;
        pl_actor_step(&penguin,pl_player_terrain_solid,&world);
        if(penguin.grounded || (dy && !penguin.vy)) {
            pl_player_vy_fp=0;
            penguin.y_fp&=~255L;
        } else {
            penguin.y_fp=(penguin.y_fp&~255L)+(uint8_t)next_y;
        }
    }
#else
    if(trig && !previous_trigger && penguin.grounded) {
        penguin.vy=-6;penguin.grounded=0;
    }
    if(++gravity_clock>=3) {
        gravity_clock=0;
        if(penguin.vy<4) ++penguin.vy;
    }
    pl_actor_step(&penguin,pl_world_is_solid,&world);
#endif
    previous_trigger=trig;
    penguin_frame=(uint8_t)((frame_count>>3)&1U);
}
