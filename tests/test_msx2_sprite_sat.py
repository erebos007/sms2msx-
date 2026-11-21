"""Host contract checks for V9938 full-screen R#23 sprite SAT coordinates."""
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SAT = ROOT / 'src/backend/msx2'
TEST_C = r'''
#include <stdint.h>
#include <stdio.h>
#include "sprite_sat.h"
int main(void) {
    uint16_t y, c, exact=0, excluded=0;
    uint8_t raw, valid;
    for(y=0;y<880;++y) {
        raw=0x6a;
        valid=sms2msx_sat_fullscreen_world_y(y,&raw);
        if((uint8_t)(y-1U)==SMS2MSX_SAT_Y_TERMINATOR) {
            if(valid || raw!=0x6a) return 1;
            ++excluded;
        } else {
            if(!valid || raw!=(uint8_t)(y-1U)) return 2;
            ++exact;
            for(c=0;c<256;++c) {
                /* Actual pixel row in full-screen R#23 plane, modulo 256. */
                uint8_t projected=(uint8_t)((unsigned)raw+1U-c);
                if(projected != (uint8_t)(y-c)) return 3;
            }
        }
    }
    if(exact!=877 || excluded!=3) return 4;
    if(sms2msx_sat_fullscreen_world_y(217,0)) return 5;
    if(sms2msx_sat_fullscreen_world_y(473,0)) return 6;
    if(sms2msx_sat_fullscreen_world_y(729,0)) return 7;
    puts("PASS: 877/880 exact world Y, 3 forbidden D8h slots, 256 R#23 offsets for each");
    return 0;
}
'''
class SpriteSatTest(unittest.TestCase):
    def test_fullscreen_sat_y_and_d8_termination_guard(self):
        cc=shutil.which('gcc')
        if not cc: self.skipTest('GCC unavailable')
        with tempfile.TemporaryDirectory() as tmp:
            src=Path(tmp)/'check.c'
            exe=Path(tmp)/'check'
            src.write_text(TEST_C)
            subprocess.run([cc,'-std=c99','-Wall','-Wextra','-Werror',
                            '-fsanitize=undefined','-I',str(SAT),str(src),
                            str(SAT/'sprite_sat.c'),'-o',str(exe)],check=True)
            subprocess.run([str(exe)],check=True)
if __name__=='__main__': unittest.main()
