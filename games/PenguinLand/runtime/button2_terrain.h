#ifndef PENGUINLAND_BUTTON2_TERRAIN_H
#define PENGUINLAND_BUTTON2_TERRAIN_H
#include <stdint.h>
#include "runtime_bank_policy.h"
/* Source-ROM-static H09-H12 Button 2 terrain transitions. This is NOT a
 * joystick reader or a complete SMS player/egg collision-state machine.
 * Requests must be called ONLY after the source's preceding geometry/state
 * gates have been independently evaluated by the caller. Timers count
 * actual *service invocations*, not rendered frames.
 */
#define PL_B2_MAX_ACTORS 3U
#define PL_B2_MAX_WRITES 5U
#define PL_B2_TICK_OVERLAYS 1U
#define PL_B2_TICK_ACTORS 2U
#define PL_B2_ACTOR_FREE 0U
#define PL_B2_ACTOR_SETUP 0x23U
#define PL_B2_ACTOR_ACTIVE 0x24U
#define PL_B2_ACTOR_FINAL 0x25U
#define PL_B2_EFFECT_OVERLAY80 1U
#define PL_B2_EFFECT_OVERLAYA0 2U
#define PL_B2_EFFECT_CLEAR40 3U

typedef struct {
    uint8_t x, y; /* source-mapped, aligned, absolute WORLD macrocell origin */
    uint8_t class_value; /* 90h, B0h, 80h, A0h, or 00h */
    uint8_t effect;
} pl_b2_terrain_write;

typedef struct {
    uint8_t active, timer, x, y;
} pl_b2_overlay;
typedef struct {
    uint8_t state, timer, x, y;
} pl_b2_actor;
typedef struct {
    pl_b2_overlay class80, classa0;
    pl_b2_actor actors[PL_B2_MAX_ACTORS];
} pl_b2_terrain_state;

void pl_b2_init(pl_b2_terrain_state *s) PL_RUNTIME_ABI;
/* source_class is 40h,80h,A0h from the actual source class query.
 * guards_passed is supplied by caller; the module never assumes proximity
 * or held Button 2 proves entry into the original ROM action branch.
 * 80h/A0h actions return one immediate write. Class 40 creates actor state
 * 23h and returns no immediate write. Returns 1 only when accepted.
 */
uint8_t pl_b2_request(pl_b2_terrain_state *s, uint8_t source_class,
                      uint8_t x, uint8_t y, uint8_t guards_passed,
                      pl_b2_terrain_write *immediate) PL_RUNTIME_ABI;
/* Caller explicitly signals each service path: overlays and actor states
 * can be independently suspended. Writes buffer MUST have 5 entries.
 * Return number of modifications, zero when none. After actor expires it
 * stays in state 25 until the owning actor system retires it.
 * Actor/egg responses on restoration are NOT synthesized here.
 */
uint8_t pl_b2_service(pl_b2_terrain_state *s, uint8_t serviced_paths,
                      pl_b2_terrain_write writes[PL_B2_MAX_WRITES]) PL_RUNTIME_ABI;
/* May only be called by validated external actor-state lifecycle logic. */
uint8_t pl_b2_retire_actor(pl_b2_terrain_state *s, uint8_t slot) PL_RUNTIME_ABI;
#endif