"""Host-C black-box regression of the ROM 29E7h anti-idle timer model."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
HERE = ROOT / "games/PenguinLand/runtime"
HARNESS = r'''
#include "cameel_timer.h"
int main(void) {
    pl_cameel_timer t;
    unsigned n;
    pl_cameel_timer_init(&t);
    if(t.ticks!=2048 || t.pending_spawn) return 1;
    for(n=0;n<40;++n)
        if(pl_cameel_timer_tick(&t,0,0,0) || t.ticks!=2048) return 2;
    for(n=0;n<2047;++n)
        if(pl_cameel_timer_tick(&t,1,0,0)) return 3;
    if(t.ticks!=1) return 4;
    if(pl_cameel_timer_tick(&t,1,0,0)!=1 || t.ticks!=0) return 5;
    for(n=0;n<40;++n)
        if(pl_cameel_timer_tick(&t,1,0,0)) return 6;
    /* Cameel active gates and reloads. */
    if(pl_cameel_timer_tick(&t,1,0,1) || t.ticks!=2048 || t.pending_spawn) return 7;
    for(n=0;n<250;++n)
        if(pl_cameel_timer_tick(&t,1,0,0)) return 8;
    if(t.ticks!=1798) return 9;
    /* Horizontal egg velocity in either byte reloads; signedness irrelevant. */
    if(pl_cameel_timer_tick(&t,1,0x8000,0) || t.ticks!=2048) return 10;
    for(n=0;n<2047;++n)
        if(pl_cameel_timer_tick(&t,1,0,0)) return 11;
    if(pl_cameel_timer_tick(&t,1,0,0)!=1) return 12;
    /* A new round reinitializes the counter. */
    pl_cameel_timer_init(&t);
    if(t.ticks!=2048 || t.pending_spawn) return 13;
    return 0;
}
'''

class CameelTimerTests(unittest.TestCase):
    def test_source_derived_timer(self):
        gcc=shutil.which("gcc")
        if not gcc:
            self.skipTest("gcc unavailable")
        with tempfile.TemporaryDirectory() as tmp:
            driver=Path(tmp)/"harness.c"
            exe=Path(tmp)/"harness"
            driver.write_text(HARNESS)
            subprocess.run([gcc,"-std=c99","-Wall","-Wextra","-Werror",
                            "-fsanitize=undefined","-I",str(HERE),
                            str(HERE/"cameel_timer.c"),str(driver),"-o",str(exe)],check=True)
            subprocess.run([str(exe)],check=True)

if __name__=="__main__":
    unittest.main()
