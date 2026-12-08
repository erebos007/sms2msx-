#include <assert.h>
#include <stdio.h>
#include "round_status.h"

int main(void)
{
    unsigned i;
    pl_round_time_reset();
    assert(pl_round_time_fp==0);
    pl_round_time_tick();
    assert(pl_round_time_fp==0x6400);
    pl_round_time_tick();
    assert(pl_round_time_fp==0x63fe);
    for(i=0;i<0x31ffU;++i) pl_round_time_tick();
    assert(pl_round_time_fp==0);
    pl_round_time_tick();
    assert(pl_round_time_fp==0);

    pl_round_score_bcd[0]=0x99;
    pl_round_score_bcd[1]=0x99;
    pl_round_score_bcd[2]=0x99;
    pl_round_score_add(1U);
    assert(pl_round_score_bcd[0]==0 && pl_round_score_bcd[1]==0 && pl_round_score_bcd[2]==0);
    pl_round_score_add(3U);
    assert(pl_round_score_bcd[0]==0 && pl_round_score_bcd[1]==1 && pl_round_score_bcd[2]==0);
    pl_round_score_add(9U);
    assert(pl_round_score_bcd[0]==0 && pl_round_score_bcd[1]==3 && pl_round_score_bcd[2]==0);
    pl_round_score_add(10U);
    assert(pl_round_score_bcd[0]==0 && pl_round_score_bcd[1]==3 && pl_round_score_bcd[2]==0);
    pl_round_time_fp=0x034e;
    pl_round_score_finish();
    assert(pl_round_score_bcd[0]==0x50 && pl_round_score_bcd[1]==4 && pl_round_score_bcd[2]==0);
    pl_round_time_reset();
    assert(pl_round_score_bcd[0]==0x50 && pl_round_score_bcd[1]==4 && pl_round_score_bcd[2]==0);
    puts("PASS round clock, BCD carry and remaining-time award");
    return 0;
}
