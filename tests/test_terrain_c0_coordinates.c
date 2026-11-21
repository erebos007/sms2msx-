#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include "terrain_c0_coordinates.h"
int main(void)
{
    unsigned scroll,y,x,top,step,total=0,verified=0;
    pl_c0_world_coord result={0,0};
    /* Exhaustive original 0766h 8-bit carry/wrap cases. */
    for(scroll=0;scroll<224;scroll++)for(y=0;y<192;y++)for(x=0;x<256;x+=8) {
        uint16_t address=pl_sms_name_address_0766((uint8_t)x,(uint8_t)y,(uint8_t)scroll);
        unsigned row=((scroll+y)%224)/8;
        assert(address==0x3800U+row*64U+(x/8)*2U);
        ++total;
    }
    assert(pl_sms_name_address_0766(0,192,0)==PL_SMS_NAME_INVALID);
    assert(pl_sms_name_address_0766(0,0,224)==PL_SMS_NAME_INVALID);
    for(top=0;top<=86;top++) {
        pl_sms_world_anchor anchor;
        unsigned c15b=(top*8)%224;
        assert(pl_sms_make_anchor((uint16_t)(top*8), (uint8_t)c15b, &anchor));
        assert(anchor.world_top_row==top && anchor.physical_top_row==top%28);
        for(step=0;step<27;step++) {
            unsigned world_y=top+step;
            unsigned physical=world_y%28;
            if(world_y+1>=110 || (world_y&1))continue;
            for(x=0;x<32;x+=2) {
                uint16_t address=(uint16_t)(0x3800U+physical*64U+x*2U);
                assert(pl_c0_name_to_world(address,&anchor,&result));
                assert(result.x==x && result.y==world_y);
                ++verified;
            }
        }
        assert(!pl_sms_make_anchor((uint16_t)(top*8),(uint8_t)((c15b+1)%224),&anchor));
        assert(!pl_c0_name_to_world(0x3800U,&anchor,&result));
    }
    {
      pl_sms_world_anchor a;
      assert(pl_sms_make_anchor(320,96,&a));
      assert(pl_sms_name_address_0766(16,80,96)==0x3d84U);
      assert(pl_c0_name_to_world(0x3d84U,&a,&result));
      assert(result.x==2 && result.y==50);
      assert(pl_sms_make_anchor(216,216,&a));
      assert(pl_sms_name_address_0766(0,8,216)==0x3800U);
      assert(pl_c0_name_to_world(0x3800U,&a,&result));
      assert(result.y==28);
      assert(pl_sms_make_anchor(320,96,&a));
      assert(!pl_c0_name_to_world(0x3f80U,&a,&result)); /* ring row 30 unreachable */
      assert(!pl_c0_name_to_world(0x3d86U,&a,&result)); /* odd column */
      assert(!pl_c0_name_to_world(0x3dc4U,&a,&result)); /* odd row */
      assert(!pl_c0_name_to_world(0x4000U,&a,&result));
    }
    printf("PASS 0766: %u exact pixel-to-name samples, %u aligned WORLD conversions\n",total,verified);
    return 0;
}