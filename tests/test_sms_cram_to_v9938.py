import importlib.util
import pathlib
import unittest

ROOT=pathlib.Path(__file__).resolve().parents[1]
SPEC=importlib.util.spec_from_file_location("convert_sms_cram_to_v9938",ROOT/"tools/extract/convert_sms_cram_to_v9938.py")
MODULE=importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)

class SmsCramToV9938Tests(unittest.TestCase):
    def test_sms_channel_bitfields_and_v9938_packing(self):
        self.assertEqual(MODULE.convert(bytes([0b00111001])+bytes(15)),bytes([0x27,0x05])+bytes(30))
    def test_all_four_levels_map_to_nearest_v9938_levels(self):
        values=bytes((r|(g<<2)|(b<<4)) for g in range(4) for r in range(4) for b in range(1))
        converted=MODULE.convert(values)
        self.assertEqual(len(converted),32)
        self.assertEqual([converted[i]>>4 for i in range(0,32,2)],[0,2,5,7]*4)
        self.assertEqual([converted[i]&7 for i in range(0,32,2)],[0]*16)
        self.assertEqual([converted[i+1] for i in range(0,32,2)],[0,0,0,0,2,2,2,2,5,5,5,5,7,7,7,7])
        blue_values=bytes((b<<4) for b in range(4))+bytes(12)
        blue_palette=MODULE.convert(blue_values)
        self.assertEqual([blue_palette[i]&7 for i in range(0,8,2)],[0,2,5,7])
    def test_pinned_round01_background_palette_asset(self):
        import base64,hashlib
        asset=ROOT/"games/PenguinLand/assets/level01_sms_cram.bin"
        if asset.exists(): source=asset.read_bytes()
        else: source=base64.b64decode((ROOT/"games/PenguinLand/assets/level01_sms_cram.bin.b64").read_text().strip())
        self.assertEqual(len(source),16)
        self.assertEqual(hashlib.sha256(source).hexdigest(),"30db728f6575e9a326f1935e823dd683c7666f45eedcc9399b01315ac9e89acd")
        self.assertEqual(hashlib.sha256(MODULE.convert(source)).hexdigest(),"65f7842334fdff74b556d740a0b140a5e349a4f72758561e877f54eeb100c500")
    def test_rejects_non_16_entry_palette(self):
        with self.assertRaises(ValueError): MODULE.convert(bytes(32))
if __name__=="__main__": unittest.main()
