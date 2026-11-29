#ifndef PL_GANGOW_TIMED_H
#define PL_GANGOW_TIMED_H

#include <stdint.h>

typedef struct {
    uint16_t descriptor;
    int16_t vx_fp;
    uint8_t direction;
    uint8_t animation_frame;
    uint8_t animation_clock;
    uint8_t frame_limit;
    uint8_t frame_period;
    uint8_t state;
    uint8_t timer33;
    uint8_t timer35;
} pl_gangow_timed;

/* WALK continues state 1 at SMS 273Eh in the same service. */
typedef enum { PL_GANGOW_TIMED_DONE, PL_GANGOW_TIMED_WALK } pl_gangow_timed_result;

pl_gangow_timed_result pl_gangow_step_timed(pl_gangow_timed *actor);

/* Grounded dispatch slice. SCREEN coordinates and modulo-16-bit X mirror
 * the SMS actor fields; the outer scheduler still owns culling, alignment,
 * +3Ah countdown, gravity, contacts, and the state-3 removal/score path. */
typedef struct {
    pl_gangow_timed timed;
    uint16_t x_fp;
    uint8_t screen_y;
    uint8_t cooldown58;
} pl_gangow_ground;

/* Raw SMS terrain class after Tile_AtPointRaw (including E0 gate/side effect).
 * Called at wrapped byte coordinates, in original probe order. */
typedef uint8_t (*pl_gangow_tile_fn)(uint8_t x, uint8_t y, void *ctx);

/* Post-Bear_Update grounded dispatch, states 0,1,2,4,5. Returns 0 for
 * unhandled states (no mutation); otherwise 1. Tile callback required. */
uint8_t pl_gangow_step_ground(pl_gangow_ground *actor,
    uint8_t player_x, uint8_t player_y, uint8_t egg_x, uint8_t egg_y,
    pl_gangow_tile_fn tile, void *ctx);

#endif
