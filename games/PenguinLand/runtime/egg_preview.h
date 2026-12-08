#ifndef PL_EGG_PREVIEW_H
#define PL_EGG_PREVIEW_H
#include <stdint.h>
#include "runtime_bank_policy.h"
/* Opt-in playable first slice. Class-gate H28 is source-backed; 13h physics
 * and egg art are deliberately provisional. No egg-state mutation from B2. */
extern uint8_t pl_preview_egg_x,pl_preview_egg_y,pl_preview_egg_state;
extern uint8_t pl_preview_egg_frame;
extern uint8_t pl_preview_egg_outcome,pl_preview_egg_falls;
/* WORLD Y is 16-bit. The legacy preview_egg_y is its low byte solely
 * for existing D800 diagnostics; SAT and physics MUST use world_y. */
extern uint16_t pl_preview_egg_world_y,pl_preview_egg_x_fp;
extern uint8_t pl_preview_egg_grounded;
extern uint8_t pl_preview_egg_marker_screen_y;
extern uint8_t pl_preview_round_lost,pl_preview_round_won;
/* Source-backed state13 vertical 8.8 accumulator, WORLD extended to 32-bit.
 * Contact is still provisional; do not assert SMS state13 fidelity. */
extern uint32_t pl_preview_egg_world_y_fp;
extern uint16_t pl_preview_egg_vy_fp;
/* Actual class values returned by the H28 world query, 0xFF if unknown. */
extern uint8_t pl_preview_egg_left_class,pl_preview_egg_right_class;
extern uint16_t pl_preview_egg_probe_world_y;

void pl_preview_egg_init(void) PL_RUNTIME_ABI;
#ifdef PL_EGG_PLAYABLE
uint8_t pl_preview_egg_roll_high(void) PL_RUNTIME_ABI;
#endif
extern int16_t pl_egg_vx_fp;
void pl_grounded_egg_push(void) PL_RUNTIME_ABI;
void pl_egg_roll_x(uint16_t *x_fp, uint16_t *roll_fp, uint16_t foot_y) PL_RUNTIME_ABI;
void pl_preview_egg_tick(const uint8_t *classes,uint16_t scroll_px) PL_RUNTIME_ABI;
#endif
