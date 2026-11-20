import importlib.util
import unittest
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
SPEC=importlib.util.spec_from_file_location("screen4_packer",ROOT/"tools/extract/pack_level01_screen4_g3.py")
mod=importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(mod)

class Screen4G3SpriteLayoutTests(unittest.TestCase):
    def test_pattern_register_encoding_for_a000(self):
        self.assertEqual((0xA000>>11)&0x3f,0x14)
        self.assertNotEqual((0xA000>>11)&0x3f,0x17)
    def test_sprite_attribute_and_color_table_addresses(self):
        sat=0xAA00; r5=(sat>>7)&0xff; r11=(sat>>15)&0x03
        self.assertEqual(r5,0x54); self.assertEqual(r11,0x01); self.assertEqual(sat-512,0xA800)
    def test_probe_uses_correct_pattern_register(self):
        source=(ROOT/"tests/vdp/screen4_g3_sprite_mode2_probe.c").read_text()
        self.assertIn("sms2msx_vdp_write_register(6,0x14)",source.replace(" ",""))
    def test_sprite_tables_do_not_overlap_fourth_g3_section(self):
        g3=(0x3800,0x4000); pattern=(0xA000,0xA800); color=(0xA800,0xAA00); sat=(0xAA00,0xAA80)
        self.assertLess(g3[1],pattern[0]); self.assertLessEqual(pattern[1],color[0]); self.assertLessEqual(color[1],sat[0])
if __name__=="__main__": unittest.main()
