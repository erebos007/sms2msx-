#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include "egg_state12_prefilter.h"
int main(void) {
    pl_egg12_c580 a={0,0,0,0,0};
    uint16_t eggx=0x6740;
    assert(pl_egg12_prefilter_c580(0x12,&eggx,&a)==PL_EGG12_PREFILTER_TERRAIN);
    a.state=0x32;
    assert(pl_egg12_prefilter_c580(0x12,&eggx,&a)==PL_EGG12_PREFILTER_UNKNOWN);
    a.rectangle_known=1;a.point_inside=0;
    assert(pl_egg12_prefilter_c580(0x12,&eggx,&a)==PL_EGG12_PREFILTER_TERRAIN);
    a.point_inside=1;a.field33=1;
    assert(pl_egg12_prefilter_c580(0x12,&eggx,&a)==PL_EGG12_PREFILTER_SKIP);
    assert(eggx==0x6740);
    a.field33=0;a.vx_fp=0x0203;
    assert(pl_egg12_prefilter_c580(0x12,&eggx,&a)==PL_EGG12_PREFILTER_SKIP);
    assert(eggx==0x6943);
    eggx=0xffff;a.vx_fp=2;
    assert(pl_egg12_prefilter_c580(0x12,&eggx,&a)==PL_EGG12_PREFILTER_SKIP);
    assert(eggx==1);
    assert(pl_egg12_prefilter_c580(0x13,&eggx,&a)==PL_EGG12_PREFILTER_INVALID);
    assert(pl_egg12_prefilter_c580(0x12,0,&a)==PL_EGG12_PREFILTER_INVALID);
    assert(pl_egg12_prefilter_c580(0x12,&eggx,0)==PL_EGG12_PREFILTER_INVALID);
    puts("PASS H08 C580 prefilter branch, unknown rectangle and wrapping 8.8 X motion");
    return 0;
}