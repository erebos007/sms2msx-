#ifdef PL_MUTABLE_BANKED
#pragma bank 5 /* H32 isolated from bank4's trace-critical 343-byte margin */
#endif
#include "rock40_h32_world.h"
uint8_t pl_h32_clear_world(uint8_t x,uint8_t y,void *context)
{
    pl_h32_world_bridge *b=(pl_h32_world_bridge *)context;
    uint8_t i,status;
    if(!b || !b->terrain || !b->scheduler || !b->empty_art ||
       !b->terrain->classes || !b->terrain->dirty ||
       !b->terrain->world || !b->terrain->world->world_pnt ||
       b->scheduler->pending || x>30U || y>108U ||
       (x&1U) || (y&1U) || b->scheduler->scroll_row>86U)
        return PL_H32_REJECT;
    /* Source H32 transitions all four class40 cells in one actor service.
     * Preflight every cell before entering the existing WORLD/PNT writer. */
    for(i=0;i<4U;++i) {
        uint8_t tx=(uint8_t)(x+(i&1U)),ty=(uint8_t)(y+(i>>1));
        if(b->terrain->classes[(uint16_t)ty*32U+tx]!=0x40U)
            return PL_H32_REJECT;
    }
    status=pl_terrain_world_set2x2(b->terrain,x,y,
                                  b->scheduler->scroll_row,0U,b->empty_art);
    b->result=status;
    return (uint8_t)((status&PL_TERRAIN_APPLY_OK)!=0U);
}

/* The playable H32 path does NOT pass a banked callback as a plain function
 * pointer across ROM banks; this direct bank5 entry handles the transition. */
uint8_t pl_h32_clear_rock_world(pl_h32_rock *r,pl_h32_world_bridge *b)
{
    if(!r || r->state!=PL_H32_ROCK_PUSH || r->removed_terrain)
        return PL_H32_REJECT;
    if(!pl_h32_clear_world(r->macro_x,r->macro_y,b))
        return PL_H32_REJECT;
    r->removed_terrain=1U;
    return PL_H32_OK;
}
