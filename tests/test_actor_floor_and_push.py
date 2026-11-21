"""Regression for grounded contact and atomic egg push using existing actor kernel."""
import pathlib
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
SOURCE = ROOT / "games/PenguinLand/runtime/actor_sim.c"
HARNESS = r'''
#include <stdint.h>
#include <assert.h>
#include "actor_sim.h"
static uint8_t world(uint16_t x,uint16_t y,void *unused){(void)unused;return x>=10 || y>=10 || y==6 || (x==6 && y>=2);}
static uint8_t pushtrap(uint16_t x,uint16_t y,void *unused){(void)unused;return x==3 && y==4;}
int main(void){
 pl_actor a,e;
 pl_actor_init(&a,16,32);a.vy=20;pl_actor_step(&a,world,0);
 assert(a.grounded && a.y_fp==32L*256);
 pl_actor_step(&a,world,0);assert(a.grounded);
 a.vy=-1;pl_actor_step(&a,world,0);assert(!a.grounded);
 pl_actor_init(&a,8,32);pl_actor_init(&e,24,32);
 assert(pl_actor_push_egg(&a,&e,1,world,0));
 assert(a.x_fp==9L*256 && e.x_fp==25L*256);
 pl_actor_init(&a,8,32);pl_actor_init(&e,24,47);
 assert(!pl_actor_push_egg(&a,&e,1,pushtrap,0));
 assert(a.x_fp==8L*256 && e.x_fp==24L*256);
 return 0;
}
'''

class ActorFloorPushTests(unittest.TestCase):
    def test_floor_contact_and_atomic_push(self):
        gcc = shutil.which("gcc")
        if not gcc:
            self.skipTest("gcc not installed")
        with tempfile.TemporaryDirectory() as tmp:
            driver = pathlib.Path(tmp) / "harness.c"
            exe = pathlib.Path(tmp) / "harness"
            driver.write_text(HARNESS)
            subprocess.run([gcc, "-std=c99", "-Wall", "-Wextra", "-Werror", "-fsanitize=undefined",
                            "-I", str(SOURCE.parent), str(SOURCE), str(driver), "-o", str(exe)], check=True)
            subprocess.run([str(exe)], check=True)

if __name__ == "__main__":
    unittest.main()
