#ifndef PENGUINLAND_PNT_FRAME_SCHEDULER_H
#define PENGUINLAND_PNT_FRAME_SCHEDULER_H
#include <stdint.h>
#include "runtime_bank_policy.h"
#include "pnt_ring_recovery.h"

/* Pure frame-to-VDP plan. A single transfer is prepared OUTSIDE VBlank.
 * Consumer sends R#23 first, then OTIR for a ROW/RECOVERY or one-byte PNT
 * for DIRTY, then calls commit ONLY after the physical transfer succeeds.
 * SAT writes use the remaining VBlank budget, outside this module.
 * During recovery camera must freeze; the caller must honor frozen_scroll.
 */
#define PL_PNT_TX_NONE 0
#define PL_PNT_TX_ROW 1
#define PL_PNT_TX_DIRTY 2
#define PL_PNT_TX_RECOVERY 3

typedef struct {
    uint8_t kind;
    uint8_t scroll_row;
    uint16_t vram_address;
    uint8_t size;
    uint8_t bytes[32];
    uint16_t revision;
    uint8_t x;
    uint8_t y;
} pl_pnt_frame_transfer;

typedef struct {
    uint8_t scroll_row;
    uint8_t pending;
    pl_pnt_ring_recovery recovery;
    pl_pnt_frame_transfer transfer;
} pl_pnt_frame_scheduler;

void pl_pnt_frame_scheduler_init(pl_pnt_frame_scheduler *s, uint8_t scroll_row) PL_RUNTIME_ABI;
/* proposed top row is either unchanged or exactly +1; no skips.
 * Return transfer kind; zero means no PNT work (but camera may have
 * advanced only if commit() is called). A pending transfer is not replaced.
 */
uint8_t pl_pnt_frame_prepare(pl_pnt_frame_scheduler *s,
        const pl_pnt_dirty_queue *q, const pl_world_collision *world,
        uint8_t requested_scroll_row) PL_RUNTIME_ABI;
/* Acknowledge physical upload; returns 1 on success, 0 on invalidation.
 * For NONE, use commit to acknowledge a frame with no PNT transfer.
 */
uint8_t pl_pnt_frame_commit(pl_pnt_frame_scheduler *s,
        pl_pnt_dirty_queue *q, const pl_world_collision *world) PL_RUNTIME_ABI;
/* Cancel a transaction that may have written only a subset of its bytes.
 * Latch resynchronization even if the dirty queue had not overflowed:
 * default rebuilds the full ring, sparse mode rebuilds marked affected slots.
 * The physical PNT may now contain torn/stale row data.
 * No queue edits are discarded. Caller must separately abort its chunk
 * snapshot. Any camera advancement must remain frozen until recovery.
 * Returns 1 if a pending transfer was aborted, 0 otherwise.
 */
uint8_t pl_pnt_frame_abort_partial(pl_pnt_frame_scheduler *s,
        pl_pnt_dirty_queue *q) PL_RUNTIME_ABI;
#endif
