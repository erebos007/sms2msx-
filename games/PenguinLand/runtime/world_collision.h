#ifndef PENGUINLAND_WORLD_COLLISION_H
#define PENGUINLAND_WORLD_COLLISION_H
#include <stdint.h>
#define PL_WORLD_WIDTH 32U
#define PL_WORLD_HEIGHT 110U
#ifdef PL_EGG_PLAYABLE
#define PL_WORLD_MAX_SCROLL_ROW 98U
void pl_postmap_stage_row(uint16_t row, uint8_t *dst) __banked;
#else
#define PL_WORLD_MAX_SCROLL_ROW 86U
#endif
#define PL_WORLD_CELLS (PL_WORLD_WIDTH * PL_WORLD_HEIGHT)
#define PL_WORLD_PNT_RING_ROWS 32U
#define PL_WORLD_PNT_BASE 0x8000U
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
/* Translate a changed WORLD tile to its current physical ring PNT cell.
 * Returns 0 for nonresident world rows; they will be streamed later from
 * the modified world map. The caller must schedule VRAM writes in VBlank.
 * scroll_row = current top world tile row (0..86 for level01).
 */
uint8_t pl_world_ring_pnt_address(uint16_t tile_x, uint16_t tile_y,
                                  uint8_t scroll_row, uint16_t *vram_address);
#endif
