#ifndef PL_H32_ROCK40_WORLD_H
#define PL_H32_ROCK40_WORLD_H
#include <stdint.h>
#include "rock40_h32.h"
#include "terrain_mutation_world.h"
#include "pnt_frame_scheduler.h"
/* Four graphics IDs MUST be converted from the observed H32 SMS words
 * 033C..033F: class 00 alone cannot identify the visual replacement. */
typedef struct {
    pl_terrain_world *terrain;
    pl_pnt_frame_scheduler *scheduler;
    const uint8_t *empty_art;
    uint8_t result;
} pl_h32_world_bridge;
/* pl_h32_remove_terrain callback. No VDP I/O here.
 * Success updates logical WORLD/PNT and submits the scheduler's pending
 * VRAM work; success does not mean physical VRAM is already updated. */
uint8_t pl_h32_clear_world(uint8_t x,uint8_t y,void *context) PL_RUNTIME_ABI;
uint8_t pl_h32_clear_rock_world(pl_h32_rock *r,pl_h32_world_bridge *b) PL_RUNTIME_ABI;
#endif
