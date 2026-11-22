#ifndef PL_EGG_STATE12_WORLD_H
#define PL_EGG_STATE12_WORLD_H
#include "egg_state12.h"
/* Source-level 0744h adapter from mutable 32x110 SMS logical class plane.
 * Source pixel Y is screen-relative, scroll_px is the matching original
 * world/camera epoch; do not infer this from an unrelated VDP ring row.
 */
typedef struct {
    const uint8_t *classes; /* 32*110 logical SMS high-nibble classes */
    uint16_t scroll_px;
    uint8_t c19c;
    uint8_t saw_e0; /* C2A6-like indication, report only */
    uint8_t invalid_read;
} pl_egg12_world;
/* Query function compatible with pl_egg12_probe. */
uint8_t pl_egg12_world_class(uint8_t x,uint8_t y,void *context);
/* Fail-closed: if source probes cannot resolve into the present WORLD epoch,
 * resulting decision is UNKNOWN, never a fall authorization.
 */
uint8_t pl_egg12_probe_world(uint8_t egg_state,uint8_t screen_x,
    uint8_t screen_y,pl_egg12_world *world,
    const pl_egg12_actor_slot *actors,pl_egg12_decision *decision)
    PL_RUNTIME_ABI;
#endif