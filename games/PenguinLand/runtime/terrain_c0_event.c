#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "terrain_c0_event.h"
uint8_t pl_c0_local_gate(uint8_t x, uint8_t y, pl_c0_class_query query, void *context)
{
    uint8_t left, right, center;
    if (!query) return 0;
    left=query((uint8_t)(x-5U),y,context);
    right=query((uint8_t)(x+5U),y,context);
    if (((left|right)&0xe0U)==0U) return 0;
    if (left==right && (left&0xf0U)==0x90U) return 0;
    center=query(x,y,context);
    return (uint8_t)((center&0xf0U)==0xc0U);
}
uint16_t pl_c0_align_name_address(uint16_t sms_name_address)
{
    /* Original ROM L &= BCh: remove byte selector, odd X, odd Y. */
    return (uint16_t)(sms_name_address&0xffbcU);
}
uint8_t pl_c0_event_enqueue(pl_c0_event *event, uint16_t sms_name_address)
{
    if (!event || event->tag) return 0;
    event->tag=0x86U;
    event->timer=1U;
    event->sms_name_address=pl_c0_align_name_address(sms_name_address);
    return 1;
}
void pl_c0_event_service(pl_c0_event *event, pl_c0_transition *result)
{
    uint8_t phase;
    if (!result) return;
    result->changed=0U; result->phase=0U; result->new_class=0U;
    if (!event || !event->tag) return;
    if (--event->timer) return;
    event->timer=16U;
    --event->tag;
    phase=(uint8_t)(event->tag&0x0fU);
    if (!phase) {event->tag=0U;event->timer=0U;return;}
    result->changed=1U;
    result->phase=phase;
    result->new_class=(uint8_t)((phase>=3U)?0x60U:0x00U);
}
