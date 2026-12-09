#ifdef PL_MUTABLE_BANKED
#pragma bank 5
#endif
#include "round_bonus.h"
#include "round_status.h"
#include "level01_bonus_spawns.h"
#include <string.h>

pl_round_bonus pl_round_bonuses[PL_ROUND_BONUS_SLOTS];
static uint8_t spawn_index,spawn_size;
static const uint8_t *spawns;

void pl_round_bonus_reset(void)
{
    memset(pl_round_bonuses,0,sizeof(pl_round_bonuses));
    spawn_index=0U;
    spawns=pl_round_number==2U?level02_bonus_spawns:level01_bonus_spawns;
    spawn_size=pl_round_number==2U?sizeof(level02_bonus_spawns):sizeof(level01_bonus_spawns);
    /* Round_Setup starts at MapRow=0Ch. SpawnEnemies runs on increments. */
    while(spawn_index<spawn_size && spawns[spawn_index]<=12U) spawn_index+=2U;
}

void pl_round_bonus_service(uint16_t scroll,uint8_t tick)
{
    uint8_t i,map_row=(uint8_t)(12U+(scroll>>4));
    for(i=0U;i<PL_ROUND_BONUS_SLOTS;++i) {
        pl_round_bonus *bonus=&pl_round_bonuses[i];
        if(!bonus->state) continue;
        if(bonus->y<scroll) bonus->state=0U;
        else if(bonus->state==2U && tick) {
            /* Bonus_FlyAway adds -0080h; the first service borrows. */
            if(!(bonus->timer&1U)) --bonus->y;
            if(++bonus->timer==0x80U) {
                pl_round_score_add(3U);
                bonus->state=0U;
            }
        }
    }
    while(spawn_index<spawn_size && spawns[spawn_index]<=map_row) {
        for(i=0U;i<PL_ROUND_BONUS_SLOTS;++i) {
            pl_round_bonus *bonus=&pl_round_bonuses[i];
            if(bonus->state) continue;
            bonus->state=1U;
            bonus->timer=0U;
            bonus->y=(uint16_t)spawns[spawn_index]*16U+24U;
            bonus->x=spawns[spawn_index+1U];
            break;
        }
        spawn_index+=2U;
    }
}

void pl_round_bonus_reveal(uint8_t cell_x,uint8_t cell_y)
{
    uint8_t i;
    for(i=0U;i<PL_ROUND_BONUS_SLOTS;++i) {
        pl_round_bonus *bonus=&pl_round_bonuses[i];
        if(bonus->state==1U && ((bonus->x>>3)&0xfeU)==cell_x &&
           ((bonus->y>>3)&0xfeU)==cell_y)
            bonus->state=2U;
    }
}
