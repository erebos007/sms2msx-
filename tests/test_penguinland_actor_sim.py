"""Host-side, native-C black-box tests for provisional Penguin Land actors."""
import pathlib
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
SOURCE = ROOT / "games/PenguinLand/runtime/actor_sim.c"
HEADER_DIR = SOURCE.parent
HARNESS = r'''
#include <stdint.h>
#include "actor_sim.h"
static uint8_t solid(uint16_t x,uint16_t y,void *unused) {
 (void)unused;
 return x>=10 || y>=10 || y==6 || (x==6 && y>=2);
}
static int check(int ok,int code){return ok?0:code;}
int main(void) {
 pl_actor player,egg;
 pl_actor_init(&player,20,30);
 player.vx=5; player.vy=0; pl_actor_step(&player,solid,0);
 if(check(player.x_fp==25L*256,1)) return 1;
 player.vx=20; pl_actor_step(&player,solid,0);
 if(check(player.x_fp==32L*256 && player.vx==0,2)) return 2;
 pl_actor_init(&player,16,25); player.vy=20;
 pl_actor_step(&player,solid,0);
 if(check(player.y_fp==32L*256 && player.grounded==1 && player.vy==0,3)) return 3;
 pl_actor_init(&player,16,16); player.vy=-30;
 pl_actor_step(&player,solid,0);
 if(check(player.y_fp==0 && player.vy==0,4)) return 4;
 pl_actor_init(&player,8,32); pl_actor_init(&egg,24,32);
 if(check(pl_actor_push_egg(&player,&egg,1,solid,0)==1,5)) return 5;
 if(check(player.x_fp==9L*256 && egg.x_fp==25L*256,6)) return 6;
 pl_actor_init(&player,16,32); pl_actor_init(&egg,32,32);
 egg.x_fp=32L*256;
 /* Wall begins x=48, so a 16px egg at x=32 cannot advance. */
 if(check(pl_actor_push_egg(&player,&egg,1,solid,0)==0,7)) return 7;
 if(check(player.x_fp==16L*256 && egg.x_fp==32L*256,8)) return 8;
 return 0;
}
'''

class ActorKernelTests(unittest.TestCase):
    def test_native_collision_sweeps_and_atomic_egg_push(self):
        gcc = shutil.which("gcc")
        if not gcc:
            self.skipTest("gcc not installed")
        with tempfile.TemporaryDirectory() as tmp:
            driver = pathlib.Path(tmp) / "harness.c"
            exe = pathlib.Path(tmp) / "harness"
            driver.write_text(HARNESS)
            subprocess.run([gcc, "-std=c99", "-Wall", "-Wextra", "-Werror",
                            "-fsanitize=undefined", "-I", str(HEADER_DIR),
                            str(SOURCE), str(driver), "-o", str(exe)], check=True)
            subprocess.run([str(exe)], check=True)

if __name__ == "__main__":
    unittest.main()
