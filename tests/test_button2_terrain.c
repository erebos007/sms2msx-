#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include "button2_terrain.h"

int main(void)
{
    pl_b2_terrain_state s;
    pl_b2_terrain_write e, writes[PL_B2_MAX_WRITES];
    unsigned n;
    pl_b2_init(&s);
    /* Source gate must be evaluated externally, not inferred from a button. */
    assert(!pl_b2_request(&s,0x80,22,72,0,&e));
    assert(!pl_b2_request(&s,0x80,23,72,1,&e));
    assert(!pl_b2_request(&s,0x60,22,72,1,&e));
    assert(!pl_b2_request(&s,0x80,22,109,1,&e));
    assert(pl_b2_request(&s,0x80,22,72,1,&e));
    assert(e.class_value==0x90 && e.effect==PL_B2_EFFECT_OVERLAY80);
    assert(!pl_b2_request(&s,0x80,22,72,1,&e));
    assert(pl_b2_request(&s,0xa0,18,72,1,&e));
    assert(e.class_value==0xb0 && e.effect==PL_B2_EFFECT_OVERLAYA0);
    for(n=0;n<31;++n) assert(pl_b2_service(&s,PL_B2_TICK_OVERLAYS,writes)==0);
    /* Actor service independence: overlays expire on 32nd effective tick. */
    assert(s.class80.timer==1 && s.classa0.timer==1);
    assert(pl_b2_service(&s,PL_B2_TICK_OVERLAYS,writes)==2);
    assert(writes[0].x==22 && writes[0].y==72 && writes[0].class_value==0x80);
    assert(writes[1].x==18 && writes[1].y==72 && writes[1].class_value==0xa0);
    assert(!s.class80.active && !s.classa0.active);
    /* H12 three-slot actor pool and 23->24 setup ->64 active services. */
    assert(pl_b2_request(&s,0x40,4,20,1,&e) && e.effect==0);
    assert(pl_b2_request(&s,0x40,6,20,1,&e));
    assert(pl_b2_request(&s,0x40,8,20,1,&e));
    assert(!pl_b2_request(&s,0x40,10,20,1,&e));
    assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,writes)==0);
    assert(s.actors[0].state==PL_B2_ACTOR_ACTIVE && s.actors[0].timer==64);
    for(n=0;n<63;++n) assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,writes)==0);
    assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,writes)==3);
    for(n=0;n<3;++n) {
        assert(writes[n].class_value==0 && writes[n].effect==PL_B2_EFFECT_CLEAR40);
        assert(writes[n].x==4+2*n && writes[n].y==20);
        assert(s.actors[n].state==PL_B2_ACTOR_FINAL);
    }
    assert(!pl_b2_request(&s,0x40,10,20,1,&e));
    assert(!pl_b2_retire_actor(&s,3));
    assert(pl_b2_retire_actor(&s,0));
    assert(pl_b2_request(&s,0x40,10,20,1,&e));
    assert(s.actors[0].state==PL_B2_ACTOR_SETUP);
    /* Service pauses do not consume effective ticks. */
    assert(pl_b2_service(&s,0,writes)==0);
    assert(s.actors[0].state==PL_B2_ACTOR_SETUP);
    puts("PASS H10-H12 Button2 overlay32 and actor64 source-state machine");
    return 0;
}