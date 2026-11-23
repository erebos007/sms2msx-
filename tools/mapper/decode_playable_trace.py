#!/usr/bin/env python3
"""Decode PR46 opt-in RAM snapshot and 16-record event ring to stable JSON.

Input is hex read out of openMSX at the linker-map addresses of
_pl_trace_snapshot and _pl_trace_events. No ROM/Bios/private RAM is distributed.
"""
import argparse
import json
from pathlib import Path

EVENTS={1:'H24_BUTTON2_ACCEPT',2:'H23_WORLD_MUTATION',
        3:'H28_EGG_STATE',4:'EGG_WORLD_CONTACT_PREVIEW'}

def u16(data,offset):return data[offset] | (data[offset+1]<<8)
def s16(data,offset):
    v=u16(data,offset);return v-65536 if v&32768 else v
def s32(data,offset):
    v=sum(data[offset+i]<<(8*i) for i in range(4))
    return v-4294967296 if v&2147483648 else v

def decode(snap,ring):
    if len(snap)!=64 or len(ring)!=192 or snap[0]!=0xa7 or snap[1] not in (1,2) or snap[2]&1:
        raise ValueError('snapshot incomplete or version mismatch')
    head=snap[51];
    if head>=16:raise ValueError('corrupt trace event head')
    version=snap[1]
    events=[]
    for i in list(range(head,16))+list(range(0,head)):
        o=i*12;e=ring[o:o+12]
        if e[11]!=0xa7 or e[2] not in EVENTS:continue
        event={'tick':u16(e,0),'event':EVENTS[e[2]],
               'actor_id':e[3],'from':e[4],'actor_state':e[5] if e[2]==3 else None,
               'to':e[5],'terrain_class':e[6] if e[6]!=0xff else None,
               'world_x':e[7],'world_y':u16(e,8),'aux':e[10]}
        event['sample_phase']='after_gameplay'
        event['frame']=None    # no proven SMS/openMSX common frame origin
        event['service_index']=None # H23 timer phase is not a service count
        if e[2] in (1,2):
            # The C event stores tile coordinates, NOT pixel coordinates.
            event['tile_x'],event['tile_y']=e[7],u16(e,8)
            event['world_x'],event['world_y']=e[7]*8,u16(e,8)*8
        if e[2]==2:
            expected=0x00 if e[5]>=5 else 0x60
            event['phase']=e[5]
            event['expected_class']=expected
            event['committed_class']=event['terrain_class'] if version>=2 else None
            event['observed_probe_class']=None
            event['terrain_class']=event['committed_class']
            event['class_provenance']='observed_msx2' if event['committed_class'] is not None else 'unavailable'
            event['mutation_status']=e[10]
        elif e[2]==3:
            # An H28 state transition is emitted in the same gameplay tick
            # that consumed two WORLD queries. The left class lives in e[6],
            # the right class in e[10]. The event x is egg X integer and y
            # is WORLD Y at transition; do not use the terminal foot probes.
            x,y=e[7],u16(e,8)
            event['terrain_probes']=[
              {'terrain_probe_id':'egg-left','world_x':max(0,x-5),
               'world_y':y,'terrain_class':None if e[6]==255 else e[6],
               'class_mask':0xf0,'provenance':'observed_msx2' if e[6]!=255 else 'unavailable'},
              {'terrain_probe_id':'egg-right','world_x':min(255,x+5),
               'world_y':y,'terrain_class':None if e[10]==255 else e[10],
               'class_mask':0xf0,'provenance':'observed_msx2' if e[10]!=255 else 'unavailable'}]
            event['causal_status']='pending'
            event['provenance']='observed_msx2'
        elif e[2]==4:
            event['causal_status']='pending'
            event['implementation_status']='provisional_msx'
            event['provenance']='observed_msx2'
        events.append(event)
    return {'schema':'sms2msx-gameplay-v2' if version==2 else 'sms2msx-gameplay-v1',
            'sample_phase':'after_gameplay',
            'frame':None, 'service_index':None,
            'sync':'PR46 natural LEFT/SPACE/CTRL, X=126 contact',
            'tick_units':'MSX gameplay_step calls; not equivalent to SMS frame',
            'snapshot':{
                'tick':u16(snap,3),
                'input':{'stick':snap[5],'button1':snap[6],'button2':snap[7]},
                'scroll_px':u16(snap,8),'event_bits':snap[10],
                'actor_player':{'actor_id':snap[16],'actor_type':'provisional_penguin',
                    'actor_state':None,'x_fp':s32(snap,19),'y_fp':s32(snap,23),
                    'vx_fp':s16(snap,27),'vy_fp':s16(snap,29),
                    'world_x':s16(snap,31),'world_y':s16(snap,33)},
                'actor_egg':{'actor_id':snap[35],'actor_type':'egg',
                    'actor_state':snap[37],'x_fp':u16(snap,38),
                    'y_fp':None,'vx_fp':None,'vy_fp':None,
                    'world_x':u16(snap,38)>>8,'world_y':u16(snap,40),
                    'grounded_preview':bool(snap[15]),
                    'terrain_probes':[{'probe':'H28_left_or_state13_foot',
                                       'x':snap[46], 'world_y':u16(snap,47),
                                       'terrain_class':snap[44] if snap[44]!=255 else None},
                                      {'probe':'H28_right_or_state13_foot',
                                       'x':min(255,(u16(snap,38)>>8)+5),'world_y':u16(snap,47),
                                       'terrain_class':snap[45] if snap[45]!=255 else None}]},
                'h24_accepted':snap[11],'h23_phases':snap[12],
                'h24_last_action':snap[49],'h23_last_status':snap[50]},
            'events':events}

def main():
    p=argparse.ArgumentParser();p.add_argument('snapshot_hex');p.add_argument('events_hex');p.add_argument('output');args=p.parse_args()
    result=decode(bytes.fromhex(Path(args.snapshot_hex).read_text().strip()),
                  bytes.fromhex(Path(args.events_hex).read_text().strip()))
    Path(args.output).write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
    print(f"decoded {len(result['events'])} gameplay events")
if __name__=='__main__':main()