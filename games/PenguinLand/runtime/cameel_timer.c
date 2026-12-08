#ifdef PL_MUTABLE_BANKED
#pragma bank 6
#endif
#include "cameel_timer.h"
void pl_cameel_timer_init(pl_cameel_timer *timer)
{
    timer->ticks=PL_CAMEEL_IDLE_TICKS;
    timer->pending_spawn=0;
}
uint8_t pl_cameel_timer_tick(pl_cameel_timer *timer, uint8_t gameplay_active,
                             uint16_t egg_horizontal_velocity,
                             uint8_t cameel_present)
{
    /* SMS main loop skips 29E7h while C15A is nonzero. */
    if (!gameplay_active) return 0;
    if (egg_horizontal_velocity!=0 || cameel_present) {
        timer->ticks=PL_CAMEEL_IDLE_TICKS;
        timer->pending_spawn=0;
        return 0;
    }
    if (timer->pending_spawn) return 0;
    if (timer->ticks != 0) --timer->ticks;
    if (timer->ticks==0) {
        /* Idempotent event until actor creation/velocity reload. */
        timer->pending_spawn=1;
        return 1;
    }
    return 0;
}
