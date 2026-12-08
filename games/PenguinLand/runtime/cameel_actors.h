#ifndef PL_CAMEEL_ACTORS_H
#define PL_CAMEEL_ACTORS_H

#include <stdint.h>
#include "cameel_timer.h"
#include "runtime_bank_policy.h"

typedef struct {
    uint8_t x,y,x_offset,y_offset,width,height;
} pl_cameel_hitbox;

typedef struct {
    uint16_t x_fp,y_fp;
    uint8_t active;
} pl_cameel_actor;

typedef struct {
    pl_cameel_timer timer;
    pl_cameel_actor bird,brick;
    uint8_t animation_frame,animation_clock;
    uint8_t target_x,released,egg_probe_phase;
} pl_cameel_actors;

void pl_cameel_actors_reset(pl_cameel_actors *actors) PL_RUNTIME_ABI;
void pl_cameel_actors_scroll(pl_cameel_actors *actors,uint8_t pixels) PL_RUNTIME_ABI;
/* One unscrolled State_Game service. Return 1 when the projectile hits the egg. */
uint8_t pl_cameel_actors_tick(pl_cameel_actors *actors,
    const pl_cameel_hitbox *player,const pl_cameel_hitbox *egg,
    uint16_t egg_vx) PL_RUNTIME_ABI;

#ifdef PL_EGG_PLAYABLE
extern pl_cameel_actors pl_level_cameel;
void pl_level_cameel_reset(void) PL_RUNTIME_ABI;
void pl_level_cameel_service(uint16_t scroll,uint8_t gameplay_active) PL_RUNTIME_ABI;
#endif

#endif
