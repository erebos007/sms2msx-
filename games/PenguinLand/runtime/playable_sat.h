#ifndef PL_PLAYABLE_SAT_H
#define PL_PLAYABLE_SAT_H
#include <stdint.h>
#include "runtime_bank_policy.h"
#ifdef PL_EGG_PLAYABLE
#define PL_PLAYABLE_SPRITES 32U
typedef uint16_t pl_sprite_color_length;
/* Four pattern tables at A000h, B000h, C000h and D000h. */
#define PL_SPRITE_R6_LEFT 0x14U
extern uint8_t pl_sprite_r6;
void pl_upload_source_sprites(void) PL_RUNTIME_ABI;
#else
#define PL_PLAYABLE_SPRITES 3U
typedef uint8_t pl_sprite_color_length;
#endif
void pl_prepare_actors(uint16_t scroll) PL_RUNTIME_ABI;
#endif