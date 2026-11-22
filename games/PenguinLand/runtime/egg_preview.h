#ifndef PL_EGG_PREVIEW_H
#define PL_EGG_PREVIEW_H
#include <stdint.h>
#include "runtime_bank_policy.h"
/* Opt-in playable first slice. Class-gate H28 is source-backed; 13h physics
 * and egg art are deliberately provisional. No egg-state mutation from B2. */
extern uint8_t pl_preview_egg_x,pl_preview_egg_y,pl_preview_egg_state;
extern uint8_t pl_preview_egg_outcome,pl_preview_egg_falls;
void pl_preview_egg_init(void) PL_RUNTIME_ABI;
void pl_preview_egg_tick(const uint8_t *classes,uint16_t scroll_px) PL_RUNTIME_ABI;
#endif