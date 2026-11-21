#include "sprite_sat.h"
uint8_t sms2msx_sat_fullscreen_world_y(uint16_t world_y, uint8_t *raw_y)
{
    uint8_t candidate = (uint8_t)(world_y - 1u);
    if (!raw_y || candidate == SMS2MSX_SAT_Y_TERMINATOR) return 0;
    *raw_y = candidate;
    return 1;
}
