#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "pnt_frame_scheduler.h"

static void remove_dirty(pl_pnt_dirty_queue *q, uint8_t index)
{
    uint8_t j;
    for (j=(uint8_t)(index+1); j<q->count; ++j)
        q->cells[j-1]=q->cells[j];
    --q->count;
}

/* Drop obsolete queued cells only after a successful streamed row upload.
 * This is needed even when the corresponding cell was not first in queue. */
static void prune_after_stream(pl_pnt_dirty_queue *q, uint8_t new_top,
                               uint16_t replaced_row)
{
    uint8_t i=0;
    while (i<q->count) {
        uint8_t y=q->cells[i].y;
        if ((uint16_t)y==replaced_row || y<new_top ||
            (uint16_t)(y-new_top)>=32U) remove_dirty(q,i);
        else ++i;
    }
}

void pl_pnt_frame_scheduler_init(pl_pnt_frame_scheduler *s, uint8_t scroll_row)
{
    if (!s) return;
    s->scroll_row=scroll_row;
    s->pending=0;
    s->transfer.kind=PL_PNT_TX_NONE;
    pl_pnt_ring_recovery_init(&s->recovery);
}

uint8_t pl_pnt_frame_prepare(pl_pnt_frame_scheduler *s,
        const pl_pnt_dirty_queue *q, const pl_world_collision *world,
        uint8_t requested_scroll_row)
{
    pl_pnt_frame_transfer *t;
    uint8_t i;
    uint16_t world_row;
    if (!s || !q || !world || !world->world_pnt || s->pending ||
        s->scroll_row>PL_WORLD_MAX_SCROLL_ROW || requested_scroll_row>PL_WORLD_MAX_SCROLL_ROW) return PL_PNT_TX_NONE;
    t=&s->transfer;
    t->kind=PL_PNT_TX_NONE;
    t->scroll_row=s->scroll_row;
    t->revision=q->revision;
    t->size=0;
    if (q->needs_resync) {
        pl_pnt_ring_transfer r;
        /* Ignore requested camera movement, making the freeze observable. */
        if (!pl_pnt_ring_recovery_prepare(&s->recovery,q,world,
                    s->scroll_row,&r)) return PL_PNT_TX_NONE;
        t->kind=PL_PNT_TX_RECOVERY;
        t->vram_address=r.vram_address;
        t->size=32;
        for (i=0;i<32;++i) t->bytes[i]=r.row[i];
    } else if (requested_scroll_row==(uint8_t)(s->scroll_row+1)) {
        world_row=(uint16_t)requested_scroll_row+31U;
        t->scroll_row=requested_scroll_row;
        t->kind=PL_PNT_TX_ROW;
        t->vram_address=(uint16_t)(PL_WORLD_PNT_BASE+
            (world_row&31U)*32U);
        t->size=32;
#ifdef PL_EGG_PLAYABLE
        if(world_row>=PL_WORLD_HEIGHT) pl_postmap_stage_row(world_row,t->bytes);
        else
#endif
        for (i=0;i<32;++i) t->bytes[i]=(world_row<PL_WORLD_HEIGHT)
            ? world->world_pnt[world_row*32U+i] : 0;
    } else if (requested_scroll_row==s->scroll_row) {
        for (i=0;i<q->count;++i) {
            uint16_t address;
            uint8_t x=q->cells[i].x, y=q->cells[i].y;
            if (!pl_world_ring_pnt_address(x,y,s->scroll_row,&address))
                continue;
            t->kind=PL_PNT_TX_DIRTY;
            t->vram_address=address;
            t->size=1;
            t->bytes[0]=world->world_pnt[(uint16_t)y*32U+x];
            t->x=x; t->y=y;
            break;
        }
    } else return PL_PNT_TX_NONE;
    s->pending=1;
    return t->kind;
}

uint8_t pl_pnt_frame_commit(pl_pnt_frame_scheduler *s,
        pl_pnt_dirty_queue *q, const pl_world_collision *world)
{
    pl_pnt_frame_transfer *t;
    uint8_t i;
    if (!s || !q || !world || !world->world_pnt || !s->pending)
        return 0;
    s->pending=0;
    t=&s->transfer;
    /* On revision mismatch an in-flight write may have stale contents.
     * Keep the pending world edit for retry; for ROW restart next frame.
     * On overflow, switch to complete ring recovery. */
    if (t->revision!=q->revision) {
        if (t->kind==PL_PNT_TX_RECOVERY) s->recovery.active=0;
        return 0;
    }
    if (t->kind==PL_PNT_TX_RECOVERY) {
        (void)pl_pnt_ring_recovery_commit(&s->recovery,q,s->scroll_row);
        return 1;
    }
    if (q->needs_resync) return 0;
    if (t->kind==PL_PNT_TX_ROW) {
        s->scroll_row=t->scroll_row;
        prune_after_stream(q,t->scroll_row,(uint16_t)t->scroll_row+31U);
    } else if (t->kind==PL_PNT_TX_DIRTY) {
        for (i=0;i<q->count;++i)
            if (q->cells[i].x==t->x && q->cells[i].y==t->y) {
                remove_dirty(q,i);
                break;
            }
    }
    return 1;
}

uint8_t pl_pnt_frame_abort_partial(pl_pnt_frame_scheduler *s,
        pl_pnt_dirty_queue *q)
{
    if (!s || !q || !s->pending) return 0;
    /* No commit: previous chunks may have overwritten the physical ring. */
#ifdef PL_PNT_SPARSE_RECOVERY
    if(s->transfer.kind==PL_PNT_TX_ROW ||
       s->transfer.kind==PL_PNT_TX_RECOVERY ||
       s->transfer.kind==PL_PNT_TX_DIRTY)
        pl_pnt_dirty_force_resync(q,s->scroll_row,
            (uint8_t)(((s->transfer.vram_address-PL_WORLD_PNT_BASE)>>5)&31u));
    else q->needs_resync=1;
#else
    q->needs_resync=1;
#endif
    s->pending=0;
    s->transfer.kind=PL_PNT_TX_NONE;
    s->recovery.active=0;
    s->recovery.prepared=0;
    return 1;
}
