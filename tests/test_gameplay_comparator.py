#!/usr/bin/env python3
import importlib.util
from pathlib import Path
import unittest
p=Path(__file__).with_name('compare_gameplay_events.py')
spec=importlib.util.spec_from_file_location('cmp',p)
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
class ComparatorTest(unittest.TestCase):
 def test_independent_ticks(self):
  a=[{'event':'H24','tick':2810},{'event':'H23','tick':2811,'terrain_class':0x60}]
  b=[{'event':'H24','tick':22},{'event':'H23','tick':25,'terrain_class':0x60}]
  self.assertIsNone(m.compare(a,b)['first_divergence'])
 def test_first_divergence(self):
  a=[{'event':'H24'},{'event':'H23','terrain_class':0x60},{'event':'H28','actor_state':0x13}]
  b=[{'event':'H24'},{'event':'H23','terrain_class':0x60},{'event':'H28','actor_state':0x12}]
  r=m.compare(a,b);self.assertEqual(r['first_divergence'],2)
  self.assertEqual(r['difference']['actor_state'],[0x13,0x12])
 def test_anchor_ignores_different_pre_roll(self):
  a=[{'event':'BOOT'},{'event':'H24_BUTTON2_ACCEPT','tick':200},{'event':'H28','actor_state':19}]
  b=[{'event':'WAIT'},{'event':'WAIT'},{'event':'H24_BUTTON2_ACCEPT','tick':50},
     {'event':'H28','actor_state':19}]
  r=m.compare(a,b,sync_event='H24_BUTTON2_ACCEPT')
  self.assertIsNone(r['first_divergence'])
  self.assertEqual((r['sms_offset'],r['msx_offset']),(1,2))
 def test_missing_event(self):
  self.assertEqual(m.compare([{'event':'H24'}],[])['reason'],'missing events')
if __name__=='__main__':unittest.main()