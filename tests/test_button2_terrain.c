#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include "button2_terrain.h"
int main(void)
{
    pl_b2_terrain_state s;pl_b2_terrain_write e,w[PL_B2_MAX_WRITES];
    unsigned n,i;
    pl_b2_init(&s);
    assert(!pl_b2_request(&s,0x80,22,72,0,&e));
    assert(!pl_b2_request(&s,0x80,23,72,1,&e));
    assert(!pl_b2_request(&s,0x20,22,72,1,&e));
    assert(pl_b2_request(&s,0x80,22,72,1,&e)&&e.class_value==0x90);
    assert(pl_b2_request(&s,0xa0,18,72,1,&e)&&e.class_value==0xb0);
    for(n=0;n<31;n++)assert(pl_b2_service(&s,PL_B2_TICK_OVERLAYS,w)==0);
    assert(pl_b2_service(&s,PL_B2_TICK_OVERLAYS,w)==2);
    assert(w[0].class_value==0x80&&w[1].class_value==0xa0);
    /* H19: three state23 actors, first active service produces class60. */
    for(i=0;i<3;i++)assert(pl_b2_request(&s,0x40,(uint8_t)(4+i*2),20,1,&e));
    assert(!pl_b2_request(&s,0x40,10,20,1,&e));
    assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,w)==0);
    assert(s.actors[0].state==PL_B2_ACTOR_ACTIVE&&s.actors[0].timer==64);
    assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,w)==3);
    for(i=0;i<3;i++)assert(w[i].class_value==0x60 && w[i].phase==1);
    for(n=0;n<62;n++)assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,w)==0);
    assert(pl_b2_service(&s,PL_B2_TICK_ACTORS,w)==3);
    for(i=0;i<3;i++){assert(w[i].class_value==0&&w[i].phase==2);
        assert(s.actors[i].state==PL_B2_ACTOR_FINAL);}
    /* Nonverified geometry never restores or releases. */
    assert(!pl_b2_restore_actor40(&s,0,0,&e));
    assert(s.actors[0].state==PL_B2_ACTOR_FINAL);
    assert(pl_b2_restore_actor40(&s,0,1,&e));
    assert(e.class_value==0x40&&e.phase==3);
    assert(s.actors[0].state==PL_B2_ACTOR_FREE);
    assert(pl_b2_request(&s,0x40,10,20,1,&e));
    /* H23: separate, natural no-injection class20 timings: 3,15,27,39,51,63 */
    assert(!pl_b2_request_natural20(&s,0x20,12,18,0));
    assert(!pl_b2_request_natural20(&s,0x60,12,18,1));
    assert(pl_b2_request_natural20(&s,0x20,12,18,1));
    assert(!pl_b2_request_natural20(&s,0x20,12,18,1));
    for(n=1;n<=63;n++){
        uint8_t count=pl_b2_service(&s,PL_B2_TICK_NATURAL20,w);
        if(n>=3 && (n-3)%12==0){uint8_t phase=(uint8_t)(1+(n-3)/12);
            assert(count==1 && w[0].effect==PL_B2_EFFECT_NATURAL20);
            assert(w[0].phase==phase);
            assert(w[0].class_value==(phase<=4?0x60:0));
        } else assert(count==0);
    }
    assert(!s.natural20.active);
    assert(pl_b2_service(&s,PL_B2_TICK_NATURAL20,w)==0);
    puts("PASS H19 class40 60/00/conditional40 + H23 natural20 6 phases");
    return 0;
}