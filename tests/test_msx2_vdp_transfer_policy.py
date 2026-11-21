"""Verify opt-in Z80 VRAM transfer dispatch without target-toolchain dependency."""
from pathlib import Path
import shutil
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[1]
PROBE = '''#include "src/backend/msx2/vdp_transfer_policy.h"
void dispatch(unsigned long a, const unsigned char *p) {
 sms2msx_vdp_upload_fixed8_prepared(a,p);
}
'''

class VdpTransferPolicyTest(unittest.TestCase):
    def preprocess(self, strategy=None):
        cc = shutil.which('gcc')
        if not cc:
            self.skipTest('GCC unavailable')
        args=[cc,'-E','-P','-x','c','-I',str(ROOT)]
        if strategy is not None:
            args.append('-DSMS2MSX_VDP_TRANSFER8_STRATEGY='+str(strategy))
        args.append('-')
        return subprocess.run(args,input=PROBE,text=True,capture_output=True)

    def test_default_retains_otir(self):
        result=self.preprocess()
        self.assertEqual(result.returncode,0,result.stderr)
        self.assertIn('sms2msx_vdp_upload_ram_prepared((a),(p),8)',result.stdout)

    def test_opt_in_outi8_only(self):
        result=self.preprocess(1)
        self.assertEqual(result.returncode,0,result.stderr)
        self.assertIn('sms2msx_vdp_upload8_ram_prepared((a),(p))',result.stdout)
        self.assertNotIn('sms2msx_vdp_upload_ram_prepared((a),(p),8)',result.stdout)

    def test_unsupported_policy_is_build_error(self):
        result=self.preprocess(2)
        self.assertNotEqual(result.returncode,0)
        self.assertIn('Unsupported SMS2MSX_VDP_TRANSFER8_STRATEGY',result.stderr)

if __name__=='__main__':
    unittest.main()
