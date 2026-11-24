#ifndef PL_EGG13_VERTICAL_H
#define PL_EGG13_VERTICAL_H
#include <stdint.h>
/* SMS source: 1613h sets entry Vy=0, 0A82h integrates Y+=Vy then
 * Vy+=IY+24h (0x40 from 14C1h); at positive integer speeds >=7,
 * clear the fractional byte while preserving the integer speed.
 * The 24-bit-range WORLD 8.8 coordinate is MSX-specific to avoid wrap at Y256.
 * C297 pause and actor-driven state transitions are caller decisions. */
static uint32_t pl_egg13_integrate_y(uint32_t y_fp,uint16_t *vy_fp)
{
    uint16_t v=*vy_fp;
    y_fp+=(uint32_t)v;
    v=(uint16_t)(v+0x0040U);
    if(v>=0x0700U) v&=0xff00U;
    *vy_fp=v;
    return y_fp;
}
#endif
