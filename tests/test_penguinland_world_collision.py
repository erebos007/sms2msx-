"""Synthetic collision fixtures; intentionally do not assume SMS tile semantics."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'games/PenguinLand/runtime'
HARNESS=r'''
#include <stdint.h>
#include "actor_sim.h"
#include "world_collision.h"
static uint8_t map[PL_WORLD_CELLS];
static uint8_t solid_ids[256];
int main(void) {
 pl_world_collision w={map,solid_ids};
 pl_actor actor,egg;
 uint16_t i,addr;
 unsigned scroll,y,x;
 solid_ids[9]=1;
 for(i=0;i<PL_WORLD_WIDTH;++i)
    if(!pl_world_replace_tile(&w,i,8,9)) return 1;
 if(pl_world_is_solid(32,0,&w)!=1 || pl_world_is_solid(0,110,&w)!=1) return 2;
 if(pl_world_is_solid(2,6,&w)!=0 || pl_world_is_solid(2,8,&w)!=1) return 3;
 pl_actor_init(&actor,16,32); actor.vy=28;
 pl_actor_step(&actor,pl_world_is_solid,&w);
 if(actor.y_fp!=48L*256 || !actor.grounded || actor.vy) return 4;
 /* Push succeeds while the adjacent world cell is passable. */
 pl_actor_init(&actor,32,32); pl_actor_init(&egg,48,32);
 if(!pl_actor_push_egg(&actor,&egg,1,pl_world_is_solid,&w)) return 5;
 if(actor.x_fp!=33L*256 || egg.x_fp!=49L*256) return 6;
 pl_actor_init(&actor,32,32); pl_actor_init(&egg,48,32);
 pl_world_replace_tile(&w,8,4,9); pl_world_replace_tile(&w,8,5,9);
 /* Egg at x48 occupies [48,63], blocked at x64 as soon as pushed. */
 if(pl_actor_push_egg(&actor,&egg,1,pl_world_is_solid,&w)!=0) return 7;
 if(actor.x_fp!=32L*256 || egg.x_fp!=48L*256) return 8;
 if(!pl_world_replace_tile(&w,8,4,0) || !pl_world_replace_tile(&w,8,5,0)) return 9;
 if(pl_actor_push_egg(&actor,&egg,1,pl_world_is_solid,&w)!=1) return 10;
 if(pl_world_replace_tile(&w,31,110,0)!=0) return 11;
 /* World row residency is independent of the 32-row wrapping VRAM slot. */
 for(scroll=0;scroll<=86;++scroll) {
  for(y=0;y<110;++y) for(x=0;x<32;++x) {
   uint8_t expected=(uint8_t)(y>=scroll && y<scroll+32);
   uint8_t actual=pl_world_ring_pnt_address((uint16_t)x,(uint16_t)y,
                                                 (uint8_t)scroll,&addr);
   if(actual!=expected) return 12;
   if(actual && addr!=(uint16_t)(PL_WORLD_PNT_BASE+(y%32)*32+x)) return 13;
  }
 }
 if(pl_world_ring_pnt_address(32,0,0,&addr) ||
    pl_world_ring_pnt_address(0,110,86,&addr) ||
    pl_world_ring_pnt_address(0,0,0,0)) return 14;
 /* Overwritten ring slot must never receive a deferred write to a distant
    world row merely because the physical slot number aliases. */
 if(pl_world_ring_pnt_address(1,0,32,&addr)) return 15;
 if(!pl_world_ring_pnt_address(31,86,86,&addr) || addr!=0x82DF) return 16;
 return 0;
}
'''
class WorldCollisionTests(unittest.TestCase):
 def test_synthetic_level_collision_and_mutation(self):
  gcc=shutil.which('gcc')
  if not gcc:self.skipTest('gcc unavailable')
  with tempfile.TemporaryDirectory() as tmp:
   driver=Path(tmp)/'main.c';exe=Path(tmp)/'test'
   driver.write_text(HARNESS)
   subprocess.run([gcc,'-std=c99','-Wall','-Wextra','-Werror','-fsanitize=undefined',
    '-I',str(SRC),str(SRC/'world_collision.c'),str(SRC/'actor_sim.c'),str(driver),'-o',str(exe)],check=True)
   subprocess.run([str(exe)],check=True)
if __name__=='__main__': unittest.main()
