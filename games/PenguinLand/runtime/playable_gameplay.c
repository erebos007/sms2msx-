#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include <stdint.h>
#include "playable_gameplay.h"
#include "actor_sim.h"
#include "world_collision.h"
extern pl_world_collision world;
extern pl_actor penguin;
extern uint8_t previous_trigger,gravity_clock,idle_clock,input_last,input_trig,penguin_frame;
extern uint16_t frame_count;
extern uint8_t read_direction(void),read_jump(void);
#ifdef PL_B2_LIVE
extern uint8_t player_facing_right;
#endif
#ifdef PL_EGG_PLAYABLE
extern uint8_t pl_player_terrain_solid(uint16_t x,uint16_t y,void *ctx);
#endif
void pl_gameplay_step(void) {
    uint8_t stick=read_direction();
    uint8_t trig=read_jump();
    input_last=stick;input_trig=trig;
#ifdef PL_B2_LIVE
    if(stick==7 || stick==6 || stick==8) player_facing_right=0U;
    else if(stick==3 || stick==2 || stick==4) player_facing_right=1U;
#endif
    if(stick==7 || stick==6 || stick==8) {penguin.vx=-2;idle_clock=0;}
    else if(stick==3 || stick==2 || stick==4) {penguin.vx=2;idle_clock=0;}
#ifdef PL_EGG_PLAYABLE
    /* A one-block opening is exactly as wide as this provisional box.
     * Stop on release so the actor can line up with the opening. */
    else penguin.vx=0;
#else
    else if (++idle_clock>=2) {penguin.vx=0;idle_clock=2;}
#endif
    if(trig && !previous_trigger && penguin.grounded) {
        penguin.vy=-6;penguin.grounded=0;
    }
#ifdef PL_EGG_PLAYABLE
    /* SMS Object_Gravity halves upward speed when jump is released. */
    if(!trig && previous_trigger && penguin.vy<0)
        penguin.vy/=2;
#endif
    previous_trigger=trig;
    if(++gravity_clock>=3) {
        gravity_clock=0;
        if(penguin.vy<4) ++penguin.vy;
    }
#ifdef PL_EGG_PLAYABLE
    pl_actor_step(&penguin,pl_player_terrain_solid,&world);
#else
    pl_actor_step(&penguin,pl_world_is_solid,&world);
#endif
    penguin_frame=(uint8_t)((frame_count>>3)&1U);
}