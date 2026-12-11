#ifndef PL_GANGOW_LEVEL_H
#define PL_GANGOW_LEVEL_H

#include <stdint.h>
#include "gangow_actor.h"
#include "runtime_bank_policy.h"
#include "terrain_mutation_world.h"

#define PL_GANGOW_SLOTS 5U

extern pl_gangow_actor pl_level_gangow[PL_GANGOW_SLOTS];
extern uint8_t pl_gangow_player_hidden;
extern uint8_t pl_player_reaction_frame;

typedef struct {
    uint16_t x_fp;
    uint8_t y,active,dormant;
    uint8_t timer,wait,phase,animation_frame;
} pl_map_hazard;

extern pl_map_hazard pl_level_rock,pl_level_bomb;
uint8_t pl_level_rock_at_point(uint8_t x,uint8_t y) PL_RUNTIME_ABI;
void pl_level_apply_hazard_terrain(pl_terrain_world *terrain,uint8_t scroll_row) PL_RUNTIME_ABI;

void pl_level_gangow_reset(const uint8_t *classes) PL_RUNTIME_ABI;
void pl_level_gangow_service(uint16_t scroll,uint8_t gameplay_active) PL_RUNTIME_ABI;
/* Returns 1 while the enemy contact states own the player service. */
uint8_t pl_level_gangow_player_tick(uint16_t scroll) PL_RUNTIME_ABI;
void pl_level_player_begin_hit(void) PL_RUNTIME_ABI;

#endif
