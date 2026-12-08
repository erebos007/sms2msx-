#ifndef PL_PLAYABLE_SAT_H
#define PL_PLAYABLE_SAT_H
#include <stdint.h>
#include "runtime_bank_policy.h"
#ifdef PL_EGG_PLAYABLE
#define PL_PLAYABLE_SPRITES 11U
void pl_upload_source_sprites(void) PL_RUNTIME_ABI;
#else
#define PL_PLAYABLE_SPRITES 3U
#endif
void pl_prepare_actors(uint16_t scroll) PL_RUNTIME_ABI;
#endif