import importlib.util
import unittest
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
SPEC=importlib.util.spec_from_file_location("screen4_packer",ROOT/"tools/extract/pack_level01_screen4_g3.py")
mod=importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(mod)

class Screen4G3PackerTests(unittest.TestCase):
    def test_output_geometry_and_three_sections(self):
        patterns=bytes(90*32); tilemap=b"".join((i%90).to_bytes(2,"little") for i in range(32*110))
        p,c,n,report=mod.convert(patterns,tilemap)
        self.assertEqual(len(p),3*90*8); self.assertEqual(len(c),3*90*8); self.assertEqual(len(n),32*24)
        self.assertEqual(p[:720],p[720:1440]); self.assertEqual(c[:720],c[720:1440]); self.assertEqual(report["lossy_pixels"],0)
    def test_two_colour_row_is_exact(self):
        patterns=bytearray(90*32); patterns[0:4]=bytes([0x22,0x22,0x77,0x77]); tilemap=bytes(7040)
        p,c,_,report=mod.convert(bytes(patterns),tilemap)
        self.assertEqual(p[0],0x0f); self.assertEqual(c[0],0x72); self.assertEqual(report["lossy_pixels"],0)
    def test_more_than_two_colours_reports_loss(self):
        patterns=bytearray(90*32); patterns[:4]=bytes([0x12,0x34,0x56,0x78]); tilemap=bytes(7040)
        _,_,_,report=mod.convert(bytes(patterns),tilemap)
        self.assertEqual(report["lossy_pixels"],6); self.assertGreater(report["rows_with_more_than_two_colors"],0)
    def test_builds_full_32_row_virtual_name_table(self):
        tilemap=bytearray(7040)
        for y in range(32):
            for x in range(32):
                value=(y*32+x)%90
                if y==31 and x==7: value|=0x1000
                i=(y*32+x)*2; tilemap[i:i+2]=value.to_bytes(2,"little")
        pnt,metadata=mod.build_pnt32(bytes(tilemap))
        self.assertEqual(len(pnt),1024); self.assertEqual(pnt[31*32+7],(31*32+7)%90); self.assertEqual(metadata,1)
    def test_builds_full_110_row_world_pnt(self):
        tilemap=b"".join(((i%90)|(0x1000 if i==3500 else 0)).to_bytes(2,"little") for i in range(32*110))
        pnt=mod.build_pnt_world(tilemap)
        self.assertEqual(len(pnt),32*110); self.assertEqual(pnt[109*32+31],(109*32+31)%90); self.assertEqual(pnt[3500],3500%90)
    def test_streaming_updates_only_the_row_outside_viewport(self):
        tilemap=b"".join((i%90).to_bytes(2,"little") for i in range(32*110)); world=mod.build_pnt_world(tilemap)
        ring=bytearray(world[:32*32])
        for scroll_row in range(1,87):
            slot,row=mod.pnt_ring_row_update(world,scroll_row); ring[slot*32:(slot+1)*32]=row
        expected=bytearray(32*32)
        for world_row in range(86,118):
            row=world[world_row*32:(world_row+1)*32] if world_row<110 else bytes(32)
            expected[(world_row&31)*32:((world_row&31)+1)*32]=row
        self.assertEqual(bytes(ring),bytes(expected))
    def test_rejects_pattern_out_of_range(self):
        patterns=bytes(90*32); tilemap=bytearray(7040); tilemap[0:2]=(90).to_bytes(2,"little")
        with self.assertRaises(ValueError): mod.convert(patterns,bytes(tilemap))
if __name__=="__main__": unittest.main()
