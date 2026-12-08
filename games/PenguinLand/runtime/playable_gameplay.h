#ifndef PL_PLAYABLE_GAMEPLAY_H
#define PL_PLAYABLE_GAMEPLAY_H
#include "runtime_bank_policy.h"
#include <stdint.h>
#ifdef PL_EGG_PLAYABLE
extern uint16_t pl_player_stride;
extern uint8_t pl_player_ground_frame,pl_player_idle_phase;
extern uint8_t pl_player_air_phase,pl_player_air_clock;
#endif
void pl_gameplay_step(void) PL_RUNTIME_ABI;
#endif
