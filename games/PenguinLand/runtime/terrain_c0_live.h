#ifndef PL_TERRAIN_C0_LIVE_H
#define PL_TERRAIN_C0_LIVE_H

#include "terrain_mutation_world.h"

void pl_c0_live_reset(const uint8_t *graphics) PL_RUNTIME_ABI;
void pl_c0_live_contact(uint8_t x,uint16_t y,uint16_t scroll) PL_RUNTIME_ABI;
void pl_c0_live_service(pl_terrain_world *terrain,uint8_t scroll_row) PL_RUNTIME_ABI;

#endif
