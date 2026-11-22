#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "egg_state12_world.h"
int main(void) {
    uint8_t classes[32U*110U];
    pl_egg12_world world={classes,0,0,0,0};
    pl_egg12_actor_slot slots[3]={{0,0,0},{0,0,0},{0,0,0}};
    pl_egg12_decision d;
    memset(classes,0,sizeof classes);
    classes[10U*32U+12U]=0x60U;classes[10U*32U+13U]=0x60U;
    assert(pl_egg12_probe_world(0x12,103,80,&world,slots,&d)==PL_EGG12_NONZERO);
    assert(d.left_class==0x60&&d.right_class==0x60);
    classes[10U*32U+12U]=0;classes[10U*32U+13U]=0;
    assert(pl_egg12_probe_world(0x12,103,80,&world,slots,&d)==PL_EGG12_ELIGIBLE);
    /* Same absolute WORLD cell at top row+10 after 64px of scroll. */
    world.scroll_px=64;
    classes[18U*32U+12U]=0x60U;classes[18U*32U+13U]=0x60U;
    assert(pl_egg12_probe_world(0x12,103,80,&world,slots,&d)==PL_EGG12_NONZERO);
    world.c19c=0;
    classes[18U*32U+12U]=0xe0U; classes[18U*32U+13U]=0;
    assert(pl_egg12_probe_world(0x12,103,80,&world,slots,&d)==PL_EGG12_NONZERO);
    assert(world.saw_e0==1);
    world.c19c=1;
    assert(pl_egg12_probe_world(0x12,103,80,&world,slots,&d)==PL_EGG12_ELIGIBLE);
    assert(world.saw_e0==1);
    /* An invalid world row cannot silently become an empty/eligible cell. */
    world.scroll_px=875;
    assert(pl_egg12_probe_world(0x12,103,80,&world,slots,&d)==PL_EGG12_UNKNOWN);
    assert(world.invalid_read==1);
    /* Original 0744 Y>=192 shortcut: out-of-screen queries return 00. */
    world.scroll_px=0;world.c19c=0;
    assert(pl_egg12_probe_world(0x12,103,192,&world,slots,&d)==PL_EGG12_ELIGIBLE);
    assert(!world.invalid_read);
    puts("PASS H25 WORLD class plane, vertical scroll, E0/C19C and unknown reads");
    return 0;
}