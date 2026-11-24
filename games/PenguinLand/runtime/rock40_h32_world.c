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
