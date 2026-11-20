#ifndef PENGUINLAND_CAMEEL_TIMER_H
#define PENGUINLAND_CAMEEL_TIMER_H
#include <stdint.h>
/* Game-specific model of SMS ROM 29E7h / timer C181:C182.
 * The caller supplies frame gating, egg horizontal velocity word, and
 * Cameel actor presence. No player input or egg vertical velocity test.
 * The returned edge requests spawning Cameel (34h) and brick (35h); the
 * caller owns actor allocation and lifecycle. */
#define PL_CAMEEL_IDLE_TICKS 2048U
typedef struct {
    uint16_t ticks;
    uint8_t pending_spawn;
} pl_cameel_timer;
void pl_cameel_timer_init(pl_cameel_timer *timer);
uint8_t pl_cameel_timer_tick(pl_cameel_timer *timer, uint8_t gameplay_active,
                             uint16_t egg_horizontal_velocity,
                             uint8_t cameel_present);
#endif
