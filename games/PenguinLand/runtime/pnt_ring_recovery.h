#ifndef PENGUINLAND_PNT_RING_RECOVERY_H
#define PENGUINLAND_PNT_RING_RECOVERY_H
#include <stdint.h>
#include "pnt_dirty_queue.h"

/* Resynchronize physical PNT after overflow or interrupted transfers.
 * Default mode rewrites all 32 physical rows; PL_PNT_SPARSE_RECOVERY
 * rewrites only marked slots (including torn rows and pending dirty cells).
 * The caller chooses how many VBlank chunks make up a prepared 32-byte row
 * and commits it ONLY after the entire row is in VRAM.
 * WORLD revisions or camera movement invalidate an in-flight snapshot.
 * Keep scrolling frozen until the recovery mask/full ring is reconciled.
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
 * Return 1 only when the recovery is complete: all 32 rows in default mode,
 * or every marked physical slot in sparse mode. The overflow latch is then
 * cleared; edited/scroll-changed preparations are rejected.
 */
uint8_t pl_pnt_ring_recovery_commit(pl_pnt_ring_recovery *r,
        pl_pnt_dirty_queue *q, uint8_t scroll_row);
#endif
