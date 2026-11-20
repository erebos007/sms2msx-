#include "world_collision.h"
uint8_t pl_world_is_solid(uint16_t tile_x, uint16_t tile_y, void *ctx)
{
    const pl_world_collision *w=(const pl_world_collision *)ctx;
    if (tile_x>=PL_WORLD_WIDTH || tile_y>=PL_WORLD_HEIGHT) return 1;
    if (!w || !w->world_pnt || !w->solid_ids) return 1; /* fail closed */
    return w->solid_ids[w->world_pnt[tile_y*PL_WORLD_WIDTH+tile_x]] != 0;
}
uint8_t pl_world_replace_tile(pl_world_collision *w,
                              uint16_t tile_x, uint16_t tile_y, uint8_t tile_id)
{
    if (!w || !w->world_pnt || tile_x>=PL_WORLD_WIDTH || tile_y>=PL_WORLD_HEIGHT)
        return 0;
    w->world_pnt[tile_y*PL_WORLD_WIDTH+tile_x]=tile_id;
    return 1;
}
