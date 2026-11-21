#ifndef PENGUINLAND_TERRAIN_C0_WORLD_H
#define PENGUINLAND_TERRAIN_C0_WORLD_H
#include <stdint.h>
#include "terrain_c0_event.h"
#include "pnt_dirty_queue.h"

/* H06 class updates require TWO independent planes:
 * - logical_classes: mutable SMS terrain-attribute classes for future probes;
 * - world->world_pnt: MSX2 visual tile IDs for the existing PNT scheduler.
 * Graphics conversion is supplied by the caller. No visual ID implies solidity.
 * The caller must translate the source SMS name-table address to actual
 * Level01 WORLD coordinates, accounting for scroll; this adapter does not
 * (and cannot) infer world Y from the 32-row SMS name-table ring address.
 */
typedef struct {
    uint8_t *logical_classes; /* PL_WORLD_CELLS bytes */
    pl_world_collision *world;
    pl_pnt_dirty_queue *dirty;
} pl_c0_world_adapter;

#define PL_C0_WORLD_INVALID 0U
#define PL_C0_WORLD_APPLIED 1U
#define PL_C0_WORLD_QUEUED 2U
#define PL_C0_WORLD_NONRESIDENT 4U
#define PL_C0_WORLD_RESYNC 8U

/* Apply an already-confirmed C0 event phase to a 2x2 macrocell.
 * All four coordinates/inputs are validated before any mutation.
 * The four visual IDs are in row-major [top-left,top-right,bottom-left,
 * bottom-right] order and MUST be provided by a verified asset mapper.
 * An applied mutation may require several VBlank transactions. The
 * scheduler remains responsible for actual VRAM uploads and recovery.
 */
uint8_t pl_c0_world_apply(pl_c0_world_adapter *adapter,
                          uint8_t x, uint8_t y, uint8_t scroll_row,
                          const pl_c0_transition *phase,
                          const uint8_t visual_ids[4]) PL_RUNTIME_ABI;
#endif
