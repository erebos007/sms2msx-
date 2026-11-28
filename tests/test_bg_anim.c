#include <assert.h>
#include <stdint.h>
#include "../games/PenguinLand/runtime/bg_anim.h"

int main(void)
{
    static const uint8_t expected[]={1,2,3,4,5,4,3,2,1,0,1};
    uint16_t service=0;
    uint8_t event=0;
    pl_bg_anim_init();
    assert(pl_bg_anim_frame==0);
    while(event<sizeof(expected)) {
        ++service;
        if(pl_bg_anim_tick()) {
            assert(pl_bg_anim_frame==expected[event]);
            if(event==0) assert(service==1);
            if(event>0 && event<5) assert(service==(uint16_t)(1U+event*8U));
            if(event==5) assert(service==42U);
            if(event==10) assert(service==106U);
            ++event;
        }
    }
    return 0;
}
