#ifdef PL_MUTABLE_BANKED
#pragma bank 4
#endif
#include "playable_trace.h"
#include "egg_preview.h"

/* Volatile RAM, independent from the legacy D800 diagnostic window.
 * The reader should check snapshot[2] before/after to reject torn reads. */
volatile uint8_t pl_trace_snapshot[64];
volatile uint8_t pl_trace_events[192];
static uint16_t trace_tick;
static uint8_t trace_head, trace_sequence;
static uint8_t previous_accept,previous_phase,previous_egg_state;
static uint8_t previous_grounded;

void pl_trace_reset(void)
{
    uint8_t i;
    trace_tick=0;
    trace_head=trace_sequence=0;
    previous_accept=previous_phase=previous_egg_state=previous_grounded=0;
    for(i=0;i<64U;++i) pl_trace_snapshot[i]=0;
    for(i=0;i<192U;++i) pl_trace_events[i]=0;
}

/* V2: H23 event class is verified against all four committed WORLD cells.
 * V1 used a phase-derived expected class, which is NOT a readback. Wire
 * buffer sizes and 12-byte event layout remain unchanged. */
#define EVENT_BUTTON2 1U
#define EVENT_TERRAIN 2U
#define EVENT_EGG_STATE 3U
#define EVENT_EGG_CONTACT 4U

