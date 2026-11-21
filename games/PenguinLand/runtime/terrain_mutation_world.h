#ifndef PENGUINLAND_TERRAIN_MUTATION_WORLD_H
#define PENGUINLAND_TERRAIN_MUTATION_WORLD_H
#include <stdint.h>
#include "pnt_dirty_queue.h"
/* Source SMS terrain class changes and converted MSX2 graphics must be
 * maintained independently. The caller maps original name-table positions
 * to absolute WORLD coordinates and provides the source-verified visual IDs.
 */
typedef struct {
    uint8_t *classes;           /* PL_WORLD_CELLS: current SMS classes */
    pl_world_collision *world; /* authoritative visual PNT */
    pl_pnt_dirty_queue *dirty; /* VBlank scheduler's source queue */
} pl_terrain_world;
#define PL_TERRAIN_APPLY_INVALID 0U
#define PL_TERRAIN_APPLY_OK 1U
#define PL_TERRAIN_APPLY_QUEUED 2U
#define PL_TERRAIN_APPLY_NONRESIDENT 4U
#define PL_TERRAIN_APPLY_RESYNC 8U
/* Accept exactly one aligned 2x2 macrotile. All arguments validated before
 * writes. The 4 visual IDs are row-major; may be the current IDs when only
 * the original SMS metadata/priority changes (e.g. 80->90).
 * A single logical 2x2 mutation may require up to four VDP transactions.
 * Do NOT call while a PNT frame transfer is already prepared/in flight.
 */
uint8_t pl_terrain_world_set2x2(pl_terrain_world *a, uint8_t x, uint8_t y,
                                uint8_t scroll_row, uint8_t new_class,
                                const uint8_t visual_ids[4]) PL_RUNTIME_ABI;
#endif