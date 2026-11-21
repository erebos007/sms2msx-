#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include "terrain_c0_event.h"
typedef struct {uint8_t left,right,center,reads;} fixture;
static uint8_t query(uint8_t x,uint8_t y,void *context)
{
    fixture *f=(fixture*)context;
    ++f->reads;
    if(y!=70U)return 0;
    if(x==35U)return f->left;
    if(x==45U)return f->right;
    if(x==40U)return f->center;
    return 0;
}
static void gate(uint8_t left,uint8_t right,uint8_t center,uint8_t expected,uint8_t reads)
{
    fixture f={left,right,center,0U};
    assert(pl_c0_local_gate(40U,70U,query,&f)==expected);
    assert(f.reads==reads);
}
int main(void)
{
    unsigned n, count=0;
    pl_c0_event event={0,0,0};
    static const unsigned times[6]={1,17,33,49,65,81};
    static const uint8_t classes[5]={0x60,0x60,0x60,0x00,0x00};
    gate(0,0,0xc0,0,2);
    gate(0,0x20,0xc0,1,3);
    gate(0x20,0x20,0xc0,1,3);
    gate(0x90,0x90,0xc0,0,2);
    gate(0x90,0x20,0xc0,1,3);
    gate(0x20,0x20,0x60,0,3);
    gate(0xe0,0,0xc0,1,3);
    gate(0,0,0xc0,0,2);
    assert(pl_c0_local_gate(40,70,0,0)==0);
    for(n=0;n<1024;n++) {
        uint16_t address=(uint16_t)(0x3800U+((n>>5)*64U)+((n&31U)*2U));
        uint16_t aligned=pl_c0_align_name_address(address);
        uint16_t target=(uint16_t)(0x3800U+(((n>>5)&~1U)*64U)+(((n&31U)&~1U)*2U));
        assert(aligned==target);
    }
    assert(pl_c0_event_enqueue(&event,0x3852));
    assert(event.sms_name_address==0x3810);
    assert(!pl_c0_event_enqueue(&event,0x3822));
    for(n=1;n<=81;n++) {
        pl_c0_transition t;
        pl_c0_event_service(&event,&t);
        if(count<5 && n==times[count]) {
            assert(t.changed==1 && t.phase==5-count && t.new_class==classes[count]);
            ++count;
        } else assert(t.changed==0);
    }
    assert(count==5 && event.tag==0 && event.timer==0);
    {pl_c0_transition t; pl_c0_event_service(&event,&t);assert(!t.changed);}
    assert(pl_c0_event_enqueue(&event,0x3946));
    assert(event.sms_name_address==0x3904);
    for(n=0;n<100;n++){pl_c0_transition t;pl_c0_event_service(0,&t);assert(!t.changed);}
    puts("PASS H06/H07 C0 gate, 1024 address alignments, 81 serviced ticks");
    return 0;
}
