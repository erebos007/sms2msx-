#ifdef PL_MUTABLE_BANKED
#pragma bank 1
#endif
#include "ending.h"
#include "egg_preview.h"
#include "level01_ending.h"
#include "round_status.h"
#include "vdp_burst.h"
#include <string.h>

pl_ending_actor pl_ending_bears[3];
uint8_t pl_ending_active,pl_ending_done,pl_ending_egg_visible;
uint8_t pl_ending_bears_react,pl_ending_size,pl_ending_bytes[22];
uint16_t pl_ending_address;

static uint16_t ending_scroll,egg_y_fp,egg_x_fp,hold;
static int16_t egg_vy;
static uint8_t panel_stage,panel_clock,rows_sent,rows_pending,score_rows;

void pl_ending_begin(uint16_t scroll)
{
    uint8_t i;
    uint16_t offset=(uint16_t)PL_ENDING_FIRST_TILE*8U;
    ending_scroll=scroll;
    egg_y_fp=(uint16_t)((pl_preview_egg_world_y-scroll)&0xf0U)<<8;
    pl_preview_egg_world_y=scroll+(egg_y_fp>>8);
    egg_x_fp=pl_preview_egg_x_fp;
    egg_vy=0;
    panel_stage=panel_clock=rows_sent=rows_pending=score_rows=0U;
    hold=0U;
    pl_ending_done=pl_ending_bears_react=pl_ending_size=0U;
    pl_ending_active=pl_ending_egg_visible=1U;
    for(i=0U;i<3U;++i) {
        pl_ending_bears[i].x_fp=0xf800U;
        pl_ending_bears[i].delay=(uint8_t)(28U*i);
        pl_ending_bears[i].animation=pl_ending_bears[i].timer=0U;
        pl_ending_bears[i].active=1U;
        sms2msx_vdp_upload_ram_atomic(offset,ending_patterns,sizeof(ending_patterns));
        sms2msx_vdp_upload_ram_atomic(0x6000UL+offset,ending_colors,sizeof(ending_colors));
        offset+=0x800U;
    }
    pl_round_score_finish();
}

static uint8_t intersects(uint8_t first,uint8_t last,uint8_t low,uint8_t high)
{
    return first<low ? last>=low : first<high;
}

static void stage_row(uint8_t row,uint8_t source,uint8_t score)
{
    uint16_t world_row=(ending_scroll>>3)+14U+row;
    pl_ending_address=(uint16_t)(0x8005U+(world_row&31U)*32U);
    memcpy(pl_ending_bytes,ending_panel+(uint16_t)source*22U,22U);
    if(score && row==1U) memcpy(pl_ending_bytes+11U,ending_score,6U);
    if(score && row==3U) {
        uint8_t time=(uint8_t)(pl_round_time_fp>>8);
        if(time>99U) time=99U;
        memcpy(pl_ending_bytes+11U,ending_time,5U);
        pl_ending_bytes[16]=ending_digits[time/10U];
        pl_ending_bytes[17]=ending_digits[time%10U];
    }
    pl_ending_size=22U;
}

void pl_ending_step(void)
{
    uint8_t i;
    pl_ending_size=0U;
    if(pl_ending_done) return;
    if(!panel_stage) {
        for(i=0U;i<3U;++i) {
            pl_ending_actor *bear=&pl_ending_bears[i];
            if(!bear->active) continue;
            if(bear->delay) --bear->delay;
            else {
                bear->x_fp-=0x80U;
                if(++bear->timer==8U) {
                    bear->timer=0U;
                    bear->animation=(uint8_t)((bear->animation+1U)&3U);
                }
                if(bear->x_fp<0x0800U) bear->active=0U;
            }
        }
        if(!pl_ending_bears_react && pl_ending_bears[1].active) {
            uint8_t x=(uint8_t)(egg_x_fp>>8),y=(uint8_t)(egg_y_fp>>8);
            uint8_t bear_x=(uint8_t)(pl_ending_bears[1].x_fp>>8);
            if(intersects((uint8_t)(y-14U),y,160U,176U) &&
               intersects((uint8_t)(x-7U),(uint8_t)(x+7U),
                          (uint8_t)(bear_x+4U),(uint8_t)(bear_x+8U))) {
                pl_ending_bears_react=1U;
                egg_y_fp=0xb000U;
                egg_vy=-0x0200;
            }
        }
        if(pl_ending_bears_react && pl_ending_egg_visible) {
            egg_x_fp-=0x80U;
            egg_vy+=0x20;
            egg_y_fp+=(uint16_t)egg_vy;
            if(egg_y_fp>=0xb100U) {
                egg_y_fp=0xb000U;
                egg_vy=-0x0200;
            }
            pl_preview_egg_x=(uint8_t)(egg_x_fp>>8);
            pl_preview_egg_world_y=ending_scroll+(egg_y_fp>>8);
            if(egg_x_fp<0x0800U) pl_ending_egg_visible=0U;
        }
        if(pl_ending_bears[2].active) return;
        panel_stage=1U;
        panel_clock=8U;
    }
    if(panel_stage<=5U && !--panel_clock) {
        rows_sent=0U;
        rows_pending=panel_stage;
        if(panel_stage==5U) hold=0x180U;
        ++panel_stage;
        panel_clock=8U;
    }
    if(rows_pending) {
        stage_row(rows_sent,(uint8_t)(6U-panel_stage+rows_sent),0U);
        ++rows_sent;
        --rows_pending;
    }
    if(hold && !--hold) pl_ending_done=1U;
    if(hold==0x100U) {
        pl_round_score_add(4U);
        score_rows=2U;
    }
    if(score_rows) {
        uint8_t row=score_rows==2U ? 1U : 3U;
        stage_row(row,row,1U);
        --score_rows;
    }
}
