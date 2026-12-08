#ifndef PL_ROUND_ENDING_H
#define PL_ROUND_ENDING_H

#include "runtime_bank_policy.h"
#include <stdint.h>

typedef struct {
    uint16_t x_fp;
    uint8_t delay,animation,timer,active;
} pl_ending_actor;

extern pl_ending_actor pl_ending_bears[3];
extern uint8_t pl_ending_active,pl_ending_done,pl_ending_egg_visible;
extern uint8_t pl_ending_bears_react,pl_ending_size,pl_ending_bytes[22];
extern uint16_t pl_ending_address;

void pl_ending_begin(uint16_t scroll) PL_RUNTIME_ABI;
void pl_ending_step(void) PL_RUNTIME_ABI;

#endif
