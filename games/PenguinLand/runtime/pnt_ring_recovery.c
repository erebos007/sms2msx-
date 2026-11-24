#include "pnt_ring_recovery.h"

void pl_pnt_ring_recovery_init(pl_pnt_ring_recovery *r)
{
    if (!r) return;
    r->active=0;
    r->next_row=0;
    r->scroll_row=0;
    r->revision=0;
    r->prepared=0;
    r->prepared_row=0;
}

uint8_t pl_pnt_ring_recovery_prepare(pl_pnt_ring_recovery *r,
        const pl_pnt_dirty_queue *q, const pl_world_collision *world,
        uint8_t scroll_row, pl_pnt_ring_transfer *transfer)
{
    uint16_t world_row;
    uint8_t i;
    if (!r || !q || !world || !world->world_pnt || !transfer ||
        !q->needs_resync || scroll_row>PL_WORLD_MAX_SCROLL_ROW) return 0;
    if (!r->active || r->scroll_row!=scroll_row ||
        r->revision!=q->revision) {
        r->active=1;
        r->next_row=0;
        r->scroll_row=scroll_row;
        r->revision=q->revision;
    }
#ifdef PL_PNT_SPARSE_RECOVERY
    /* Skip untouched physical rows. Preserve cursor order so a revision
     * abort restarts scanning at zero without losing previously cleared bits. */
    while (r->next_row<32) {
        uint8_t slot=(uint8_t)((scroll_row+r->next_row)&31u);
        if(q->resync_slots[slot>>3] & (uint8_t)(1u<<(slot&7u))) break;
        ++r->next_row;
    }
#endif
    if (r->next_row>=32) return 0;
    /* Sequence is world top row through top+31, but ring slot follows
     * absolute world row modulo 32 (independent of scroll position). */
    world_row=(uint16_t)scroll_row+r->next_row;
    transfer->vram_address=(uint16_t)(PL_WORLD_PNT_BASE+
        (uint16_t)(world_row&31U)*PL_WORLD_WIDTH);
#ifdef PL_EGG_PLAYABLE
    if(world_row>=PL_WORLD_HEIGHT) pl_postmap_stage_row(world_row,transfer->row);
    else
#endif
    for (i=0;i<32;++i) {
        transfer->row[i]=(world_row<PL_WORLD_HEIGHT)
            ? world->world_pnt[world_row*PL_WORLD_WIDTH+i] : 0;
    }
    r->prepared=1;
    r->prepared_row=r->next_row;
    return 1;
}

uint8_t pl_pnt_ring_recovery_commit(pl_pnt_ring_recovery *r,
        pl_pnt_dirty_queue *q, uint8_t scroll_row)
{
    if (!r || !q || !r->active || !r->prepared || !q->needs_resync)
        return 0;
    r->prepared=0;
    if (r->scroll_row!=scroll_row || r->revision!=q->revision ||
        r->prepared_row!=r->next_row) {
        r->active=0; /* retry from row zero at next prepare */
        return 0;
    }
#ifdef PL_PNT_SPARSE_RECOVERY
    {
        uint8_t slot=(uint8_t)((scroll_row+r->next_row)&31u);
        q->resync_slots[slot>>3] &= (uint8_t)~(1u << (slot&7u));
    }
#endif
    ++r->next_row;
#ifdef PL_PNT_SPARSE_RECOVERY
    {
        uint8_t i,any=0;
        for(i=0;i<4;++i) any|=q->resync_slots[i];
        if(!any) {
            pl_pnt_dirty_reset(q);
            r->active=0;
            return 1;
        }
    }
#else
    if (r->next_row==32) {
        /* Only this full successful pass may acknowledge overflow. */
        pl_pnt_dirty_reset(q);
        r->active=0;
        return 1;
    }
#endif
    return 0;
}
