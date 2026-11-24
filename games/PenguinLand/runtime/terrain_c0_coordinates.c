#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "terrain_c0_coordinates.h"
#include "world_collision.h"
uint16_t pl_sms_name_address_0766(uint8_t x_pixel,uint8_t y_pixel,
                                  uint8_t c15b_scroll)
{
    uint16_t sum;
    uint8_t a, row;
    if(y_pixel>=0xc0U || c15b_scroll>=0xe0U) return PL_SMS_NAME_INVALID;
    sum=(uint16_t)c15b_scroll+(uint16_t)y_pixel;
    a=(uint8_t)sum;
    /* ROM 076C ADD A,C; JR C,+4; CP E0; JR C,+2; ADD A,20h.
     * The CARRY test matters after the sum exceeds FFh. */
    if(sum>=256U || a>=0xe0U) a=(uint8_t)(a+0x20U);
    row=(uint8_t)((a&0xf8U)>>3);
    return (uint16_t)(PL_SMS_NAME_BASE+(uint16_t)row*64U+
                      (uint16_t)(x_pixel>>3)*2U);
}
uint8_t pl_sms_make_anchor(uint16_t absolute_scroll_px,uint8_t c15b_scroll,
                           pl_sms_world_anchor *out)
{
    if(!out) return 0;
    out->anchor_valid=0;
    if(absolute_scroll_px>PL_WORLD_MAX_SCROLL_ROW*8U || c15b_scroll>=224U ||
       (uint8_t)(absolute_scroll_px%224U)!=c15b_scroll)
        return 0;
    out->world_top_row=(uint8_t)(absolute_scroll_px>>3);
    out->physical_top_row=(uint8_t)(c15b_scroll>>3);
    out->anchor_valid=1;
    return 1;
}
uint8_t pl_c0_name_to_world(uint16_t sms_name_addr,
                            const pl_sms_world_anchor *anchor,
                            pl_c0_world_coord *out)
{
    uint16_t offset;
    uint8_t x, physical, delta;
    if(!out || !anchor || anchor->anchor_valid!=1U ||
       anchor->world_top_row>PL_WORLD_MAX_SCROLL_ROW || anchor->physical_top_row>=28U ||
       sms_name_addr<PL_SMS_NAME_BASE || sms_name_addr>=0x4000U ||
       (sms_name_addr&0x0043U)!=0U ||
       ((anchor->world_top_row^anchor->physical_top_row)&1U)!=0U)
        return 0;
    offset=(uint16_t)(sms_name_addr-PL_SMS_NAME_BASE);
    physical=(uint8_t)(offset>>6);
    if(physical>=PL_SMS_SCROLLED_ROWS) return 0;
    x=(uint8_t)((offset>>1)&31U);
    if(physical>=anchor->physical_top_row)
        delta=(uint8_t)(physical-anchor->physical_top_row);
    else
        delta=(uint8_t)(physical+28U-anchor->physical_top_row);
    if(delta>=PL_SMS_SCROLLED_ROWS-1U ||
       (uint16_t)anchor->world_top_row+delta+1U>=110U)
        return 0;
    out->x=x;
    out->y=(uint8_t)(anchor->world_top_row+delta);
    return 1;
}
