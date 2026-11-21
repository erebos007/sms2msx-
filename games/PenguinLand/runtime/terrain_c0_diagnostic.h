#ifndef PENGUINLAND_TERRAIN_C0_DIAGNOSTIC_H
#define PENGUINLAND_TERRAIN_C0_DIAGNOSTIC_H
#include "pnt_frame_scheduler.h"
#include "terrain_c0_world.h"
#include "terrain_c0_event.h"
#include "terrain_c0_coordinates.h"
typedef struct {
    pl_c0_world_adapter adapter;
    pl_pnt_frame_scheduler *scheduler;
    pl_c0_event event;
    const uint8_t *phase_graphics;
    uint8_t started;
    uint8_t phase_count;
    uint8_t last_status;
} pl_c0_diag;
void pl_c0_diag_step(pl_c0_diag *ctx, uint16_t frame_count) PL_RUNTIME_ABI;
#endif
