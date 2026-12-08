#include <assert.h>
#include <stdio.h>
#include "cameel_actors.h"

int main(void)
{
    pl_cameel_actors a;
    pl_cameel_hitbox player={40U,100U,249U,242U,14U,14U};
    pl_cameel_hitbox egg={100U,76U,249U,242U,14U,14U};
    unsigned i;

    pl_cameel_actors_reset(&a);
    for(i=0;i<2047U;++i) {
        assert(!pl_cameel_actors_tick(&a,&player,&egg,0U));
        assert(!a.bird.active && !a.brick.active);
    }
    assert(!pl_cameel_actors_tick(&a,&player,&egg,0x0100U));
    assert(a.timer.ticks==2048U);
    for(i=0;i<2048U;++i) assert(!pl_cameel_actors_tick(&a,&player,&egg,0U));
    assert(a.bird.active && a.brick.active && a.target_x==100U);
    assert(a.bird.x_fp==0xf800U && a.bird.y_fp==0x1000U);
    assert(a.brick.x_fp==0xf800U && a.brick.y_fp==0x1800U);
    for(i=0;i<12U;++i) assert(!pl_cameel_actors_tick(&a,&player,&egg,0U));
    assert(a.animation_frame==1U && a.animation_clock==0U);
    assert(a.bird.x_fp==0xf080U && a.brick.x_fp==a.bird.x_fp);

    a.bird.x_fp=a.brick.x_fp=0x6900U;
    assert(!pl_cameel_actors_tick(&a,&player,&egg,0U));
    assert(!a.released && a.brick.x_fp==0x6860U);
    assert(!pl_cameel_actors_tick(&a,&player,&egg,0U));
    assert(a.released && a.bird.x_fp==0x67c0U);
    assert(a.brick.x_fp==0x6860U && a.brick.y_fp==0x1840U);
    a.brick.y_fp=0x4c00U;
    a.egg_probe_phase=0U;
    assert(!pl_cameel_actors_tick(&a,&player,&egg,0U));
    assert(a.brick.y_fp==0x4c40U && a.egg_probe_phase==255U);
    assert(pl_cameel_actors_tick(&a,&player,&egg,0U));
    a.brick.y_fp=0x4cffU;
    assert(!pl_cameel_actors_tick(&a,&player,&egg,0U));
    assert(a.brick.y_fp==0x4d7fU);

    player.x=104U;
    player.y=78U;
    assert(!pl_cameel_actors_tick(&a,&player,&egg,0U));
    assert(!a.brick.active); /* Player intercept has priority over the egg. */
    a.bird.y_fp=0x0100U;
    pl_cameel_actors_scroll(&a,2U);
    assert(!a.bird.active);

    pl_cameel_actors_reset(&a);
    a.bird.active=a.brick.active=1U;
    a.bird.x_fp=0x07ffU;
    a.brick.y_fp=0xc000U;
    a.brick.x_fp=0x0800U;
    assert(!pl_cameel_actors_tick(&a,&player,&egg,0U));
    assert(!a.bird.active && !a.brick.active);
    puts("PASS Cameel timer, spawn, target, projectile cadence, contact and cull");
    return 0;
}
