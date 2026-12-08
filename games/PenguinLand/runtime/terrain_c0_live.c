#ifdef PL_MUTABLE_BANKED
#pragma bank 1
#endif
#include "terrain_c0_live.h"
#include "terrain_c0_event.h"
#include <string.h>

#define PL_C0_SLOTS 5U
typedef struct {
    pl_c0_event event;
    uint8_t x,y;
} pl_c0_slot;

static pl_c0_slot slots[PL_C0_SLOTS];
static const uint8_t *art;
static uint8_t last_random;

void pl_c0_live_reset(const uint8_t *graphics)
{
    memset(slots,0,sizeof(slots));
    art=graphics;
    last_random=0U;
}

void pl_c0_live_contact(uint8_t x,uint16_t y,uint16_t scroll)
{
    uint8_t i,free_slot=PL_C0_SLOTS,cell_x=(uint8_t)((x>>3)&0xfeU);
    uint8_t cell_y=(uint8_t)((y>>3)&0xfeU);
    if(y>=PL_WORLD_HEIGHT*8U || y<scroll || y-scroll>=192U) return;
    for(i=0U;i<PL_C0_SLOTS;++i) {
        if(slots[i].event.tag && slots[i].x==cell_x && slots[i].y==cell_y) return;
        if(!slots[i].event.tag && free_slot==PL_C0_SLOTS) free_slot=i;
    }
    if(free_slot==PL_C0_SLOTS) return;
    slots[free_slot].x=cell_x;
    slots[free_slot].y=cell_y;
    /* The event timer also stores the original SMS ring address. The
     * absolute WORLD macrocell stays valid across ring wrap and scrolling. */
    pl_c0_event_enqueue(&slots[free_slot].event,(uint16_t)
        (0x3800U+(uint16_t)(cell_y%28U)*64U+(uint16_t)cell_x*2U));
}

static uint8_t refresh_variant(void)
{
#asm
    ld a,r
    and 0fh
    ld l,a
    ld h,0
#endasm
}

void pl_c0_live_service(pl_terrain_world *terrain,uint8_t scroll_row)
{
    /* Random16 enters the descriptor table at 24A7h. */
    static const uint8_t variants[16]={0,0,1,0,0,0,2,0,0,0,3,0,0,0,3,0};
    uint8_t i;
    for(i=0U;i<PL_C0_SLOTS;++i) {
        pl_c0_transition phase;
        uint8_t offset;
        if(!slots[i].event.tag) continue;
        pl_c0_event_service(&slots[i].event,&phase);
        if(!phase.changed) continue;
        if(phase.phase==1U) {
            uint8_t random=refresh_variant();
            if(random==last_random) random=(uint8_t)((random+1U)&15U);
            last_random=random;
            offset=(uint8_t)(16U+4U*variants[random]);
        } else offset=(uint8_t)(4U*(5U-phase.phase));
        pl_terrain_world_set2x2(terrain,slots[i].x,slots[i].y,scroll_row,
                               phase.new_class,art+offset);
    }
}
