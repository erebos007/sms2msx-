#ifndef PL_GANGOW_LEVEL_H
#define PL_GANGOW_LEVEL_H

#include <stdint.h>
#include "gangow_actor.h"
#include "runtime_bank_policy.h"

#define PL_GANGOW_SLOTS 5U

extern pl_gangow_actor pl_level_gangow[PL_GANGOW_SLOTS];
extern uint8_t pl_gangow_player_hidden;

void pl_level_gangow_reset(const uint8_t *classes) PL_RUNTIME_ABI;
void pl_level_gangow_service(uint16_t scroll,uint8_t gameplay_active) PL_RUNTIME_ABI;
/* Returns 1 while the enemy contact states own the player service. */
uint8_t pl_level_gangow_player_tick(uint16_t scroll) PL_RUNTIME_ABI;

#endif
