#ifndef PL_PLAYABLE_SAT_H
#define PL_PLAYABLE_SAT_H
#include <stdint.h>
#include "runtime_bank_policy.h"
/* Move per-frame SAT packing to bank4; preserve original renderer. */
void pl_prepare_actors(uint16_t scroll) PL_RUNTIME_ABI;
#endif