#ifndef PENGUINLAND_TERRAIN_C0_EVENT_H
#define PENGUINLAND_TERRAIN_C0_EVENT_H
#include <stdint.h>
#include "runtime_bank_policy.h"
/* Original SMS static model H06/H07. Not a controller binding/collision rule. */
typedef uint8_t (*pl_c0_class_query)(uint8_t x, uint8_t y, void *context) PL_RUNTIME_ABI;
typedef struct {
    uint8_t tag; /* 00=inactive; initially 86h, phases 85..81h */
    uint8_t timer; /* 1 on enqueue, 16 between subsequent service transitions */
    uint16_t sms_name_address; /* upper-left 2x2 name-word byte address */
} pl_c0_event;
typedef struct {
    uint8_t changed; /* one if four name words should be rewritten */
    uint8_t new_class; /* 60h for phases 5..3, 00h for phases 2..1 */
    uint8_t phase; /* 5..1; zero if no write */
} pl_c0_transition;
uint8_t pl_c0_local_gate(uint8_t x, uint8_t y, pl_c0_class_query query, void *context) PL_RUNTIME_ABI;
uint16_t pl_c0_align_name_address(uint16_t sms_name_address) PL_RUNTIME_ABI;
uint8_t pl_c0_event_enqueue(pl_c0_event *event, uint16_t sms_name_address) PL_RUNTIME_ABI;
void pl_c0_event_service(pl_c0_event *event, pl_c0_transition *result) PL_RUNTIME_ABI;
#endif
