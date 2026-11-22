#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "button2_terrain.h"
#include "egg_state12.h"
static uint8_t class_world[32U*110U];
static uint8_t class_at(uint8_t x,uint8_t y,void *unused) {
    (void)unused;
    if(y>=192U)return 0; /* original 0744 screen-Y out-of-view */
    return class_world[(uint16_t)(y/8U)*32U+(uint8_t)(x/8U)];
}
int main(void) {
    pl_b2_terrain_state state;
    pl_b2_terrain_write writes[PL_B2_MAX_WRITES];
    pl_egg12_actor_slot actors[3]={{0,0,0},{0,0,0},{0,0,0}};
    pl_egg12_decision decision;
    unsigned tick;
    uint8_t count,stage=0,k;
    uint8_t egg_state=0x12;
    memset(class_world,0,sizeof class_world);
    /* Same first-row cells from H23/H25: 3A98/3A9A = (12,10)/(13,10).
     * The source physical macrocell is (6,5), original class20.
     * No actual egg state is mutated in this scenario. */
    for(k=0;k<4;k++)class_world[(uint16_t)(10+(k>>1))*32U+(12+(k&1U))]=0x20;
    pl_b2_init(&state);
    assert(pl_b2_request_natural20(&state,0x20U,12U,10U,1U));
    for(tick=1;tick<=63;tick++) {
        count=pl_b2_service(&state,PL_B2_TICK_NATURAL20,writes);
        if(count) {
            assert(count==1 && writes[0].effect==PL_B2_EFFECT_NATURAL20);
            assert(writes[0].phase==(uint8_t)(++stage));
            assert(tick==(unsigned)(3U+12U*(stage-1U)));
            for(k=0;k<4;k++)class_world[(uint16_t)(10+(k>>1))*32U+(12+(k&1U))]=writes[0].class_value;
        }
        assert(pl_egg12_probe(0x12U,103U,80U,class_at,0,actors,&decision)==
            (tick<51U?PL_EGG12_NONZERO:PL_EGG12_ELIGIBLE));
        assert(egg_state==0x12U); /* no automatic terrain→egg transition */
    }
    assert(stage==6U && !state.natural20.active);
    assert(!pl_egg12_commit_state13(&egg_state,&decision,0U));
    assert(egg_state==0x12U);
    puts("PASS H23 original six phases expose H25 egg zero-probe only after stage5; no causal assertion");
    return 0;
}