#ifndef PENGUINLAND_BUTTON2_TERRAIN_H
#define PENGUINLAND_BUTTON2_TERRAIN_H
#include <stdint.h>
#include "runtime_bank_policy.h"
/* Source evidence: H10/H11/H19/H23. Gates for player, terrain and actor
 * interaction remain caller-owned. Timers count serviced invocations only. */
#define PL_B2_MAX_ACTORS 3U
#define PL_B2_MAX_WRITES 6U
#define PL_B2_TICK_OVERLAYS 1U
#define PL_B2_TICK_ACTORS 2U
#define PL_B2_TICK_NATURAL20 4U
#define PL_B2_ACTOR_FREE 0U
#define PL_B2_ACTOR_SETUP 0x23U
#define PL_B2_ACTOR_ACTIVE 0x24U
#define PL_B2_ACTOR_FINAL 0x25U
#define PL_B2_EFFECT_OVERLAY80 1U
#define PL_B2_EFFECT_OVERLAYA0 2U
#define PL_B2_EFFECT_CLEAR40 3U
#define PL_B2_EFFECT_NATURAL20 4U

typedef struct {
    uint8_t x,y; /* absolute WORLD macrocell origin, aligned and verified */
    uint8_t class_value; /* actual SMS high-attribute class, never graphical ID */
    uint8_t effect;
    uint8_t phase; /* natural20: 1..6; class40: 1=60,2=00,3=restore40 */
} pl_b2_terrain_write;

typedef struct {uint8_t active,timer,x,y;} pl_b2_overlay;
typedef struct {
    uint8_t state,timer,x,y;
    uint8_t intermediate_written; /* H19: 60h on first active service */
} pl_b2_actor;
typedef struct {
    uint8_t active,timer,phase,x,y;
} pl_b2_natural20;
typedef struct {
    pl_b2_overlay class80,classa0;
    pl_b2_actor actors[PL_B2_MAX_ACTORS];
    pl_b2_natural20 natural20; /* distinct from the egg C0 queue */
} pl_b2_terrain_state;

void pl_b2_init(pl_b2_terrain_state *s) PL_RUNTIME_ABI;
/* Source class 40h/80h/A0h requires caller-proven original geometry/state.
 * Class20 is intentionally NOT accepted by this path. */
uint8_t pl_b2_request(pl_b2_terrain_state *s, uint8_t source_class,
                      uint8_t x,uint8_t y,uint8_t guards_passed,
                      pl_b2_terrain_write *immediate) PL_RUNTIME_ABI;
/* H23: source class20, original C292-style latch and player state02/edge
 * must be established by caller. First synthetic service-write occurs at
 * service 3; each subsequent stage 12 services apart (3,15,...,63).
 * Observed frames 2811,2823,2835,2847,2859,2871 are not a universal
 * guarantee that service-count == displayed-frame-count. */
uint8_t pl_b2_request_natural20(pl_b2_terrain_state *s, uint8_t source_class,
                      uint8_t x,uint8_t y,uint8_t guards_passed) PL_RUNTIME_ABI;
uint8_t pl_b2_service(pl_b2_terrain_state *s,uint8_t serviced_paths,
                      pl_b2_terrain_write writes[PL_B2_MAX_WRITES]) PL_RUNTIME_ABI;
/* H19 state25: caller must confirm original geometry/actor conditions.
 * No implicit unconditional restore or actor release. If approved,
 * emits class40 and frees the slot atomically at the model level. */
uint8_t pl_b2_restore_actor40(pl_b2_terrain_state *s,uint8_t slot,
                      uint8_t source_state25_gate,
                      pl_b2_terrain_write *out) PL_RUNTIME_ABI;
/* Explicit retirement without class40 restoration is NOT source-proven;
 * kept as a diagnostic escape hatch, not a gameplay transition. */
uint8_t pl_b2_retire_actor(pl_b2_terrain_state *s,uint8_t slot) PL_RUNTIME_ABI;
#endif