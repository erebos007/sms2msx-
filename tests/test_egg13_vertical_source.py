#!/usr/bin/env python3
"""Source-law fixed point tests; egg H28 is mocked only for test isolation."""
from pathlib import Path
import shutil, subprocess, tempfile, unittest
ROOT=Path(__file__).resolve().parents[1]
GAME=ROOT/'games/PenguinLand/runtime'
TEST=ROOT/'tests'
class Egg13VerticalTest(unittest.TestCase):
    @unittest.skipUnless(shutil.which('gcc'), 'gcc unavailable')
    def test_source_integrator(self):
        self._run(['-I'+str(GAME),str(TEST/'test_egg13_vertical.c')])
    @unittest.skipUnless(shutil.which('gcc'), 'gcc unavailable')
    def test_preview_center_contact(self):
        self._run(['-I'+str(TEST/'host_stubs'),'-I'+str(GAME),
                   str(GAME/'bg_anim.c'),str(GAME/'egg_preview.c'),
                   str(TEST/'test_egg13_preview_host.c')])
    def _run(self,files):
        with tempfile.TemporaryDirectory() as d:
            exe=str(Path(d)/'test')
            cmd=['gcc','-std=c99','-Wall','-Wextra','-Werror',
                 '-fsanitize=undefined','-fno-omit-frame-pointer',*files,'-o',exe]
            subprocess.run(cmd,check=True,capture_output=True,text=True)
            p=subprocess.run([exe],check=True,capture_output=True,text=True)
            self.assertIn('PASS',p.stdout)
if __name__=='__main__':unittest.main()
