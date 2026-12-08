#ifndef PENGUINLAND_BUTTON2_H24_WORLD_H
#define PENGUINLAND_BUTTON2_H24_WORLD_H
#include "button2_h24_gate.h"
#include "button2_terrain.h"
#include "terrain_c0_coordinates.h"
/* Bridge H24 to the *real mutable SMS class plane* of Level01.
 * No graphical tile indices, no universal solidity, no inferred player state.
 * Caller must provide actor state 02h and genuine Button2 edge (or label a
 * test as synthetic). Exact 07FFh screen-Y uses the same C15B epoch.
 */
typedef struct {
 const uint8_t *classes; /* 32x110 SMS class attributes */
 pl_sms_world_anchor anchor;
 uint8_t invalid_read;
} pl_h24_world_reader;
/* Returns H24 action only when target maps to a resident 2x2 WORLD block.
 * All actor-specific additional gates (C29C,D, C28D, allocation) remain
 * separate; caller supplies a positive approval only after checking them.
 */
uint8_t pl_h24_begin_world(const pl_h24_input *in,
    pl_h24_world_reader *world,pl_b2_terrain_state *b2,
    uint8_t branch_guard_passed,pl_h24_result *decision,
    pl_b2_terrain_write *immediate) PL_RUNTIME_ABI;
/* Live gameplay subset: permits only the observed natural class20 path.
 * Returns NONE for 40/80/A0 without creating actor slots or overlays. */
uint8_t pl_h24_begin_world_natural20(const pl_h24_input *in,
    pl_h24_world_reader *world,pl_b2_terrain_state *b2,
    pl_h24_result *decision) PL_RUNTIME_ABI;
#ifdef PL_EGG_PLAYABLE
uint8_t pl_h24_live_target(const pl_h24_input *in,pl_h24_world_reader *reader,
                          pl_c0_world_coord *target) PL_RUNTIME_ABI;
#endif
#endif
