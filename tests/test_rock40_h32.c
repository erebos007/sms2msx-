#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "rock40_h32.h"
static uint8_t classes[3520], commits;
static uint8_t clear(uint8_t x,uint8_t y,void *ctx) {
 uint8_t *cl=(uint8_t*)ctx;
 if(commits==255U)return 0;
 assert(x==18&&y==18);
 cl[18U*32U+18U]=0;cl[18U*32U+19U]=0;
 cl[19U*32U+18U]=0;cl[19U*32U+19U]=0;
 ++commits;return 1;
}
int main(void) {
 pl_h32_rock r={0}, n={0};
 unsigned i;
 for(i=0;i<4;i++)classes[(18U+(i>>1))*32U+18U+(i&1)]=0x40;
 assert(!pl_h32_begin(&r,classes,18,18,0)); /* no source guard */
 assert(!pl_h32_begin(&r,classes,19,18,1)); /* misaligned */
 classes[18*32+18]=0;
 assert(!pl_h32_begin(&r,classes,18,18,1)); /* missing one class40 */
 classes[18*32+18]=0x40;
 assert(pl_h32_begin(&r,classes,18,18,1));
 assert(r.state==0x22 && r.x==151 && r.y_fp==0xa000);
 assert(!pl_h32_push_left(&r,136)); /* must clear WORLD first */
 commits=255U;assert(!pl_h32_remove_terrain(&r,clear,classes));
 assert(!r.removed_terrain && classes[18*32+18]==0x40);
 commits=0;assert(pl_h32_remove_terrain(&r,clear,classes));
 assert(r.removed_terrain && commits==1);
 assert(!pl_h32_remove_terrain(&r,clear,classes)); /* no double mutation */
 for(i=0;i<15;i++){
   assert(pl_h32_push_left(&r,136));
   assert(r.x==151-i-1);
   assert(r.state==(i==14?0x25:0x22));
 }
 assert(r.x==136);
 assert(!pl_h32_push_left(&r,135));
 assert(!pl_h32_mark_gangow_hit(&n,1)); /* wrong actor */
 assert(!pl_h32_mark_gangow_hit(&r,0)); /* no source collision */
 assert(!pl_h32_set_fall_y(&r,0x9fff)); /* negative Y step */
 assert(pl_h32_set_fall_y(&r,0xb080));
 assert(pl_h32_mark_gangow_hit(&r,1));
 assert(!pl_h32_mark_gangow_hit(&r,1)); /* one-shot */
 puts("PASS H32: source-gated 40->22->25; WORLD mutation atomic boundary; negative guards");
 return 0;
}