#include "actor_pair.h"

uint8_t pl_sms_interval_carry(uint8_t h, uint8_t l,
                              uint8_t d, uint8_t e)
{
    /* ROM 0C88h: CP D / JR NC, ... / CP D / CCF / RET;
       else CP E / RET. Do not replace with generic AABB overlap:
       its behaviour differs when 8-bit endpoints wrap. */
    if (h >= d) return (uint8_t)(h < e);
    return (uint8_t)(l >= d);
}

static uint8_t sum2(uint8_t a, uint8_t b)
{
    return (uint8_t)((uint16_t)a + b);
}

uint8_t pl_sms_actor_pair_check(const pl_sms_pair_actor *source,
                                pl_sms_pair_actor *target)
{
    uint8_t sample_y, target_y, target_y_end;
    uint8_t source_x, source_x_end, target_x, target_x_end;
    /* The 0BF1h JR skips the XOR A byte. Vertical H=L=IY.Y+11+12. */
    sample_y = sum2(sum2(source->y, source->y_offset), source->y_extent);
    target_y = sum2(target->y, target->y_offset);
    target_y_end = sum2(target_y, target->y_extent);
    if (!pl_sms_interval_carry(sample_y, sample_y, target_y, target_y_end)) {
        target->interaction = 0;
        return 0;
    }
    source_x = sum2(source->x, source->x_offset);
    source_x_end = sum2(source_x, source->x_extent);
    target_x = sum2(target->x, target->x_offset);
    target_x_end = sum2(target_x, target->x_extent);
    if (!pl_sms_interval_carry(source_x, source_x_end, target_x, target_x_end)) {
        target->interaction = 0;
        return 0;
    }
    target->interaction = 1;
    target->other_subtype = source->subtype;
    return 1;
}

uint8_t pl_sms_point_in_actor(uint8_t x, uint8_t y,
                              const pl_sms_pair_actor *target)
{
    uint8_t start, end;
    start = sum2(target->y, target->y_offset);
    end = sum2(start, target->y_extent);
    if (!pl_sms_interval_carry(y, y, start, end)) return 0;
    start = sum2(target->x, target->x_offset);
    end = sum2(start, target->x_extent);
    return pl_sms_interval_carry(x, x, start, end);
}
