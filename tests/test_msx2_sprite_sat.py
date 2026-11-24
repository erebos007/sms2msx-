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
PACK_TEST_C = r'''
#include <assert.h>
#include "sprite_sat_writer.h"

int main(void)
{
    sms2msx_sat_actor actors[34] = {{0}};
    sms2msx_sat_pack_result result;
    uint8_t sat[SMS2MSX_SAT_BYTES];
    uint16_t slots[SMS2MSX_SAT_MAX_SPRITES];
    uint16_t i;

    actors[0] = (sms2msx_sat_actor){199, 0, 0, 0, 1};
    actors[1] = (sms2msx_sat_actor){217, 0, 0, 0, 1};
    for (i = 2; i < 10; ++i) {
        actors[i] = (sms2msx_sat_actor){200, (uint8_t)i, 4, 0, 1};
    }
    actors[10] = (sms2msx_sat_actor){215, 22, 8, 0, 1};
    actors[11] = (sms2msx_sat_actor){216, 33, 12, 0, 1};
    actors[12] = (sms2msx_sat_actor){391, 44, 16, 0, 1};
    actors[13] = (sms2msx_sat_actor){392, 55, 20, 0, 1};

    sms2msx_sat_pack_fullscreen(actors, 15, 200, sat, slots, &result);
    assert(result.written == 10 && result.clipped == 2);
    assert(result.forbidden_y == 1 && result.saturated_line == 1);
    assert(result.full_sat == 0);
    for (i = 0; i < 8; ++i) {
        assert(slots[i] == i + 2);
        assert(sat[i * 4] == 199 && sat[i * 4 + 1] == i + 2);
    }
    assert(slots[8] == 11 && sat[32] == 215 && sat[34] == 12);
    assert(slots[9] == 12 && sat[36] == 134 && sat[38] == 16);
    assert(sat[40] == 0xd8);

    for (i = 0; i < 34; ++i) {
        actors[i] = (sms2msx_sat_actor){(uint16_t)(16 * (i / 8)),
                                      (uint8_t)i, 4, 0, 1};
    }
    sms2msx_sat_pack_fullscreen(actors, 34, 0, sat, slots, &result);
    assert(result.written == 32 && result.full_sat == 2);
    assert(result.saturated_line == 0 && result.clipped == 0);
    assert(slots[31] == 31 && sat[124] == 47);
    return 0;
}
'''


class SpriteSatTest(unittest.TestCase):
    def test_fullscreen_sat_y_and_d8_termination_guard(self):
        self.compile_and_run(TEST_C)

    def test_packing_preserves_priority_and_enforces_v9938_limits(self):
        self.compile_and_run(PACK_TEST_C, 'sprite_sat_writer.c')

    def compile_and_run(self, source, *extra_sources):
        cc=shutil.which('gcc')
        if not cc: self.skipTest('GCC unavailable')
        with tempfile.TemporaryDirectory() as tmp:
            src=Path(tmp)/'check.c'
            exe=Path(tmp)/'check'
            src.write_text(source)
            subprocess.run([cc,'-std=c99','-Wall','-Wextra','-Werror',
                            '-fsanitize=undefined','-I',str(SAT),str(src),
                            str(SAT/'sprite_sat.c'),
                            *(str(SAT / name) for name in extra_sources),
                            '-o',str(exe)],check=True)
            subprocess.run([str(exe)],check=True)
if __name__=='__main__': unittest.main()
