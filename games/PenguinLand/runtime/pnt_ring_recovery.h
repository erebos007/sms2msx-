#ifndef PENGUINLAND_PNT_RING_RECOVERY_H
#define PENGUINLAND_PNT_RING_RECOVERY_H
#include <stdint.h>
#include "pnt_dirty_queue.h"

/* Resynchronize a dirty 32x32 physical PNT ring after queue overflow.
 * At most one preprepared 32-byte row can be committed per VBlank.
 * Call order per frame: gameplay edits -> prepare -> VBlank OTIR -> commit.
 * Do not mutate WORLD or scroll between prepare and commit. If it happens,
 * commit refuses advancement and the next prepare restarts at row zero.
 * The caller should freeze camera/gameplay during recovery for convergence.
 */
typedef struct {
    uint8_t active;
    uint8_t next_row;
    uint8_t scroll_row;
    uint16_t revision;
    uint8_t prepared;
    uint8_t prepared_row;
} pl_pnt_ring_recovery;

typedef struct {
    uint16_t vram_address;
    uint8_t row[32];
} pl_pnt_ring_transfer;

void pl_pnt_ring_recovery_init(pl_pnt_ring_recovery *r);
/* Return 1 if a complete row can be uploaded during the next VBlank.
 * The transfer is a snapshot; cannot be reused after an edit/scroll change.
 */
uint8_t pl_pnt_ring_recovery_prepare(pl_pnt_ring_recovery *r,
        const pl_pnt_dirty_queue *q, const pl_world_collision *world,
        uint8_t scroll_row, pl_pnt_ring_transfer *transfer);
/* Must only be called after successful physical VRAM upload of prepared row.
 * Return 1 only when the entire 32-row ring is coherent; this also clears
 * the queue overflow latch. Any edited/scroll-changed preparation is rejected.
 */
uint8_t pl_pnt_ring_recovery_commit(pl_pnt_ring_recovery *r,
        pl_pnt_dirty_queue *q, uint8_t scroll_row);
#endif
