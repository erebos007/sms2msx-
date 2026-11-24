#!/usr/bin/env python3
import importlib.util
import json
import unittest
from pathlib import Path
ROOT=Path(__file__).parents[1]
spec=importlib.util.spec_from_file_location('comp',ROOT/'tools/mapper/compare_sms_msx_h23_h28.py')
comp=importlib.util.module_from_spec(spec);spec.loader.exec_module(comp)
SMS=ROOT/'tests/fixtures/sms_h23_h24_h28_sparse_reference.jsonl'
MSX=ROOT/'tests/fixtures/hbf1-ascii8-action-pr48.json'
class ContractTest(unittest.TestCase):
 def test_reference_nine_rows(self):
  self.assertEqual(len(SMS.read_text().splitlines()),9)
  self.assertEqual(len(comp.sms_milestones(SMS)),9)
 def test_legacy_trace_has_no_fake_committed_class(self):
  from importlib.util import spec_from_file_location,module_from_spec
  spec=spec_from_file_location('decoder',ROOT/'tools/mapper/decode_playable_trace.py')
  decoder=module_from_spec(spec);spec.loader.exec_module(decoder)
  data=json.loads(MSX.read_text())
  result=comp.compare(comp.sms_milestones(SMS),comp.msx_milestones(data))
  self.assertEqual(result['status'],'incomplete_capture_or_unimplemented')
  self.assertEqual(result['first_unmatched_sms']['key'],'EGG:13->12')
  self.assertEqual(len(result['matched']),8)
  self.assertEqual(len(result['unverified']),7) # H23 V1 classes inferred only
 def test_real_h28_transition_probes(self):
  from importlib.util import spec_from_file_location,module_from_spec
  spec=spec_from_file_location('decoder',ROOT/'tools/mapper/decode_playable_trace.py')
  decoder=module_from_spec(spec);spec.loader.exec_module(decoder)
  snap=bytes.fromhex((ROOT/'tests/fixtures/pr48-hbf1-ascii8-action.snapshot.hex').read_text().strip())
  ring=bytes.fromhex((ROOT/'tests/fixtures/pr48-hbf1-ascii8-action.events.hex').read_text().strip())
  d=decoder.decode(snap,ring)
  h=[v for v in d['events'] if v['event']=='H28_EGG_STATE' and v['to']==19][0]
  self.assertEqual([(p['world_x'],p['world_y'],p['terrain_class']) for p in h['terrain_probes']],
                   [(98,80,0),(108,80,0)])
 def test_real_raw_v1_trace_matches_h28_but_h23_unverified(self):
  from importlib.util import spec_from_file_location,module_from_spec
  spec=spec_from_file_location('decoder',ROOT/'tools/mapper/decode_playable_trace.py')
  dec=module_from_spec(spec);spec.loader.exec_module(dec)
  d=dec.decode(bytes.fromhex((ROOT/'tests/fixtures/pr48-hbf1-ascii8-action.snapshot.hex').read_text().strip()),
               bytes.fromhex((ROOT/'tests/fixtures/pr48-hbf1-ascii8-action.events.hex').read_text().strip()))
  r=comp.compare(comp.sms_milestones(SMS),comp.msx_milestones(d))
  self.assertEqual(r['status'],'incomplete_capture_or_unimplemented')
  self.assertEqual(len(r['matched']),8)
  self.assertEqual(len(r['unverified']),6) # H28 probes now proven at event tick
 def test_h23_committed_class_divergence(self):
  sms=comp.sms_milestones(SMS)
  d=json.loads(MSX.read_text())
  entries=comp.msx_milestones(d)
  for entry in entries:
   if entry['key']=='H23:1':
    entry['source']['committed_class']=0x20
  r=comp.compare(sms,entries)
  self.assertEqual(r['status'],'class_divergence')
  self.assertEqual(r['first_divergent']['msx_committed_class'],0x20)
 def test_control_trace_without_anchor(self):
  self.assertEqual(comp.compare(comp.sms_milestones(SMS),[])['status'],'missing_anchor')
 def test_first_divergence(self):
  sms=comp.sms_milestones(SMS)
  d=json.loads(MSX.read_text())
  events=comp.msx_milestones(d)
  events[2]['key']='H23:9'
  r=comp.compare(sms,events)
  self.assertEqual(r['status'],'event_divergence')
  self.assertEqual(r['last_common']['key'],'H23:1')
if __name__=='__main__':unittest.main()