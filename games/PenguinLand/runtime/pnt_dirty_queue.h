#ifndef PENGUINLAND_PNT_DIRTY_QUEUE_H
#define PENGUINLAND_PNT_DIRTY_QUEUE_H
#include <stdint.h>
#include "runtime_bank_policy.h"
#include "world_collision.h"
/* Bounded, allocation-free. Flush callback normally stages writes BEFORE
 * VBlank; the caller later performs only prepared VDP transfers in VBlank.
 */
#define PL_PNT_DIRTY_CAPACITY 16U
#define PL_PNT_NO_REPLACED_ROW 0xffffU
#define PL_PNT_EDIT_INVALID 0U
#define PL_PNT_EDIT_QUEUED 1U
#define PL_PNT_EDIT_NONRESIDENT 2U
#define PL_PNT_EDIT_RESYNC 3U

typedef struct { uint8_t x; uint8_t y; } pl_pnt_dirty_cell;
typedef struct {
    pl_pnt_dirty_cell cells[PL_PNT_DIRTY_CAPACITY];
    uint8_t count;
    uint8_t needs_resync;
    uint16_t revision; /* increments for every valid WORLD mutation */
#ifdef PL_PNT_SPARSE_RECOVERY
    uint8_t resync_slots[4]; /* 32 physical ring slots, bitmap */
#endif
} pl_pnt_dirty_queue;
typedef void (*pl_pnt_write_fn)(uint16_t addr, uint8_t tile_id, void *ctx);
void pl_pnt_dirty_reset(pl_pnt_dirty_queue *q) PL_RUNTIME_ABI;
#ifdef PL_PNT_SPARSE_RECOVERY
/* Force resync of the torn physical slot plus ALL queued resident edits.
 * The caller must freeze scrolling while this mask is consumed. */
void pl_pnt_dirty_force_resync(pl_pnt_dirty_queue *q,
        uint8_t scroll_row, uint8_t physical_slot) PL_RUNTIME_ABI;
#endif
/* Mutates authoritative WORLD map. Nonresident rows need no VRAM update.
 * On overflow, latch needs_resync: caller MUST reconcile physical PNT
 * against WORLD (all 32 rows, or tracked affected slots when compiled
 * with PL_PNT_SPARSE_RECOVERY) before clearing pending changes.
 */
uint8_t pl_pnt_dirty_edit(pl_pnt_dirty_queue *q, pl_world_collision *world,
                          uint8_t x, uint8_t y, uint8_t tile_id,
                          uint8_t scroll_row) PL_RUNTIME_ABI;
/* Compute the post-scroll ring residency BEFORE VBlank, using the scroll
 * row and incoming streamed world row for that frame. A newly streamed row
 * supersedes all single-cell writes for that same world row.
 * Budget is the maximum number of one-byte VRAM writes in this frame.
 * No writes occur while needs_resync=1.
 */
uint8_t pl_pnt_dirty_flush(pl_pnt_dirty_queue *q,
                           const pl_world_collision *world,
                           uint8_t scroll_row, uint16_t replaced_world_row,
                           uint8_t budget, pl_pnt_write_fn write, void *ctx) PL_RUNTIME_ABI;
#endif
