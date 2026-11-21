#ifndef PL_BUTTON2_DIAGNOSTIC_H
#define PL_BUTTON2_DIAGNOSTIC_H
#include "button2_terrain.h"
#ifdef PL_B2_H24_DIAGNOSTIC
#include "button2_h24_world.h"
#endif
#include "terrain_mutation_world.h"
#include "pnt_frame_scheduler.h"
typedef struct {
 pl_b2_terrain_state state;
 pl_terrain_world terrain;
 pl_pnt_frame_scheduler *scheduler;
 const uint8_t *class20_art; /* 6*4 source-verified MSX2 IDs */
 const uint8_t *class40_art; /* 3*4 source-verified MSX2 IDs */
 uint8_t started, class20_changes, class40_changes, final_restore;
#ifdef PL_B2_H24_DIAGNOSTIC
 pl_b2_terrain_state h24_state;
 uint8_t h24_started,h24_changes,h24_gate_result;
#endif
} pl_b2_diagnostic;
void pl_b2_diag_init(pl_b2_diagnostic *ctx, uint8_t *classes,
                     pl_world_collision *world,pl_pnt_dirty_queue *dirty,
                     pl_pnt_frame_scheduler *scheduler,const uint8_t *class20,
                     const uint8_t *class40) PL_RUNTIME_ABI;
void pl_b2_diag_step(pl_b2_diagnostic *ctx) PL_RUNTIME_ABI;
#endif