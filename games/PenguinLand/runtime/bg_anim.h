#ifndef PENGUINLAND_BG_ANIM_H
#define PENGUINLAND_BG_ANIM_H

#include <stdint.h>
#include "runtime_bank_policy.h"

extern uint8_t pl_bg_anim_frame;
void pl_bg_anim_init(void) PL_RUNTIME_ABI;
uint8_t pl_bg_anim_tick(void) PL_RUNTIME_ABI;
void pl_bg_anim_upload_vram(const uint8_t *patterns,
                            const uint8_t *colors) PL_RUNTIME_ABI;

#endif
