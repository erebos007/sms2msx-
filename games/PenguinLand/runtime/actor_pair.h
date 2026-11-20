#ifndef PENGUINLAND_ACTOR_PAIR_H
#define PENGUINLAND_ACTOR_PAIR_H
#include <stdint.h>
/* Direct byte-level model of SMS ROM 0BEEh and its 0C88h comparator.
 * Coordinates and offsets are raw 8-bit actor fields, NOT hitbox sizes.
 * See reverse-engineering/ACTOR_PAIR_INTERACTION_0BEE_AND_C28C_2026-11-19.md.
 */
typedef struct {
    uint8_t subtype; /* +00h */
    uint8_t y;       /* +06h */
    uint8_t x;       /* +08h */
    uint8_t y_offset;/* +11h */
    uint8_t y_extent;/* +12h */
    uint8_t x_offset;/* +13h */
    uint8_t x_extent;/* +14h */
    uint8_t interaction; /* +22h: only written for IX (target) */
    uint8_t other_subtype; /* +23h: retained on no-overlap */
} pl_sms_pair_actor;

/* Emulates carry of Z80 helper 0C88h; arithmetic is modulo 256. */
uint8_t pl_sms_interval_carry(uint8_t h, uint8_t l,
                              uint8_t d, uint8_t e);
/* IY -> IX interaction at 0BEEh. Updates target flags exactly. */
uint8_t pl_sms_actor_pair_check(const pl_sms_pair_actor *source,
                                pl_sms_pair_actor *target);
/* 0C37h: point (B,C) within IX rectangle; no side effects. */
uint8_t pl_sms_point_in_actor(uint8_t x, uint8_t y,
                              const pl_sms_pair_actor *target);
#endif
