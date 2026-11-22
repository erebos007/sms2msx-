#include <stdint.h>
#include "egg_state12.h"
#include "egg_state12_prefilter.h"
static uint8_t query(uint8_t x,uint8_t y,void *ctx) {
    (void)ctx;
    return (uint8_t)((y==80 && (x==98 || x==108))?0:0x60);
}
int main(void) {
    volatile uint8_t *r=(volatile uint8_t *)0xd800;
    pl_egg12_actor_slot actors[3]={{0,0,0},{0,0,0},{0,0,0}};
    pl_egg12_decision d;
    pl_egg12_c580 a={0,0,0,0,0};
    uint16_t x=0x6740;
    uint8_t state=0x12;
    uint8_t route=pl_egg12_prefilter_c580(state,&x,&a);
    r[0]=0xe1;r[1]=route;
    if(route!=PL_EGG12_PREFILTER_TERRAIN)goto done;
    route=pl_egg12_probe(state,103,80,query,0,actors,&d);
    r[2]=route;r[3]=d.left_class;r[4]=d.right_class;
    if(route!=PL_EGG12_ELIGIBLE || d.left_class || d.right_class)goto done;
    if(pl_egg12_commit_state13(&state,&d,0))goto done;
    r[5]=state;
    r[0]=0xa5;
 done:
    for(;;){}
    return 0;
}