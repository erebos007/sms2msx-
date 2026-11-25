#!/usr/bin/env python3
"""Host invariants for optional RAM tracer and bounded preview egg physics.

Mock ONLY the source H28 decision: this is a boundary/encoding test, not a
claim that the original SMS actor-state transition is reproduced by the mock.
"""
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
GAME=ROOT/'games/PenguinLand/runtime'
TEST=ROOT/'tests/fixtures/playable_trace_egg_host.c'

class PlayableTraceEggTest(unittest.TestCase):
    @unittest.skipUnless(shutil.which('gcc'),'gcc unavailable')
    def test_native_invariants(self):
        with tempfile.TemporaryDirectory() as tmp:
            exe=Path(tmp)/'test'
            cmd=['gcc','-std=c99','-Wall','-Wextra','-Werror',
                 '-fsanitize=undefined','-fno-omit-frame-pointer',
                 '-I'+str(ROOT/'tests/stubs'),'-I'+str(GAME),str(GAME/'bg_anim.c'),
                 str(GAME/'egg_preview.c'),
                 str(GAME/'playable_trace.c'),str(TEST),'-o',str(exe)]
            subprocess.run(cmd,check=True,capture_output=True,text=True)
            r=subprocess.run([str(exe)],check=True,capture_output=True,text=True)
            self.assertIn('PASS:',r.stdout)

if __name__=='__main__':unittest.main()
