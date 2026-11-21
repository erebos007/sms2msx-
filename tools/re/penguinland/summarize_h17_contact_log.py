#!/usr/bin/env python3
"""Summarize a private Gearsystem MCP contact log without original ROM bytes."""
import argparse
import hashlib
import json
from pathlib import Path

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('log',type=Path,help='Original local stdout log containing SNAP JSON lines')
    parser.add_argument('--output',type=Path,required=True)
    args=parser.parse_args()
    observations=[]
    for line in args.log.read_text().splitlines():
        if not line.startswith('SNAP '):
            continue
        try:
            observations.append(json.loads(line[5:]))
        except json.JSONDecodeError:
            pass  # Last interrupted line may be incomplete; retain earlier records.
    assert observations, 'No complete MCP snapshots'
    pulses=[o for o in observations if o.get('label','').startswith('press_')]
    output={'source_log_sha256':hashlib.sha256(args.log.read_bytes()).hexdigest(),
            'snapshot_count':len(observations),
            'pulses':[{'frame':o['frame'],'state':o['player']['state'],
                       'x':o['player']['x'],'y':o['player']['y'],
                       'c29c':o['c29c'],'c29d':o['c29d'],'c19c':o['c19c']}
                      for o in pulses],
            'observed_90_or_b0_counter':any(o['c29c'] or o['c29d'] for o in pulses),
            'limitation':'Does not prove absence between samples. Dynamic 90/B0 VRAM contact unvalidated.'}
    args.output.write_text(json.dumps(output,indent=2)+'\n')
    print(json.dumps({'snapshots':len(observations),'pulses':len(pulses),
                      'overlay_counter_seen':output['observed_90_or_b0_counter']},indent=2))
if __name__=='__main__':
    main()
