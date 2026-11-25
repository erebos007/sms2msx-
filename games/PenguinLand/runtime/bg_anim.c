#ifdef PL_MUTABLE_BANKED
#pragma bank 6
#endif

#include "bg_anim.h"
#ifdef PL_EGG_PLAYABLE
#include "../../../src/backend/msx2/vdp_burst.h"
#endif

uint8_t pl_bg_anim_frame;
static uint8_t counter;
static uint8_t reverse;
static uint8_t delay;
#ifdef PL_EGG_PLAYABLE
static uint8_t upload_phase;
#endif

void pl_bg_anim_init(void)
{
    counter=1U;
    pl_bg_anim_frame=0U;
    reverse=0U;
    delay=0U;
#ifdef PL_EGG_PLAYABLE
    upload_phase=0U;
#endif
}

uint8_t pl_bg_anim_tick(void)
{
    if(delay) {
        --delay;
        return 0U;
    }
    if(--counter)
        return 0U;
    counter=8U;
    if(!reverse) {
        ++pl_bg_anim_frame;
        if(pl_bg_anim_frame==5U) {
            reverse=1U;
            delay=1U;
        }
    } else {
        --pl_bg_anim_frame;
        if(!pl_bg_anim_frame) {
            reverse=0U;
            delay=0x18U;
        }
    }
    return 1U;
}

#ifdef PL_EGG_PLAYABLE
void pl_bg_anim_upload_vram(const uint8_t *patterns,const uint8_t *colors)
{
    if(upload_phase==0U) {
        sms2msx_vdp_upload_ram_prepared(0x2148UL,patterns,32U);
        sms2msx_vdp_upload_ram_prepared(0x22B0UL,patterns+32U,32U);
    } else if(upload_phase==1U) {
        sms2msx_vdp_upload_ram_prepared(0x6148UL,colors,32U);
        sms2msx_vdp_upload_ram_prepared(0x62B0UL,colors+32U,32U);
    } else if(upload_phase==2U) {
        sms2msx_vdp_upload_ram_prepared(0x2948UL,patterns,32U);
        sms2msx_vdp_upload_ram_prepared(0x2AB0UL,patterns+32U,32U);
    } else if(upload_phase==3U) {
        sms2msx_vdp_upload_ram_prepared(0x6948UL,colors,32U);
        sms2msx_vdp_upload_ram_prepared(0x6AB0UL,colors+32U,32U);
    } else if(upload_phase==4U) {
        sms2msx_vdp_upload_ram_prepared(0x3148UL,patterns,32U);
        sms2msx_vdp_upload_ram_prepared(0x32B0UL,patterns+32U,32U);
    } else {
        sms2msx_vdp_upload_ram_prepared(0x7148UL,colors,32U);
        sms2msx_vdp_upload_ram_prepared(0x72B0UL,colors+32U,32U);
    }
    if(++upload_phase==6U) upload_phase=0U;
}
#endif
