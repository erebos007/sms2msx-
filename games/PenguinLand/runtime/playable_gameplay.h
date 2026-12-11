#ifndef PL_PLAYABLE_GAMEPLAY_H
#define PL_PLAYABLE_GAMEPLAY_H
#include "runtime_bank_policy.h"
#include <stdint.h>
#ifdef PL_EGG_PLAYABLE
extern uint16_t pl_player_stride;
extern uint8_t pl_player_ground_frame,pl_player_idle_phase;
extern uint8_t pl_player_air_phase,pl_player_air_clock;
extern uint8_t pl_player_dig_frame,pl_player_dig_ticks;
void pl_player_start_dig(void) PL_RUNTIME_ABI;
void pl_player_reset_dig(void) PL_RUNTIME_ABI;
#endif
void pl_gameplay_step(void) PL_RUNTIME_ABI;
#endif
