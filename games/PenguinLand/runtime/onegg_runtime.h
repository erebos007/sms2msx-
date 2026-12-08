#ifndef PL_ONEGG_RUNTIME_H
#define PL_ONEGG_RUNTIME_H
#include <stdint.h>
#include "runtime_bank_policy.h"
extern uint8_t pl_player_on_egg;
extern uint8_t pl_onegg_stun,pl_onegg_jump_modifier;
extern uint8_t pl_onegg_contact,pl_onegg_contact_id;
/* Only the rolling egg is supported by this experimental adapter. */
uint8_t pl_onegg_runtime_service(uint8_t trig, uint8_t previous) PL_RUNTIME_ABI;
uint8_t pl_onegg_runtime_enter(int32_t old_x) PL_RUNTIME_ABI;
int16_t pl_player_start_jump_velocity(void);
#endif
