#!/usr/bin/env python3
"""Find the first observable divergent milestone in two gameplay JSON traces.

Records are JSON objects or JSONL records. A trace contains either an `events`
array or one event per line. Correlation uses event order/key and optional
input anchor; SMS and MSX gameplay tick values are NOT assumed equivalent.
"""
import argparse
import json
from pathlib import Path

KEYS=('event','actor_id','actor_state','terrain_class','world_x','world_y')

def load(path):
    content=Path(path).read_text(encoding='utf8')
    try:
        obj=json.loads(content)
        if isinstance(obj,dict):return obj.get('events',[obj])
        if isinstance(obj,list):return obj
    except json.JSONDecodeError:pass
    return [json.loads(line) for line in content.splitlines() if line.strip()]

def comparable(ev):
    return {k:ev[k] for k in KEYS if k in ev and ev[k] is not None}

def compare(a,b,context=3,sync_event=None):
    # Anchor on the first common named event; clocks are never equated.
    aligned={'sms_offset':0,'msx_offset':0,'sync_event':sync_event}
    if sync_event is not None:
        ia=next((i for i,e in enumerate(a) if e.get('event')==sync_event),None)
        ib=next((i for i,e in enumerate(b) if e.get('event')==sync_event),None)
        if ia is None or ib is None:
            return {'first_divergence':0,'reason':'missing_sync_event',
                    'sync_event':sync_event,'sms_found':ia is not None,
                    'msx_found':ib is not None}
        a,b=a[ia:],b[ib:]
        aligned.update(sms_offset=ia,msx_offset=ib)
    if not a or not b:return {**aligned,'first_divergence':0,'reason':'missing events'}
    for i in range(max(len(a),len(b))):
        if i>=len(a) or i>=len(b):
            return {**aligned,'first_divergence':i,'reason':'length',
                    'sms':a[max(0,i-context):i+1],
                    'msx':b[max(0,i-context):i+1]}
        left,right=comparable(a[i]),comparable(b[i])
        common=left.keys()&right.keys()
        different={k:[left[k],right[k]] for k in sorted(common)
                   if left[k]!=right[k]}
        if different:
            return {**aligned,'first_divergence':i,'reason':'fields',
                    'difference':different,
                    'sms':a[max(0,i-context):i+1],
                    'msx':b[max(0,i-context):i+1]}
    return {**aligned,'first_divergence':None,'compared_events':len(a)}

def main():
    p=argparse.ArgumentParser();p.add_argument('sms');p.add_argument('msx')
    p.add_argument('--context',type=int,default=3)
    p.add_argument('--sync-event',default='H24_BUTTON2_ACCEPT')
    args=p.parse_args()
    res=compare(load(args.sms),load(args.msx),args.context,args.sync_event)
    print(json.dumps(res,indent=2,ensure_ascii=False))
    raise SystemExit(1 if res['first_divergence'] is not None else 0)

if __name__=='__main__':main()