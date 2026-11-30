#ifndef PL_ONEGG_RUNTIME_H
#define PL_ONEGG_RUNTIME_H
#include <stdint.h>
#include "runtime_bank_policy.h"
extern uint8_t pl_player_on_egg;
/* Only the rolling egg is supported by this experimental adapter. */
uint8_t pl_onegg_runtime_service(uint8_t trig, uint8_t previous) PL_RUNTIME_ABI;
uint8_t pl_onegg_runtime_enter(int32_t old_x) PL_RUNTIME_ABI;
#endif
