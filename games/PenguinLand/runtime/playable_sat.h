#ifndef PL_PLAYABLE_SAT_H
#define PL_PLAYABLE_SAT_H
#include <stdint.h>
#include "runtime_bank_policy.h"
#ifdef PL_EGG_PLAYABLE
#define PL_PLAYABLE_SPRITES 32U
/* Four pattern tables at A000h, B000h, C000h and D000h. */
/* Color runs contain at most 15 sprite entries per VDP burst. */
extern uint8_t pl_color_run_count,pl_color_run_first[18],pl_color_run_size[18];
void pl_sprite_cache_reset(void) PL_RUNTIME_ABI;
void pl_sprite_cache_resolve(uint8_t *sat,uint8_t count) PL_RUNTIME_ABI;
#else
#define PL_PLAYABLE_SPRITES 3U
#endif
void pl_prepare_actors(uint16_t scroll) PL_RUNTIME_ABI;
#endif
