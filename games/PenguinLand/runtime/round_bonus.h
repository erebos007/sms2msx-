#ifndef PL_ROUND_BONUS_H
#define PL_ROUND_BONUS_H

#include <stdint.h>
#include "runtime_bank_policy.h"

#define PL_ROUND_BONUS_SLOTS 4U
typedef struct {
    uint16_t y;
    uint8_t x,state,timer;
    uint8_t kind, anchor_x, anchor_y_low, anchor_y_high, orientation, frame, clock;
} pl_round_bonus;

extern pl_round_bonus pl_round_bonuses[PL_ROUND_BONUS_SLOTS];

void pl_round_bonus_reset(void) PL_RUNTIME_ABI;
void pl_round_bonus_service(uint16_t scroll,uint8_t tick) PL_RUNTIME_ABI;
void pl_round_bonus_reveal(uint8_t cell_x,uint8_t cell_y) PL_RUNTIME_ABI;

#endif
