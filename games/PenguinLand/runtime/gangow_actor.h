#ifndef PL_GANGOW_ACTOR_H
#define PL_GANGOW_ACTOR_H

#include <stdint.h>
#include "gangow_timed.h"

typedef struct {
    pl_gangow_ground ground;
    uint8_t active,dormant,contact_phase;
} pl_gangow_actor;

typedef enum {
    PL_GANGOW_NO_EFFECT, PL_GANGOW_EGG_LOST, PL_GANGOW_EGG_PUSH_LEFT,
    PL_GANGOW_EGG_PUSH_RIGHT, PL_GANGOW_PLAYER_TURN_LEFT,
    PL_GANGOW_PLAYER_TURN_RIGHT, PL_GANGOW_AWARD
} pl_gangow_effect;

void pl_gangow_spawn(pl_gangow_actor *actor,uint8_t x,uint8_t y,
    uint8_t direction,uint8_t dormant);
void pl_gangow_scroll(pl_gangow_actor *actor,uint8_t pixels);
void pl_gangow_splash(pl_gangow_actor *actor);
/* Original state 31h service after scroll, with the supplied player state.
 * Egg/player coordinates are the original 8-bit collision anchors. */
pl_gangow_effect pl_gangow_tick(pl_gangow_actor *actor,
    uint8_t player_x,uint8_t player_y,uint8_t player_walking,uint8_t player_busy,
    uint8_t egg_x,uint8_t egg_y,pl_gangow_tile_fn tile,void *ctx);

#endif
