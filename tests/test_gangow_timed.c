#include "../games/PenguinLand/runtime/gangow_timed.h"
#include <assert.h>
int main(void)
{
    pl_gangow_timed a = {.state = 4};
    pl_gangow_step_timed(&a);
    assert(a.state == 4 && a.animation_clock == 255);
    a.animation_clock = 1;
    pl_gangow_step_timed(&a);
    assert(a.state == 5 && a.descriptor == 0x2c8b && a.timer35 == 96);
    for (unsigned i = 1; i < 96; ++i) {
        pl_gangow_step_timed(&a);
        assert(a.state == 5 && a.animation_frame == (i / 16) % 4
               && a.animation_clock == i % 16);
    }
    pl_gangow_step_timed(&a);
    assert(a.state == 2 && a.descriptor == 0x2c83 && a.timer33 == 64
           && a.frame_limit == 2 && a.frame_period == 8
           && a.animation_clock == 0 && a.animation_frame == 0);
    for (unsigned i = 1; i < 64; ++i) {
        assert(pl_gangow_step_timed(&a) == PL_GANGOW_TIMED_DONE);
        assert(a.state == 2 && a.timer33 == 64 - i
               && a.animation_clock == i % 8
               && a.animation_frame == (i / 8) % 2);
    }
    pl_gangow_step_timed(&a);
    assert(a.state == 0 && a.timer33 == 32 && a.vx_fp == -128
           && a.descriptor == 0x2c73 && a.animation_frame == 0);

    a = (pl_gangow_timed){.state = 1, .direction = 1, .vx_fp = 256};
    assert(pl_gangow_step_timed(&a) == PL_GANGOW_TIMED_WALK);
    assert(a.timer33 == 255 && a.state == 1 && a.vx_fp == 256);
    a.timer33 = 1;
    assert(pl_gangow_step_timed(&a) == PL_GANGOW_TIMED_DONE);
    assert(a.state == 0 && a.timer33 == 0 && a.vx_fp == 128
           && a.descriptor == 0x2c7b);

    a = (pl_gangow_timed){.state = 5, .animation_clock = 255,
                          .animation_frame = 255, .frame_period = 16};
    pl_gangow_step_timed(&a);
    assert(a.state == 5 && a.timer35 == 255
           && a.animation_clock == 0 && a.animation_frame == 255);
}
