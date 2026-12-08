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

static uint8_t allocate_mask(uint16_t mask)
{
    uint8_t slot;
    /* Protect the displayed set and all assignments to the staged SAT.
     * Their union has at most 63 entries when allocating a slot. */
    for(slot=0U;slot_usage[slot];++slot) {}
    if(cache_mask[slot]!=NO_MASK) cache_slot[cache_mask[slot]]=ABSENT;
    cache_mask[slot]=mask;
    cache_slot[mask]=slot;
    sms2msx_vdp_upload_ram_atomic(0xA000UL+(uint16_t)slot*32U,
        pl_sprite_masks+(uint16_t)mask*32U,32U);
    return slot;
}

void pl_sprite_cache_resolve(uint8_t *sat,uint8_t count)
{
#ifdef PL_MUTABLE_BANKED
    /* The common hit path resolves the staged ID in place. Only misses
     * leave the loop for allocation and the VRAM write. */
#asm
    push ix
    ld hl,4
    add hl,sp
    ld b,(hl)
    ld a,b
    or a
    jr z,pl_sprite_cache_retire
    inc hl
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc de
    inc de
    push de
    pop ix
pl_sprite_cache_next:
    ld l,(ix+0)
    ld h,(ix+1)
    ld de,_cache_slot
    add hl,de
    ld a,(hl)
    cp 255
    jr nz,pl_sprite_cache_ready
    or a
    sbc hl,de
    push bc
    push ix
    push hl
    call _allocate_mask
    ld a,l
    pop hl
    pop ix
    pop bc
pl_sprite_cache_ready:
    ld e,a
    ld d,0
    ld hl,_slot_usage
    add hl,de
    set 1,(hl)
    add a,a
    add a,a
    ld (ix+0),a
    ld (ix+1),0
    ld de,4
    add ix,de
    djnz pl_sprite_cache_next
pl_sprite_cache_retire:
    pop ix
    /* The two low flag bits represent the staged and displayed SATs. */
    ld hl,_slot_usage
    ld b,64
pl_sprite_cache_promote:
    srl (hl)
    inc hl
    djnz pl_sprite_cache_promote
#endasm
#else
    uint8_t i;
    sat+=2U; /* SAT pattern numbers occupy the third byte of each sprite. */
    for(i=0U;i<count;++i,sat+=4U) {
        /* During preparation byte 3 carries the ninth bit of the ROM ID.
         * The hardware receives byte 3 cleared. */
        uint16_t mask=(uint16_t)*sat|((uint16_t)sat[1]<<8);
        uint8_t slot=cache_slot[mask];
        if(slot==ABSENT) slot=allocate_mask(mask);
        slot_usage[slot]|=STAGED;
        *sat=(uint8_t)(slot*4U);
        sat[1]=0;
    }
    for(i=0U;i<CACHE_SLOTS;++i)
        slot_usage[i]>>=1;
#endif
}
