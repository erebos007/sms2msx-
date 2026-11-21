#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include "terrain_probe.h"
typedef struct {uint8_t x1,y1,c1,x2,y2,c2,reads;} fixture;
static uint8_t query(uint8_t x,uint8_t y,void *context)
{
    fixture *f=(fixture*)context;
    ++f->reads;
    if(x==f->x1&&y==f->y1)return f->c1;
    if(x==f->x2&&y==f->y2)return f->c2;
    return 0;
}
int main(void)
{
    pl_sms_terrain_samples s={0,0};
    fixture f={35,70,0x20,45,70,0x40,0};
    pl_sms_probe_07a6(40,70,query,&f,&s);
    assert(s.first==0x20 && s.second==0x40 && f.reads==2);
    assert(pl_sms_probe_07cb_x(100,0,0)==106);
    assert(pl_sms_probe_07cb_x(100,0,0x80)==94);
    assert(pl_sms_probe_07cb_x(100,1,0)==109);
    assert(pl_sms_probe_07cb_x(100,1,0x80)==91);
    assert(pl_sms_probe_07cb_x(250,2,0x80)==56); /* byte wrap */
    assert(pl_sms_probe_07cb_x(100,3,0)==100); /* unknown subtype */
    f=(fixture){106,79,0x20,106,67,0x00,0};
    pl_sms_probe_07e5(106,80,query,&f,&s);
    assert(s.first==0x20 && s.second==0);
    assert(pl_sms_player_state04_stop(&s)==1);
    f=(fixture){91,79,0,91,67,0x40,0};
    pl_sms_probe_07e5(91,80,query,&f,&s);
    assert(s.first==0 && s.second==0x40);
    assert(pl_sms_player_state04_stop(&s)==0);
    assert(pl_sms_secondary_state13_stop(&s)==1);
    f=(fixture){77,99,0,77,87,0x60,0};
    pl_sms_probe_07e5(77,100,query,&f,&s);
    assert(s.second==0x60 && pl_sms_secondary_state13_stop(&s));
    s.first=0x10; s.second=0x10;
    assert(!pl_sms_player_state04_stop(&s));
    assert(!pl_sms_secondary_state13_stop(&s));
    s.first=0xe0; s.second=0;
    assert(pl_sms_player_state04_stop(&s));
    puts("PASS H03/H04 SMS terrain probe geometry and actor predicates");
    return 0;
}
