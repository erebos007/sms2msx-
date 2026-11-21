#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "pnt_dirty_queue.h"
void pl_pnt_dirty_reset(pl_pnt_dirty_queue *q)
{
    if (!q) return;
    q->count=0;
    q->needs_resync=0;
    q->revision=0;
}
uint8_t pl_pnt_dirty_edit(pl_pnt_dirty_queue *q, pl_world_collision *world,
                          uint8_t x, uint8_t y, uint8_t tile_id,
                          uint8_t scroll_row)
{
    uint8_t i;
    uint16_t address;
    if (!q || !world || !world->world_pnt ||
        !pl_world_replace_tile(world,x,y,tile_id)) return PL_PNT_EDIT_INVALID;
    ++q->revision;
    if (q->needs_resync) return PL_PNT_EDIT_RESYNC;
    if (!pl_world_ring_pnt_address(x,y,scroll_row,&address))
        return PL_PNT_EDIT_NONRESIDENT;
    for (i=0;i<q->count;++i)
        if (q->cells[i].x==x && q->cells[i].y==y)
            return PL_PNT_EDIT_QUEUED;
    if (q->count==PL_PNT_DIRTY_CAPACITY) {
        q->needs_resync=1;
        return PL_PNT_EDIT_RESYNC;
    }
    q->cells[q->count].x=x;
    q->cells[q->count].y=y;
    ++q->count;
    return PL_PNT_EDIT_QUEUED;
}
static void remove_cell(pl_pnt_dirty_queue *q, uint8_t i)
{
    uint8_t j;
    for (j=i+1;j<q->count;++j) q->cells[j-1]=q->cells[j];
    --q->count;
}
uint8_t pl_pnt_dirty_flush(pl_pnt_dirty_queue *q,
                           const pl_world_collision *world,
                           uint8_t scroll_row, uint16_t replaced_world_row,
                           uint8_t budget, pl_pnt_write_fn write, void *ctx)
{
    uint8_t index=0, written=0;
    if (!q || !world || !world->world_pnt || !write || q->needs_resync)
        return 0;
    while (index<q->count) {
        uint8_t x=q->cells[index].x, y=q->cells[index].y;
        uint16_t address;
        if (y==replaced_world_row ||
            !pl_world_ring_pnt_address(x,y,scroll_row,&address)) {
            remove_cell(q,index);
            continue;
        }
        if (written>=budget) break;
        write(address,world->world_pnt[(uint16_t)y*PL_WORLD_WIDTH+x],ctx);
        ++written;
        remove_cell(q,index);
    }
    return written;
}
