#include <assert.h>
#include <stdint.h>
#include "../games/PenguinLand/runtime/actor_sim.h"
#include "../games/PenguinLand/runtime/player_walk_input.h"

pl_actor penguin;
uint8_t player_facing_right;
uint8_t pl_player_side_blocked(uint16_t x,uint16_t y)
{
    (void)x; (void)y;
    return 0;
}

int main(void)
{
    pl_walk_input_state s={0,0,0,1};
    unsigned i;

    pl_walk_input_step(&s,1,0,0);
    assert(s.vx_fp==-0x10 && s.run_counter==0 && !s.facing_right);
    for(i=0;i<15;i++) pl_walk_input_step(&s,1,0,1);
    assert(s.vx_fp==-0x100);
    pl_walk_input_step(&s,1,0,1);
    assert(s.vx_fp==-0x100);
    for(i=0;i<16;i++) pl_walk_input_step(&s,0,0,0);
    assert(s.vx_fp==0);

    s.vx_fp=0; s.run_counter=0; s.run_flag=0;
    for(i=0;i<81;i++) pl_walk_input_step(&s,0,1,(uint8_t)(i!=0));
    assert(s.vx_fp==0x100 && s.run_counter==0x4f && s.run_flag==1);
    pl_walk_input_step(&s,1,1,1);
    assert(!s.facing_right && s.vx_fp==0xf0);
    pl_walk_input_step(&s,0,0,0);
    assert(s.run_counter==0 && s.run_flag==0 && s.vx_fp==0xe0);
    return 0;
}
