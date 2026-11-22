#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "egg_state12_prefilter.h"
uint8_t pl_egg12_prefilter_c580(uint8_t egg_state,uint16_t *egg_x_fp,
    const pl_egg12_c580 *actor)
{
    if(!egg_x_fp||!actor||egg_state!=0x12U)return PL_EGG12_PREFILTER_INVALID;
    /* 14F4..14F9: actor C580 not state32 -> H25 terrain checks. */
    if(actor->state!=0x32U)return PL_EGG12_PREFILTER_TERRAIN;
    /* 1502 CALL 0C37; absent rectangle measurement must not pass. */
    if(!actor->rectangle_known)return PL_EGG12_PREFILTER_UNKNOWN;
    if(!actor->point_inside)return PL_EGG12_PREFILTER_TERRAIN;
    /* 1508..150C: flag nonzero bypasses event without movement. */
    if(actor->field33!=0U)return PL_EGG12_PREFILTER_SKIP;
    /* 150F..1522: add C580's 8.8 X velocity to egg 8.8 X,
     * *not* to egg's velocity field; result wraps in 16 bits. */
    *egg_x_fp=(uint16_t)(*egg_x_fp+actor->vx_fp);
    return PL_EGG12_PREFILTER_SKIP;
}