#ifndef PENGUINLAND_TERRAIN_PROBE_H
#define PENGUINLAND_TERRAIN_PROBE_H
#include <stdint.h>
/* Original SMS static probe geometry from H03/H04, not a physical collision model.
 * Coordinates use byte arithmetic. Callback supplies actual terrain class
 * (including mutable name table, scroll, and E0/C19C semantics).
 */
typedef uint8_t (*pl_sms_class_query)(uint8_t x, uint8_t y, void *context);
typedef struct {
    uint8_t first;  /* C281 */
    uint8_t second; /* C282 */
} pl_sms_terrain_samples;
void pl_sms_probe_07a6(uint8_t x, uint8_t y, pl_sms_class_query query,
                        void *context, pl_sms_terrain_samples *samples);
void pl_sms_probe_07e5(uint8_t caller_b, uint8_t y, pl_sms_class_query query,
                        void *context, pl_sms_terrain_samples *samples);
uint8_t pl_sms_probe_07cb_x(uint8_t x, uint8_t subtype, uint8_t vx_high);
/* Predicate for player state 05: (C281 & E0h) != 0. */
uint8_t pl_sms_player_state05_stop(const pl_sms_terrain_samples *samples);
/* Predicate for secondary/egg state 13: ((C281|C282)&E0h)!=0. */
uint8_t pl_sms_secondary_state13_stop(const pl_sms_terrain_samples *samples);
#endif
