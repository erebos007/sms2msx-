#include <stdint.h>
#include <assert.h>
#include <stdio.h>
#include "terrain_c0_coordinates.h"
int main(void) {
    unsigned top,physical,dx,dy,total=0;
    for(top=0;top<=86;top++)for(physical=0;physical<32;physical++) {
        pl_sms_world_anchor a={(uint8_t)top,(uint8_t)physical,1};
        if ((top^physical)&1U) continue;
        for(dy=0;dy<31;dy++)for(dx=0;dx<16;dx++) {
            if ((top+dy)&1U) continue;
            if (top+dy+1U>=110U) continue;
            unsigned p=(physical+dy)&31;
            uint16_t name=(uint16_t)(0x3800U+p*64U+dx*4U);
            pl_c0_world_coord target={255,255};
            assert(pl_c0_name_to_world(name,&a,&target)==1U);
            assert(target.x==dx*2 && target.y==top+dy);
            ++total;
        }
        {
            uint16_t last=(uint16_t)(0x3800U+((physical+31U)&31U)*64U);
            pl_c0_world_coord target={255,255};
            assert(!pl_c0_name_to_world(last,&a,&target));
            assert(!pl_c0_name_to_world(0x37FC,&a,&target));
            assert(!pl_c0_name_to_world(0x4000,&a,&target));
            assert(!pl_c0_name_to_world(0x3802,&a,&target));
            assert(!pl_c0_name_to_world(0x3840,&a,&target));
            a.physical_top_row^=1U;
            assert(!pl_c0_name_to_world(0x3800,&a,&target));
            a.physical_top_row^=1U;
            a.anchor_valid=0;
            assert(!pl_c0_name_to_world(0x3800,&a,&target));
        }
    }
    printf("PASS SMS ring anchor: %u coordinate round trips, parity/edge rejection\n", total);
    return 0;
}