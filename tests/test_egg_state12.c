#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include "egg_state12.h"
typedef struct { uint8_t a,b,x1,x2,y,reads; } fixture;
static uint8_t sample(uint8_t x,uint8_t y,void *ctx) {
    fixture *m=(fixture*)ctx;
    ++m->reads;
    if(y!=m->y)return 0xff;
    if(x==m->x1)return m->a;
    if(x==m->x2)return m->b;
    return 0xff;
}
int main(void) {
    pl_egg12_actor_slot slots[3]={{0,0,0},{0,0,0},{0,0,0}};
    pl_egg12_decision result;
    uint8_t egg=0x12;
    fixture m={0x60,0x60,98,108,80,0};
    /* Original H25 egg X=103,Y=80; at frame2858 probes both class60. */
    assert(pl_egg12_probe(egg,103,80,sample,&m,slots,&result)==PL_EGG12_NONZERO);
    assert(m.reads==2 && result.left_class==0x60 && result.right_class==0x60);
    assert(!pl_egg12_commit_state13(&egg,&result,1));
    /* H23 frame2859: same cells become 00. No actors means eligible,
     * but an unknown actor pool is explicitly not permission to fall. */
    m.a=m.b=0;
    assert(pl_egg12_probe(egg,103,80,sample,&m,0,&result)==PL_EGG12_UNKNOWN);
    assert(!pl_egg12_commit_state13(&egg,&result,1));
    slots[1].active=1;
    assert(pl_egg12_probe(egg,103,80,sample,&m,slots,&result)==PL_EGG12_UNKNOWN);
    slots[1].overlap_known=1; slots[1].overlaps=1;
    assert(pl_egg12_probe(egg,103,80,sample,&m,slots,&result)==PL_EGG12_OVERLAP);
    assert(result.checked_slots==1 && !pl_egg12_commit_state13(&egg,&result,1));
    slots[1].overlaps=0;
    assert(pl_egg12_probe(egg,103,80,sample,&m,slots,&result)==PL_EGG12_ELIGIBLE);
    assert(result.checked_slots==1);
    assert(!pl_egg12_commit_state13(&egg,&result,0));
    assert(pl_egg12_commit_state13(&egg,&result,1));
    assert(egg==0x13 && !pl_egg12_commit_state13(&egg,&result,1));
    egg=0x12;m.a=0;m.b=0x60;
    assert(pl_egg12_probe(egg,103,80,sample,&m,slots,&result)==PL_EGG12_NONZERO);
    m.a=m.b=0x90;
    assert(pl_egg12_probe(egg,103,80,sample,&m,slots,&result)==PL_EGG12_ELIGIBLE);
    m.b=0x80;
    assert(pl_egg12_probe(egg,103,80,sample,&m,slots,&result)==PL_EGG12_NONZERO);
    m.a=0x10;m.b=0x10;
    assert(pl_egg12_probe(egg,103,80,sample,&m,slots,&result)==PL_EGG12_ELIGIBLE);
    assert(pl_egg12_probe(0x13,103,80,sample,&m,slots,&result)==PL_EGG12_INVALID);
    assert(pl_egg12_probe(egg,103,80,0,&m,slots,&result)==PL_EGG12_INVALID);
    m=(fixture){0,0,253,7,80,0};
    assert(pl_egg12_probe(egg,2,80,sample,&m,slots,&result)==PL_EGG12_ELIGIBLE);
    puts("PASS H25 original state12 paired probes + 3 actor overlap guards");
    return 0;
}
