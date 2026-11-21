#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "terrain_c0_world.h"
uint8_t pl_c0_world_apply(pl_c0_world_adapter *adapter,
                          uint8_t x, uint8_t y, uint8_t scroll_row,
                          const pl_c0_transition *phase,
                          const uint8_t visual_ids[4])
{
    uint8_t i, flags=PL_C0_WORLD_APPLIED;
    if (!adapter || !adapter->logical_classes || !adapter->world ||
        !adapter->world->world_pnt || !adapter->dirty || !phase ||
        !visual_ids || !phase->changed || phase->phase<1U ||
        phase->phase>5U ||
        phase->new_class!=(uint8_t)((phase->phase>=3U)?0x60U:0x00U) ||
        x>30U || y>108U || (x&1U) || (y&1U) || scroll_row>86U)
        return PL_C0_WORLD_INVALID;
    for (i=0;i<4U;++i) {
        uint8_t tx=(uint8_t)(x+(i&1U));
        uint8_t ty=(uint8_t)(y+(i>>1));
        uint8_t result;
        adapter->logical_classes[(uint16_t)ty*PL_WORLD_WIDTH+tx]=phase->new_class;
        result=pl_pnt_dirty_edit(adapter->dirty,adapter->world,tx,ty,
                                 visual_ids[i],scroll_row);
        if (result==PL_PNT_EDIT_QUEUED) flags|=PL_C0_WORLD_QUEUED;
        else if (result==PL_PNT_EDIT_NONRESIDENT) flags|=PL_C0_WORLD_NONRESIDENT;
        else if (result==PL_PNT_EDIT_RESYNC) flags|=PL_C0_WORLD_RESYNC;
        else return PL_C0_WORLD_INVALID; /* unreachable after preflight */
    }
    return flags;
}
