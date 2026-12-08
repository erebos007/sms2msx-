#ifdef PL_MUTABLE_BANKED
#pragma bank 5
#endif
#include "playable_sat.h"
#include "vdp_burst.h"
#include <string.h>

#define CACHE_SLOTS 64U
#define MASK_IDS 512U
#define ABSENT 255U
#define NO_MASK 65535U
#define STAGED 2U

extern const uint8_t pl_sprite_masks[];
static uint8_t cache_slot[MASK_IDS],slot_usage[CACHE_SLOTS];
static uint16_t cache_mask[CACHE_SLOTS];

void pl_sprite_cache_reset(void)
{
    memset(cache_slot,ABSENT,sizeof(cache_slot));
    memset(cache_mask,ABSENT,sizeof(cache_mask));
    memset(slot_usage,0,sizeof(slot_usage));
}

void pl_sprite_cache_resolve(uint8_t *sat,uint8_t count)
{
    uint8_t i;
    sat+=2U; /* SAT pattern numbers occupy the third byte of each sprite. */
    for(i=0U;i<count;++i,sat+=4U) {
        /* During preparation byte 3 carries the ninth bit of the ROM ID.
         * The hardware receives byte 3 cleared. */
        uint16_t mask=(uint16_t)*sat|((uint16_t)sat[1]<<8);
        uint8_t slot=cache_slot[mask];
        if(slot==ABSENT) {
            /* Mode 2 displays up to 32 slots. During preparation we protect
             * the displayed set and earlier assignments to the staged SAT.
             * Their union has at most 63 entries when allocating this slot. */
            for(slot=0U;slot_usage[slot];++slot) {}
            if(cache_mask[slot]!=NO_MASK) cache_slot[cache_mask[slot]]=ABSENT;
            cache_mask[slot]=mask;
            cache_slot[mask]=slot;
            /* Uploading a pattern referenced by neither SAT is safe before
             * the next VBlank. SAT and color changes still commit together. */
            sms2msx_vdp_upload_ram_atomic(0xA000UL+(uint16_t)slot*32U,
                pl_sprite_masks+(uint16_t)mask*32U,32U);
        }
        slot_usage[slot]|=STAGED;
        *sat=(uint8_t)(slot*4U);
        sat[1]=0;
    }
#ifdef PL_MUTABLE_BANKED
    /* Flags encode the two SATs. Shifting retires the displayed SAT and
     * promotes the staged SAT in one instruction per slot. */
#asm
    ld hl,_slot_usage
    ld b,64
pl_sprite_cache_promote:
    srl (hl)
    inc hl
    djnz pl_sprite_cache_promote
#endasm
#else
    for(i=0U;i<CACHE_SLOTS;++i)
        slot_usage[i]>>=1;
#endif
}
