"""ROM 0BEEh/0C37h byte-arithmetic regression, not speculative hitboxes."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'games/PenguinLand/runtime'
HARNESS = r'''
#include <stdint.h>
#include "actor_pair.h"
int main(void) {
    pl_sms_pair_actor a={0},b={0};
    unsigned h,l,d,e;
    /* Sweep H,D through all byte values; vary L,E, including wrap cases.
       Reference independently models the Z80 0C88h branch and carry. */
    for(h=0;h<256;++h) for(d=0;d<256;++d) {
       l=(h*37U+23U)&255U; e=(d*53U+31U)&255U;
       if(pl_sms_interval_carry((uint8_t)h,(uint8_t)l,(uint8_t)d,(uint8_t)e)
          != (uint8_t)((h>=d)?(h<e):(l>=d))) return 1;
    }
    a.subtype=0x35; a.y=10; a.y_offset=0; a.y_extent=8;
    a.x=20; a.x_offset=0; a.x_extent=8;
    b.y=12; b.y_offset=0; b.y_extent=12;
    b.x=24; b.x_offset=0; b.x_extent=12;
    b.other_subtype=0xAA;
    if(!pl_sms_actor_pair_check(&a,&b)) return 2;
    if(b.interaction!=1 || b.other_subtype!=0x35) return 3;
    a.y=30;
    if(pl_sms_actor_pair_check(&a,&b)!=0 || b.interaction) return 4;
    if(b.other_subtype!=0x35) return 5; /* IX+23 unchanged on miss */
    a.y=10; a.x=100;
    if(pl_sms_actor_pair_check(&a,&b)!=0 || b.interaction) return 6;
    /* 0C37h point test: start inclusive, end exclusive. */
    if(!pl_sms_point_in_actor(24,12,&b)) return 7;
    if(!pl_sms_point_in_actor(35,23,&b)) return 8;
    if(pl_sms_point_in_actor(36,23,&b)) return 9;
    if(pl_sms_point_in_actor(35,24,&b)) return 10;
    /* Exact 8-bit wrap semantics of 0C88h, not unbounded geometry. */
    if(pl_sms_interval_carry(2,2,250,6)!=0) return 11;
    if(pl_sms_interval_carry(2,251,250,6)!=1) return 12;
    if(pl_sms_interval_carry(253,253,250,6)!=0) return 13;
    /* Y sample is SOURCE.y + y_offset + y_extent, NOT its origin. */
    a.subtype=7; a.x=24; a.y=1; a.y_offset=3; a.y_extent=10;
    if(!pl_sms_actor_pair_check(&a,&b)) return 14;
    return 0;
}
'''

class SmsActorPairTests(unittest.TestCase):
    def test_rom_byte_semantics(self):
        gcc = shutil.which('gcc')
        if not gcc:
            self.skipTest('gcc unavailable')
        with tempfile.TemporaryDirectory() as tmp:
            driver = Path(tmp)/'main.c'
            exe = Path(tmp)/'test'
            driver.write_text(HARNESS)
            subprocess.run([gcc,'-std=c99','-Wall','-Wextra','-Werror',
                            '-fsanitize=undefined','-I',str(SRC),
                            str(SRC/'actor_pair.c'),str(driver),'-o',str(exe)],check=True)
            subprocess.run([str(exe)],check=True)

if __name__ == '__main__':
    unittest.main()
