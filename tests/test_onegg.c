#include "onegg.h"
#include <assert.h>
#include <stdio.h>
static unsigned n; static uint8_t xs[2],ys[2],values[2];
static uint8_t probe(uint8_t x,uint8_t y,void *ctx){(void)ctx;assert(n<2);xs[n]=x;ys[n]=y;return values[n++];}
int main(void){
 pl_onegg_box egg={100,100,242,14,249,14,0,0}; uint16_t ev=0;
 pl_onegg p={0x6400,0x5800,0,0x100,3,0,32,242,14,249,14,0};
 assert(pl_onegg_enter(&p,&egg,&ev,probe,0)==1 && p.state==5 && p.vx==0xff00 && ev==0x100 && !p.vy);
 assert(n==1 && xs[0]==84 && ys[0]==92);
 n=0;values[1]=0xe0;assert(!pl_onegg_step(&p,&egg,0,0,probe,0));assert(n==2 && xs[0]==106 && ys[0]==87 && ys[1]==75 && p.x==0x6300 && p.vy==32 && p.state==5);
 n=0;values[0]=0x40;assert(!pl_onegg_step(&p,&egg,0,0,probe,0));assert(p.vx==0 && p.x==0x6300);
 n=0;assert(pl_onegg_step(&p,&egg,1,0,probe,0)==1 && n==0);
 n=0;p.y=0x6400;assert(!pl_onegg_step(&p,&egg,0,0,probe,0) && p.state==3 && !p.vx);
 p=(pl_onegg){0x6500,0x5800,0,0x100,3,0,32,242,14,249,14,0};n=0;values[0]=0xe0;assert(pl_onegg_enter(&p,&egg,&ev,probe,0)==2 && n==2 && p.state==3 && !p.vy);
 n=0;values[0]=0;assert(pl_onegg_enter(&p,&egg,&ev,probe,0)==1 && p.vx==0x100 && ev==0xff00);
 n=0;p.vy=0xff01;assert(!pl_onegg_step(&p,&egg,0,1,probe,0) && p.vy==0xff90);
 /* Gravity runs before contact; stun skips gravity but not X movement. */
 p=(pl_onegg){0x6400,0x6300,0,0x0100,5,0,32,242,14,249,14,0};n=0;
 assert(!pl_onegg_step(&p,&egg,0,0,probe,0) && p.y==0x6400 && p.state==3);
 p=(pl_onegg){0x6400,0x5800,0x0100,0x0100,5,2,32,242,14,249,14,0};n=0;
 assert(!pl_onegg_step(&p,&egg,0,0,probe,0) && p.x==0x6500 && p.y==0x5800 && p.vy==0x0100 && p.stun==1);
 p=(pl_onegg){0x6400,0x5800,0,0x06f1,5,0,32,242,14,249,14,0};n=0;
 assert(!pl_onegg_step(&p,&egg,0,0,probe,0) && p.vy==0x0700);
 p=(pl_onegg){0x6400,0x8500,0,0,3,0,32,242,14,249,14,0};n=0;
 assert(!pl_onegg_enter(&p,&egg,&ev,probe,0) && n==0 && p.state==3);
 /* 0BEE: variable foot, contact flag and retained identity on miss. */
 p=(pl_onegg){0x6400,0x5000,0,0,3,0,32,242,22,249,14,7};
 n=0; assert(pl_onegg_enter(&p,&egg,&ev,probe,0)==1 && egg.contact==1 && egg.contact_id==7);
 p.height=19; n=0; assert(!pl_onegg_enter(&p,&egg,&ev,probe,0) && !egg.contact && egg.contact_id==7 && n==0);
 p.y=0x6400; p.height=14; n=0; assert(!pl_onegg_enter(&p,&egg,&ev,probe,0) && !egg.contact);
 p.y=0x5600; n=0; assert(pl_onegg_enter(&p,&egg,&ev,probe,0)==1 && egg.contact);
 assert(pl_onegg_jump_velocity(0,0)==0xfc80);
 assert(pl_onegg_jump_velocity(0,1)==0xfc00);
 assert(pl_onegg_jump_velocity(0x20,0)==0xfd80);
 assert(pl_onegg_jump_velocity(0xe0,1)==0xfd80);
 puts("OnEgg source slice: 20 scenarios PASS");return 0;
}
