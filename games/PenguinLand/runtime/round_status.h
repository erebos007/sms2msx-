#ifndef PL_ROUND_STATUS_H
#define PL_ROUND_STATUS_H

#include <stdint.h>
#include "runtime_bank_policy.h"

extern uint16_t pl_round_time_fp;
extern uint8_t pl_round_score_bcd[3];
extern uint8_t pl_round_number;

void pl_round_time_reset(void) PL_RUNTIME_ABI;
void pl_round_time_tick(void) PL_RUNTIME_ABI;
void pl_round_score_add(uint8_t award) PL_RUNTIME_ABI;
void pl_round_score_finish(void) PL_RUNTIME_ABI;

#endif
