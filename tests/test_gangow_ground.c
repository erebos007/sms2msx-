#include "../games/PenguinLand/runtime/gangow_timed.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>

/* Record the actual call order and coordinates; reject unexpected probes. */
typedef struct { uint8_t x,y,value; } sample;
typedef struct { sample s[4]; unsigned n,used; } oracle;
static uint8_t tile(uint8_t x, uint8_t y, void *ctx)
{
    oracle *o=ctx;
    assert(o->used < o->n);
    assert(x==o->s[o->used].x && y==o->s[o->used].y);
    return o->s[o->used++].value;
}
static pl_gangow_ground initial(uint8_t direction)
{
    pl_gangow_ground a={0};
    a.timed.direction=direction;
    a.timed.vx_fp=direction?128:-128;
    a.timed.descriptor=direction?0x2c7b:0x2c73;
    a.timed.frame_limit=2; a.timed.frame_period=8;
    a.timed.animation_clock=7;
    a.x_fp=0x6480; a.screen_y=80; a.cooldown58=1;
    return a;
}
static void check_probe_paths(void)
{
    unsigned n=0;
    for(unsigned dir=0;dir<2;dir++)
    for(unsigned mask=0;mask<16;mask++)
    for(unsigned high=0;high<2;high++) {
        pl_gangow_ground a=initial((uint8_t)dir);
        uint8_t expected_x=dir?101:100;
        uint8_t front=(uint8_t)(expected_x+(dir?8:-9));
        uint8_t back=(uint8_t)(expected_x+(dir?-12:12));
        uint8_t reverse=0, wait=0;
        oracle o={0};
        /* Source raw classes: 10h is zero AFTER AND E0h, 20h nonzero. */
        o.s[o.n++]=(sample){front,79,mask&1?0x20:0x10};
        if(!(mask&1))
            o.s[o.n++]=(sample){front,81,mask&2?0x40:0x10};
        reverse=(uint8_t)((mask&1) || (!(mask&2) && !high));
        if(reverse) {
            o.s[o.n++]=(sample){back,79,mask&4?0x60:0x10};
            if(!(mask&4))
                o.s[o.n++]=(sample){back,81,mask&8?0x80:0x10};
            wait=(uint8_t)((mask&4) || !(mask&8));
        }
        assert(pl_gangow_step_ground(&a,0,0,200,high?81:80,tile,&o));
        assert(o.used==o.n && a.x_fp==(dir?0x6500:0x6400));
        assert(a.timed.direction==(reverse?!dir:dir));
        assert(a.timed.state==(wait?2:0));
        assert(a.timed.timer33==(wait?0x40:0));
        assert(a.cooldown58==(reverse?0x10:1));
        assert(a.timed.animation_clock==0 && a.timed.animation_frame==(wait?0:1));
        assert(a.timed.vx_fp==(a.timed.direction?128:-128));
        assert(a.timed.descriptor==(wait?0x2c83:(a.timed.direction?0x2c7b:0x2c73)));
        n++;
    }
    printf("walk probe-order vectors: %u PASS\n",n);
}
static void check_state0_windows(void)
{
    unsigned n=0;
    /* Exhaustive byte-position comparison, including both wrap edges. */
    for(unsigned x=0;x<256;x++) for(unsigned p=0;p<256;p++) {
        pl_gangow_ground a=initial(1);
        a.x_fp=(uint16_t)((x<<8)|0x80); a.cooldown58=0; a.timed.timer33=1;
        uint8_t lower=(uint8_t)(x-32U),upper=(uint8_t)(x+32U);
        unsigned chase=(p>lower && p<=upper);
        uint8_t moved_x=(uint8_t)(x+1U);
        oracle o={.s={{(uint8_t)(moved_x+8),79,0},{(uint8_t)(moved_x+8),81,0x20}},.n=chase?0:2};
        assert(pl_gangow_step_ground(&a,(uint8_t)p,80,0,0,tile,&o));
        assert(o.used==o.n);
        assert(a.timed.state==(chase?1:0));
        assert(a.timed.timer33==(chase?64:0));
        assert(a.x_fp==(chase?(uint16_t)((x<<8)|128):(uint16_t)((x+1U)<<8)));
        if(chase) {
            assert(a.timed.direction==(p>=x));
            assert(a.timed.vx_fp==(p>=x?256:-256));
        }
        n++;
    }
    printf("player window byte vectors: %u PASS\n",n);
    n=0;
    for(unsigned x=0;x<256;x++) for(unsigned e=0;e<256;e++) {
        pl_gangow_ground a=initial(1);
        a.x_fp=(uint16_t)((x<<8)|128);
        uint8_t lower=(uint8_t)(x-8U),upper=(uint8_t)(x+8U);
        unsigned wait=(e>lower && e<=upper);
        uint8_t moved_x=(uint8_t)(x+1U);
        oracle o={.s={{(uint8_t)(moved_x+8),79,0},{(uint8_t)(moved_x+8),81,0x20}},.n=wait?0:2};
        assert(pl_gangow_step_ground(&a,0,80,(uint8_t)e,0,tile,&o));
        assert(o.used==o.n && a.timed.state==(wait?2:0));
        assert(a.x_fp==(wait?(uint16_t)((x<<8)|128):(uint16_t)((x+1U)<<8)));
        assert(a.timed.timer33==(wait?64:0));
        n++;
    }
    printf("egg window byte vectors: %u PASS\n",n);
}
static void check_service_boundaries(void)
{
    pl_gangow_ground a=initial(0);
    a.timed.state=1; a.timed.vx_fp=-256; a.timed.timer33=2;
    oracle o={.s={{90,79,0},{90,81,0x20}},.n=2};
    assert(pl_gangow_step_ground(&a,100,80,100,0,tile,&o));
    assert(o.used==2 && a.x_fp==0x6380 && a.timed.state==1 && a.timed.timer33==1);
    o=(oracle){0};
    assert(pl_gangow_step_ground(&a,100,80,100,0,tile,&o));
    assert(a.x_fp==0x6380 && a.timed.state==0 && a.timed.vx_fp==-128);
    /* Egg Y=0 wraps to FFh, so it cannot trigger the downward guard. */
    a=initial(0); a.x_fp=0x0040; a.screen_y=0;
    o=(oracle){.s={{246,255,0},{246,1,0}},.n=2};
    assert(pl_gangow_step_ground(&a,0,1,100,0,tile,&o));
    assert(o.used==2 && a.x_fp==0xffc0 && a.timed.direction==0);
    /* State 3 belongs to the separate score/clear service. */
    a.timed.state=3; pl_gangow_ground saved=a;
    o=(oracle){0};
    assert(!pl_gangow_step_ground(&a,0,0,0,0,tile,&o));
    assert(!memcmp(&a,&saved,sizeof(a)));
    puts("same-service / wrap / unhandled vectors: 4 PASS");
}
int main(void)
{
    check_probe_paths(); check_state0_windows(); check_service_boundaries(); return 0;
}
