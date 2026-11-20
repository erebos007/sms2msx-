#ifndef PENGUINLAND_WORLD_COLLISION_H
#define PENGUINLAND_WORLD_COLLISION_H
#include <stdint.h>
#define PL_WORLD_WIDTH 32U
#define PL_WORLD_HEIGHT 110U
#define PL_WORLD_CELLS (PL_WORLD_WIDTH * PL_WORLD_HEIGHT)
/* The PNT is the 32x110 WORLD map, not the 32x32 VRAM ring.
 * 'solid_ids' MUST come from collision behavior reconstruction. A visual
 * pattern index is not, by itself, evidence of solidity. */
typedef struct {
    uint8_t *world_pnt;
    const uint8_t *solid_ids; /* 256-byte table: 0=passable, nonzero=solid */
} pl_world_collision;
uint8_t pl_world_is_solid(uint16_t tile_x, uint16_t tile_y, void *ctx);
/* Mutate WORLD state only. Renderer must translate this to dirty PNT writes. */
uint8_t pl_world_replace_tile(pl_world_collision *world,
                              uint16_t tile_x, uint16_t tile_y, uint8_t tile_id);
#endif
