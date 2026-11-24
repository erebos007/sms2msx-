#!/usr/bin/env python3
"""Compare B's nine sparse SMS milestones to actual PR48/PR49 MSX event JSON.

Event-order alignment only. A missing feature beyond the captured/implemented
MSX scope is reported as unverified, not a proven divergence in gameplay time.
"""
import argparse
import json
from pathlib import Path


def sms_milestones(jsonl):
    rows = [json.loads(s) for s in Path(jsonl).read_text(encoding='utf8').splitlines() if s.strip()]
    out = []
    for row in rows:
        frame = row['frame']
        for ev in row['event']:
            kind = ev['type']
            if kind == 'action_accept':
                out.append(dict(key='H24', frame=frame))
            elif kind.startswith('terrain_mutation_phase'):
                phase = int(kind.split('phase')[1][0])
                out.append(dict(key=f'H23:{phase}', frame=frame,
                                terrain_class=row['terrain_probes'][0]['terrain_class']))
                if phase == 5:
                    egg = next(a for a in row['actors'] if a['actor_type']=='egg')
                    out.append(dict(key='H28:12->13', frame=frame,
                                    actor_state=egg['actor_state']))
            elif kind == 'egg_return12':
                out.append(dict(key='EGG:13->12', frame=frame))
    return out


def msx_milestones(data):
    out = []
    for ev in data['events']:
        typ = ev['event']
        if typ == 'H24_BUTTON2_ACCEPT':
            out.append(dict(key='H24', tick=ev['tick'], source=ev))
        elif typ == 'H23_WORLD_MUTATION':
            out.append(dict(key=f"H23:{ev['to']}", tick=ev['tick'], source=ev))
        elif typ == 'H28_EGG_STATE' and ev['from'] == 18 and ev['to'] == 19:
            out.append(dict(key='H28:12->13', tick=ev['tick'], source=ev))
        elif typ == 'H28_EGG_STATE' and ev['from'] == 19 and ev['to'] == 18:
            out.append(dict(key='EGG:13->12', tick=ev['tick'], source=ev))
    return out


def compare(sms, msx):
    src = [i for i,v in enumerate(msx) if v['key']=='H24']
    if not src:
        return {'status':'missing_anchor','first_divergent':{'key':'H24'},'last_common':None}
    msx = msx[src[0]:]
    matched = []
    unverified = []
    for i, s in enumerate(sms):
        if i >= len(msx):
            return {'status':'incomplete_capture_or_unimplemented','last_common':matched[-1] if matched else None,
                    'first_unmatched_sms':s, 'matched':matched, 'unverified':unverified,
                    'first_divergent':None}
        m = msx[i]
        if s['key'] != m['key']:
            return {'status':'event_divergence','last_common':matched[-1] if matched else None,
                    'first_divergent':{'sms':s,'msx':{'key':m['key'],'tick':m['tick']}},
                    'matched':matched,'unverified':unverified}
        if s['key'].startswith('H23:'):
            cls = m['source'].get('committed_class')
            if cls is None:
                unverified.append({'key':s['key'],'reason':'no measured post-commit WORLD class (v1)'})
            elif cls != s['terrain_class']:
                return {'status':'class_divergence','last_common':matched[-1] if matched else None,
                        'first_divergent':{'key':s['key'],'sms_class':s['terrain_class'],
                                           'msx_committed_class':cls,'sms_frame':s['frame'],
                                           'msx_tick':m['tick']},'matched':matched}
        if s['key']=='H28:12->13':
            probes = m['source'].get('terrain_probes',[])
            if len(probes)!=2:
                unverified.append({'key':s['key'],'reason':'no event-epoch left/right probes'})
            else:
                for probe, x in zip(probes,(98,108)):
                    if probe.get('world_x')!=x or probe.get('world_y')!=80 or probe.get('terrain_class')!=0:
                        return {'status':'h28_probe_divergence','last_common':matched[-1] if matched else None,
                                'first_divergent':{'probe':probe,'expected':{'world_x':x,'world_y':80,
                                                                            'terrain_class':0}},
                                'matched':matched}
        matched.append({'key':s['key'],'sms_frame':s['frame'],'msx_tick':m['tick']})
    return {'status':'matched_milestones','last_common':matched[-1] if matched else None,
            'first_divergent':None,'matched':matched,'unverified':unverified}


def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('sms_jsonl');ap.add_argument('msx_json')
    a=ap.parse_args()
    result=compare(sms_milestones(a.sms_jsonl),msx_milestones(json.loads(Path(a.msx_json).read_text())))
    print(json.dumps(result,indent=2,ensure_ascii=False))
    return 1 if result['first_divergent'] is not None else 0

if __name__=='__main__':raise SystemExit(main())