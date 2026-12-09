#ifdef PL_MUTABLE_BANKED
#pragma bank 6
#endif
#include "round_status.h"

uint16_t pl_round_time_fp;
uint8_t pl_round_score_bcd[3];
uint8_t pl_round_number;
static uint8_t timer_active;

/* Packed little-endian BCD from Score_Table at 1EB2h. */
static const uint8_t score_awards[][3]={
    {0x00,0x00,0x00}, {0x01,0x00,0x00}, {0x50,0x00,0x00},
    {0x00,0x01,0x00}, {0x00,0x30,0x00}, {0x00,0x50,0x00},
    {0x00,0x80,0x00}, {0x00,0x00,0x01}, {0x00,0x00,0x02},
    {0x00,0x02,0x00},
};

void pl_round_time_reset(void)
{
    timer_active=0U;
    pl_round_time_fp=0U;
}

void pl_round_time_tick(void)
{
    /* Time_Update initializes on its first active IRQ, then subtracts 2. */
    if(!timer_active) {
        timer_active=1U;
        pl_round_time_fp=0x6400U;
    } else if(pl_round_time_fp) {
        pl_round_time_fp-=2U;
    }
}

void pl_round_score_add(uint8_t award)
{
    uint8_t i,carry=0U;
    if(award>=sizeof(score_awards)/sizeof(score_awards[0])) return;
    for(i=0;i<3U;++i) {
        uint8_t a=pl_round_score_bcd[i],b=score_awards[award][i];
        uint8_t units=(uint8_t)((a&0x0fU)+(b&0x0fU)+carry);
        uint8_t tens=(uint8_t)((a>>4)+(b>>4));
        if(units>=10U) {
            units-=10U;
            ++tens;
        }
        carry=(uint8_t)(tens>=10U);
        if(carry) tens-=10U;
        pl_round_score_bcd[i]=(uint8_t)((tens<<4)|units);
    }
}

void pl_round_score_finish(void)
{
    /* Ending_Run awards table entry 2 once per whole unit of remaining time. */
    uint8_t time=(uint8_t)(pl_round_time_fp>>8);
    while(time--) pl_round_score_add(2U);
}
