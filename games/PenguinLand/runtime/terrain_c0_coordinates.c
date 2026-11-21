#include "terrain_c0_coordinates.h"
uint8_t pl_c0_name_to_world(uint16_t sms_name_addr,
                           const pl_sms_world_anchor *anchor,
                           pl_c0_world_coord *out)
{
    uint16_t offset;
    uint8_t x,physical,delta;
    if (!out || !anchor || anchor->anchor_valid!=1U ||
        anchor->world_top_row>86U || anchor->physical_top_row>=32U ||
        sms_name_addr<0x3800U || sms_name_addr>=0x4000U ||
        (sms_name_addr&0x0043U)!=0U ||
        ((anchor->world_top_row^anchor->physical_top_row)&1U)!=0U) return 0;
    /* Aligned 2x2 descriptor: byte selector bit0, odd column bit1,
     * odd physical row bit6 all zero. Anchor parity must preserve macrocell
     * alignment between physical name table and absolute world rows. */
    offset=(uint16_t)(sms_name_addr-0x3800U);
    x=(uint8_t)((offset>>1)&31U);
    physical=(uint8_t)((offset>>6)&31U);
    delta=(uint8_t)((physical-anchor->physical_top_row)&31U);
    /* The top-left block cannot start in the last resident row; a 2x2
     * source block must map to two successive absolute WORLD rows. */
    if (delta>=31U || (uint16_t)anchor->world_top_row+delta+1U>=110U)
        return 0;
    out->x=x;
    out->y=(uint8_t)(anchor->world_top_row+delta);
    return 1;
}