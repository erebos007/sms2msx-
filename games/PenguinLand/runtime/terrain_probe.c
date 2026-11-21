#include "terrain_probe.h"
void pl_sms_probe_07a6(uint8_t x, uint8_t y, pl_sms_class_query query,
                        void *context, pl_sms_terrain_samples *samples)
{
    if (!query || !samples) return;
    samples->first = query((uint8_t)(x - 5U), y, context);
    samples->second = query((uint8_t)(x + 5U), y, context);
}
void pl_sms_probe_07e5(uint8_t caller_b, uint8_t y, pl_sms_class_query query,
                        void *context, pl_sms_terrain_samples *samples)
{
    if (!query || !samples) return;
    samples->first = query(caller_b, (uint8_t)(y - 1U), context);
    samples->second = query(caller_b, (uint8_t)(y - 13U), context);
}
uint8_t pl_sms_probe_07cb_x(uint8_t x, uint8_t subtype, uint8_t vx_high)
{
    /* ROM 0828h signed offsets: subtype 0=-6, 1=-9, 2=+62.
     * Negative IY+10h retains offset; nonnegative negates it. */
    static const uint8_t offsets[3] = {0xfaU, 0xf7U, 0x3eU};
    uint8_t offset;
    if (subtype >= 3U) return x; /* Unsupported subtype; not a verified probe. */
    offset=offsets[subtype];
    if ((vx_high & 0x80U)==0U) offset=(uint8_t)(0U-offset);
    return (uint8_t)(x+offset);
}
uint8_t pl_sms_player_state04_stop(const pl_sms_terrain_samples *samples)
{
    return samples ? (uint8_t)((samples->first & 0xe0U)!=0U) : 0U;
}
uint8_t pl_sms_secondary_state13_stop(const pl_sms_terrain_samples *samples)
{
    return samples ? (uint8_t)(((samples->first | samples->second)&0xe0U)!=0U) : 0U;
}
