#!/usr/bin/env python3
import importlib.util
from pathlib import Path
import unittest
SOURCE=Path(__file__).resolve().parents[1]/'tools/mapper/decode_playable_trace.py'
spec=importlib.util.spec_from_file_location('playable_decode',SOURCE)
mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)

class DecodeTraceTests(unittest.TestCase):
 def test_event_and_snapshot(self):
  s=bytearray(64);r=bytearray(192)
  s[0:3]=bytes([0xa7,1,2]);s[3:5]=bytes([25,0]);s[16]=1;s[17]=1
  s[31]=126;s[35]=2;s[36]=2;s[37]=0x13;s[38:40]=bytes([64,103]);s[40]=103
  s[51]=1
  r[0:12]=bytes([25,0,3,2,0x12,0x13,0,103,103,0,0,0xa7])
  result=mod.decode(s,r)
  self.assertEqual(result['events'][0]['event'],'H28_EGG_STATE')
  self.assertEqual(result['snapshot']['actor_egg']['y_fp'],None)
  self.assertEqual(result['snapshot']['actor_egg']['x_fp'],0x6740)
  self.assertEqual(result['snapshot']['actor_player']['world_x'],126)
 def test_torn_read(self):
  s=bytearray(64);s[0:3]=bytes([0xa7,1,1])
  with self.assertRaises(ValueError):mod.decode(s,bytearray(192))
if __name__=='__main__':unittest.main()