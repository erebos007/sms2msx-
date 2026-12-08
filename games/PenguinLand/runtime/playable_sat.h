#ifndef PL_PLAYABLE_SAT_H
#define PL_PLAYABLE_SAT_H
#include <stdint.h>
#include "runtime_bank_policy.h"
#ifdef PL_EGG_PLAYABLE
#define PL_PLAYABLE_SPRITES 21U
typedef uint16_t pl_sprite_color_length;
/* VRAM A000h/A800h hold patterns/colors and B000h is the second pattern base. */
#define PL_SPRITE_R6_LEFT 0x14U
#define PL_SPRITE_R6_RIGHT 0x16U
extern uint8_t pl_sprite_r6;
void pl_upload_source_sprites(void) PL_RUNTIME_ABI;
#else
#define PL_PLAYABLE_SPRITES 3U
typedef uint8_t pl_sprite_color_length;
#endif
void pl_prepare_actors(uint16_t scroll) PL_RUNTIME_ABI;
#endif