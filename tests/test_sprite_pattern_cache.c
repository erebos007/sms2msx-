#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include "playable_sat.h"
#include "vdp_burst.h"

const uint8_t pl_sprite_masks[512U*32U];
static uint8_t displayed[64],writes;
static uint16_t vram[64];

void sms2msx_vdp_upload_ram_atomic(uint32_t address,const uint8_t *buffer,uint8_t length)
{
    unsigned slot=(unsigned)(address-0xa000U)/32U;
    unsigned pattern=(unsigned)(buffer-pl_sprite_masks)/32U;
    assert(length==32U && address>=0xa000U && address<0xa800U);
    assert(!(address&31U) && !displayed[slot] && pattern<512U);
    vram[slot]=(uint16_t)pattern;
    ++writes;
}

static void stage(const uint16_t *patterns,uint8_t count,uint8_t expected_writes)
{
    uint8_t sat[128],i;
    for(i=0U;i<count;++i) {
        sat[4U*i]=i;
        sat[4U*i+1U]=(uint8_t)(2U*i);
        sat[4U*i+2U]=(uint8_t)patterns[i];
        sat[4U*i+3U]=(uint8_t)(patterns[i]>>8);
    }
    writes=0U;
    pl_sprite_cache_resolve(sat,count);
    assert(writes==expected_writes);
    /* A real caller publishes SAT here, before preparing another one. */
    memset(displayed,0,sizeof(displayed));
    for(i=0U;i<count;++i) {
        uint8_t index=sat[4U*i+2U];
        assert(!(index&3U) && vram[index>>2]==patterns[i]);
        assert(sat[4U*i]==i && sat[4U*i+1U]==2U*i && !sat[4U*i+3U]);
        displayed[index>>2]=1U;
    }
}

int main(void)
{
    uint16_t masks[32];
    uint8_t i;
    pl_sprite_cache_reset();
    for(i=0U;i<32U;++i) masks[i]=i;
    stage(masks,32U,32U);
    for(i=0U;i<32U;++i) masks[i]=(uint8_t)(32U+i);
    stage(masks,32U,32U);
    stage(masks,32U,0U);
    for(i=0U;i<16U;++i) masks[i]=(uint8_t)(64U+i);
    stage(masks,32U,16U);
    for(i=0U;i<32U;++i) masks[i]=254U;
    stage(masks,32U,1U);
    stage(masks,0U,0U);
    stage(masks,32U,0U);
    for(i=0U;i<32U;++i) masks[i]=256U+i;
    stage(masks,32U,32U);
    stage(masks,32U,0U);
    masks[0]=255U;
    masks[1]=511U;
    stage(masks,32U,2U);
    puts("PASS 64-slot Mode 2 cache protects the displayed SAT across a disjoint frame");
    return 0;
}