static void put16(volatile uint8_t *p, uint16_t v)
{
    p[0]=(uint8_t)v;
    p[1]=(uint8_t)(v>>8);
}
static void put32(volatile uint8_t *p, uint32_t v)
{
    p[0]=(uint8_t)v;
    p[1]=(uint8_t)(v>>8);
    p[2]=(uint8_t)(v>>16);
    p[3]=(uint8_t)(v>>24);
}
/* Each event is a single logical transition, not a frame-rate log. */
static void append_event(uint8_t kind,uint8_t actor_id,uint8_t from,
                  uint8_t to,uint8_t klass,uint8_t x,uint16_t y,uint8_t aux)
{
    uint16_t off=(uint16_t)trace_head*12U;
    volatile uint8_t *e=pl_trace_events+off;
    e[0]=(uint8_t)trace_tick;
    e[1]=(uint8_t)(trace_tick>>8);
    e[2]=kind;e[3]=actor_id;e[4]=from;e[5]=to;
    e[6]=klass;e[7]=x;e[8]=(uint8_t)y;
    e[9]=(uint8_t)(y>>8);e[10]=aux;e[11]=0xA7U;
    trace_head=(uint8_t)((trace_head+1U)&15U);
}
void pl_trace_capture(const pl_actor *player,uint8_t stick,
                     uint8_t button1,const pl_b2_live *b2,
                     uint16_t scroll_px)
{
    uint8_t events=0U;
    int16_t player_world_x,player_world_y;
    uint8_t probe_x;
    uint8_t committed_class;
    uint16_t pos;
    if(!player || !b2)return;
    ++trace_tick;  /* Actual gameplay updates, NOT VBlank/host time. */
    ++trace_sequence;
    pl_trace_snapshot[2]=(uint8_t)(trace_sequence|1U);
    player_world_x=(int16_t)(player->x_fp/256L);
    player_world_y=(int16_t)(player->y_fp/256L);
    if(b2->accepted!=previous_accept){
        append_event(EVENT_BUTTON2,1U,previous_accept,b2->accepted,
            0x20U,b2->b2.natural20.x,b2->b2.natural20.y,
            b2->last_action);
        previous_accept=b2->accepted;events|=1U;
    }
    if(b2->phases!=previous_phase){
        /* Read the actual committed 2x2 logical WORLD block, rather than
         * inferring its class from the H23 phase counter. */
        committed_class=0xffU;
        if((b2->last_status&PL_TERRAIN_APPLY_OK) && b2->terrain.classes &&
           b2->b2.natural20.x<=30U && b2->b2.natural20.y<=108U) {
            pos=(uint16_t)b2->b2.natural20.y*32U+b2->b2.natural20.x;
            committed_class=b2->terrain.classes[pos];
            if(b2->terrain.classes[pos+1U]!=committed_class ||
               b2->terrain.classes[pos+32U]!=committed_class ||
               b2->terrain.classes[pos+33U]!=committed_class)
                committed_class=0xffU;
        }
        append_event(EVENT_TERRAIN,0U,previous_phase,b2->phases,
            committed_class,b2->b2.natural20.x,
            b2->b2.natural20.y,b2->last_status);
        previous_phase=b2->phases;events|=2U;
    }
    if(pl_preview_egg_state!=previous_egg_state){
        append_event(EVENT_EGG_STATE,2U,previous_egg_state,
            pl_preview_egg_state,pl_preview_egg_left_class,
            pl_preview_egg_x,pl_preview_egg_world_y,
            pl_preview_egg_right_class);
        previous_egg_state=pl_preview_egg_state;events|=4U;
    }
    if(pl_preview_egg_grounded && !previous_grounded){
        append_event(EVENT_EGG_CONTACT,2U,0U,1U,
            pl_preview_egg_left_class,pl_preview_egg_x,
            pl_preview_egg_world_y,pl_preview_egg_right_class);
        events|=8U;
    }
    previous_grounded=pl_preview_egg_grounded;
    /* Start/end sequence is written last/first so readers reject tearing. */
    pl_trace_snapshot[0]=0xA7U;pl_trace_snapshot[1]=2U;
    put16(pl_trace_snapshot+3,trace_tick);
    pl_trace_snapshot[5]=stick;
    pl_trace_snapshot[6]=button1;
    pl_trace_snapshot[7]=b2->b_last;
    put16(pl_trace_snapshot+8,scroll_px);
    pl_trace_snapshot[10]=events;
    pl_trace_snapshot[11]=b2->accepted;
    pl_trace_snapshot[12]=b2->phases;
    pl_trace_snapshot[13]=pl_preview_egg_state;
    pl_trace_snapshot[14]=pl_preview_egg_outcome;
    pl_trace_snapshot[15]=pl_preview_egg_grounded;
    pl_trace_snapshot[16]=1U;pl_trace_snapshot[17]=1U;
#ifdef PL_ONEGG_EXPERIMENT
    {extern uint8_t pl_player_on_egg;
    pl_trace_snapshot[18]=pl_player_on_egg?5U:(player->grounded?2U:3U);}
#else
    pl_trace_snapshot[18]=0xffU; /* player state FSM not implemented */
#endif
    put32(pl_trace_snapshot+19,(uint32_t)player->x_fp);
    put32(pl_trace_snapshot+23,(uint32_t)player->y_fp);
    /* actor_sim vx/vy are signed integer pixels per gameplay step. */
    put16(pl_trace_snapshot+27,(uint16_t)((int16_t)player->vx*256));
    put16(pl_trace_snapshot+29,(uint16_t)((int16_t)player->vy*256));
    put16(pl_trace_snapshot+31,(uint16_t)player_world_x);
    put16(pl_trace_snapshot+33,(uint16_t)player_world_y);
    pl_trace_snapshot[35]=2U;pl_trace_snapshot[36]=2U;
    pl_trace_snapshot[37]=pl_preview_egg_state;
    put16(pl_trace_snapshot+38,pl_preview_egg_x_fp);
    /* Egg WORLD Y is integer pixels: NOT converted to an invented 8.8. */
    put16(pl_trace_snapshot+40,pl_preview_egg_world_y);
    pl_trace_snapshot[42]=0xffU;pl_trace_snapshot[43]=0xffU;
    pl_trace_snapshot[44]=pl_preview_egg_left_class;
    pl_trace_snapshot[45]=pl_preview_egg_right_class;
    probe_x=(uint8_t)(pl_preview_egg_x>=5U?pl_preview_egg_x-5U:0U);
    pl_trace_snapshot[46]=probe_x;
    put16(pl_trace_snapshot+47,pl_preview_egg_probe_world_y);
    pl_trace_snapshot[49]=b2->last_action;
    pl_trace_snapshot[50]=b2->last_status;
    pl_trace_snapshot[51]=trace_head;
    pl_trace_snapshot[52]=(uint8_t)(scroll_px>>3);
    ++trace_sequence;
    pl_trace_snapshot[2]=(uint8_t)(trace_sequence&0xfeU);
}
