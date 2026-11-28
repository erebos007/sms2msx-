#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "terrain_mutation_world.h"
uint8_t pl_terrain_world_set2x2(pl_terrain_world *a, uint8_t x, uint8_t y,
                                uint8_t scroll_row, uint8_t new_class,
                                const uint8_t visual_ids[4])
{
    uint8_t i, result=PL_TERRAIN_APPLY_OK;
    if(!a || !a->classes || !a->world || !a->world->world_pnt ||
       !a->dirty || !visual_ids || x>30U || y>108U ||
       (x&1U) || (y&1U) || scroll_row>PL_WORLD_MAX_SCROLL_ROW ||
       (new_class&0x0fU)) return PL_TERRAIN_APPLY_INVALID;
    for(i=0U;i<4U;++i) {
        uint8_t tx=(uint8_t)(x+(i&1U)), ty=(uint8_t)(y+(i>>1));
        uint8_t edit;
        a->classes[(uint16_t)ty*PL_WORLD_WIDTH+tx]=new_class;
        edit=pl_pnt_dirty_edit(a->dirty,a->world,tx,ty,
                               visual_ids[i],scroll_row);
        if(edit==PL_PNT_EDIT_QUEUED) result|=PL_TERRAIN_APPLY_QUEUED;
        else if(edit==PL_PNT_EDIT_NONRESIDENT) result|=PL_TERRAIN_APPLY_NONRESIDENT;
        else if(edit==PL_PNT_EDIT_RESYNC) result|=PL_TERRAIN_APPLY_RESYNC;
        else return PL_TERRAIN_APPLY_INVALID; /* impossible after preflight */
    }
    return result;
}