"""Independent map, simulation, split SAT/raster, deadline and cadence oracle."""
from pathlib import Path
import collections, hashlib, json, statistics
from PIL import Image

p=Path(__file__).parent
atlas=(p/'world.bin').read_bytes()
mapping=(p/'map.bin').read_bytes()
patterns=(p/'patterns.bin').read_bytes()
colors=(p/'colors.bin').read_bytes()
template=(p/'sat.bin').read_bytes()
bitmap=(p/'bitmap.bin').read_bytes()
palette_rb=[0x00,0x00,0x12,0x22,0x13,0x23,0x35,0x17,0x27,0x52,0x72,0x73,0x43,0x64,0x56,0x77]
palette_g=[0,0,1,1,1,2,3,6,7,2,4,6,4,5,6,7]
palette=[v*255//7 for rb,g in zip(palette_rb,palette_g) for v in (rb>>4,g,rb&7)]
def s8(x):return (x+128)%256-128
def s11(x):return (x+1024)%2048-1024

def read(name):
    rows=[]
    for line in (p/'output'/f'{name}.tsv').read_text().splitlines():
        a=line.split('\t');assert len(a)==94,(name,len(a))
        nums=list(map(int,a[2:]))
        m=dict(zip('vb ticks pubs front coarse desired display fine direction key y targetx score beep audio active busy build target victim line height part lastslice submits completes cache cancels holds source builddir edge load'.split(),nums[:33]))
        tail=dict(zip('mode fast lastpub lineirqs overflow holdbusy holdpace holdcache pubtick pubload pubdesired pubtarget puby status r2 r18 r5 psg dirty0 dirty1 dirty2 dirtyx0 dirtyx1 dirtyx2 patchcount patch0 patch1 patches ovtick ovdes ovtarget ovy ovload ovcam ovcoarse ovpage ovx ovpending ovready lineready ovcount ovidx ovoldx ovoldvalid ovfault ovdrops ovstarts ovdones ovfront ovpubs cacheok sourcesok special'.split(),nums[39:]))
        rows.append(dict(event=a[0],time=float(a[1]),**m,tags=nums[33:36],valid=nums[36:39],**tail))
    return rows

def route(n,stress):
    desired,y,target,score,beep,direction=0,104,160,0,0,1
    trace={}
    for t in range(1,n+1):
        left=t<=40 or (not stress and (121<=t<=160 or 1601<=t<=1664))
        right=(41<=t<=400) if stress else (41<=t<=120 or 161<=t<=1600 or 1665<=t<=2240)
        down=101<=t<=116
        up=131<=t<=146
        load=61<=t<=320 if stress else (61<=t<=400 or 541<=t<=900 or 1101<=t<=1600)
        key=255-(128*right+16*left+64*down+32*up+load)
        if t%2==0:
            if right:desired=(desired+1)%2048;direction=1
            if left:desired=(desired-1)%2048;direction=255
        if down:y=min(176,y+1)
        if up:y=max(32,y-1)
        if abs(s11(desired+112-target))<8 and abs(y-104)<8:
            target=(target+64)%2048;score=(score+1)%256;beep=5
        psg=9 if beep else 0
        beep=max(0,beep-1)
        trace[t]=(desired,direction,key,y,target,score,beep,psg,int(load))
    return trace

def sat_ref(r,table):
    sat=bytearray(template[table*128:(table+1)*128])
    fine=s8(r['fine'])
    for i in range(16):sat[4*i+1]=(24 if i<8 else 248)+fine
    coarse=r['coarse']*16
    sat[64:66]=bytes([r['puby']-1,(r['pubdesired']+112-coarse)&255])
    tx=(r['pubtarget']-coarse)&2047
    if tx<256:sat[68:70]=bytes([103,tx])
    elif tx>=2033:sat[72:74]=bytes([103,tx-2048+32])
    for i,y in enumerate((23,43,63,83,123,143,163,183)):
        sat[76+4*i:78+4*i]=bytes([y if r['pubload'] else 220,((r['pubtick']+27*i)&127)+48+fine])
    return bytes(sat)

def max_line_sprites(r):
    # Independent sprite evaluation count (conservative: any x).
    mx=0
    for table in (0,1):
        sat=sat_ref(r,table)
        occupancy=[0]*212
        for i in range(27):
            for dy in range(16):
                yy=(sat[4*i]+1+dy)&255
                if yy<212:occupancy[yy]+=1
        mx=max(mx,max(occupancy[112:] if table else occupancy[:112]))
    return mx

def unpack(packed):return bytes(v for b in packed for v in (b>>4,b&15))
def normal(c):return 0 if c==1 else c
def sprite_pixel(pat,dx,dy):
    return bool(patterns[pat*8+16*(dx//8)+dy]&(128>>(dx%8)))

def raster_from_capture(data,r,split=112):
    assert len(data)==27136+256
    bg=unpack(data[:27136]);fine=s8(r['fine']);actual=bytearray(256*212)
    for y in range(212):
        for x in range(256):
            rx=x+fine
            if 0<=rx<256:actual[y*256+x]=bg[y*256+rx]
    for table in (0,1):
        sat=data[27136+table*128:27136+(table+1)*128]
        for i in reversed(range(27)):
            sy,sx,pat,_=sat[i*4:i*4+4]
            for dy in range(16):
                yy=(sy+1+dy)&255
                if not (0<=yy<212 and (yy>=split)==bool(table)):continue
                color=colors[i*16+dy]
                rx=sx-(32 if color&128 else 0)
                for dx in range(16):
                    xx=rx+dx-fine
                    if 0<=rx+dx<256 and 0<=xx<256 and color&15 and sprite_pixel(pat,dx,dy):
                        actual[yy*256+xx]=color&15
    return bytes(map(normal,actual))

def independent_raster(r,control=False,omit_bitmap=False):
    # Independent world mapping (not the cached view or SAT).
    bg=unpack(atlas);out=bytearray(256*212)
    for y in range(212):
        for x in range(8,248):
            wx=(r['display']+x)&2047
            tile=mapping[wx//16]
            out[y*256+x]=bg[y*256+tile*16+wx%16]
    fine=s8(r['fine']);coarse=r['coarse']*16
    if r['pubload'] and not control and not omit_bitmap:
        rawx=48+2*(r['pubtick']&63)
        for y in range(16):
            for x in range(16):
                xx=rawx+x-fine
                b=bitmap[y*8+x//2]
                c=(b>>4) if x%2==0 else b&15
                if c and 8<=xx<248:out[(64+y)*256+xx]=c
    actors=[]
    if r['pubload']:
        for k,y in enumerate((24,44,64,84,124,144,164,184)):
            actors.append((48+((r['pubtick']+27*k)&127),y,12,[8,9,12,13,14,11,6,5][k]))
    # Lower priority drawn first. The target's EC version preserves clipped left edge.
    tx=s11(r['pubtarget']-coarse)
    if -15<=tx<256:actors.append((tx-fine,104,8,10))
    actors.append((((r['pubdesired']+112-coarse)&255)-fine,r['puby'],4,7))
    for xp,y,pat,color in actors:
        for dy in range(16):
            for dx in range(16):
                if 8<=xp+dx<248 and 0<=y+dy<212 and 0<=xp+dx+fine<256 and sprite_pixel(pat,dx,dy):
                    out[(y+dy)*256+xp+dx]=color
    return bytes(map(normal,out))

def validate(name,n,standard,control=False):
    rows=read(name)
    assert rows[0]['event']=='start' and rows[-1]['event']=='end',name
    ticks=[r for r in rows if r['event']=='tick']
    assert [r['vb'] for r in ticks]==list(range(1,n+1)),name
    sim=route(n,False)
    for r in ticks:
        assert r['ticks']==r['audio']==r['vb']
        assert tuple(r[k] for k in ('desired','direction','key','y','targetx','score','beep','psg','load'))==sim[r['vb']],(name,r,sim[r['vb']])
    hz=1/statistics.mean(b['time']-a['time'] for a,b in zip(ticks,ticks[1:]))
    assert abs(hz-(60 if standard=='ntsc' else 50))<.5,(name,hz)
    ticktime={r['vb']:r['time'] for r in ticks}
    pending=False;current=None;band=None;parts=[];pubs=[];holds=[];times=[];cache_count=0;last=rows[0];tops=[];lines=[];fences=[];maxlag=0;maxsprites=0
    ovstage=None;ovbegin=None;ovdone=None;ovparts=[];ovtimes=[];ov_line_times=[];ov_delays=[];ovpubs=0;patches=0
    seen_tags=set(last['tags'])
    def receipt(r,pg):return r[f'dirty{pg}'],r[f'dirtyx{pg}']
    for r in rows:
        event=r['event']
        assert r['cacheok']==r['sourcesok']==r['special']==1,(name,r)
        assert not any(r[k] for k in ('ovfault','ovdrops','overflow','holdbusy','holdcache')),(name,r)
        assert r['valid'][r['front']]==1 and r['tags'][r['front']]==r['coarse'],(name,r)
        if r['build']:
            assert r['victim']!=r['front'] and (not r['valid'][r['victim']]) and r['valid'][r['source']] and r['source']!=r['victim'],(name,r)
        if event=='admit':
            assert not r['active'] and not r['busy'] and not pending and r['line']==0 and r['build']
            assert r['tags'][r['source']]==(r['target']-(1 if r['builddir']==1 else -1))%128
            assert r['edge']==mapping[(r['target']+(15 if r['builddir']==1 else 0))%128]
            current=(r['victim'],r['target'],r['source'],r['builddir'],r['edge'])
        elif event=='cancel':
            assert not r['busy'] and not r['active'] and not pending and current is not None
            current=None
        elif event=='band':
            assert not pending and not band and current==tuple(r[k] for k in ('victim','target','source','builddir','edge')) and r['busy']==1
            assert 0<r['height']<=(8 if r['ovpending'] else 12 if r['load'] and not control else 10) and r['line']+r['height']<=212
            dirty,x=receipt(r,r['source'])
            expected=[]
            if dirty and r['line']<80 and r['line']+r['height']>64:
                shift=-1 if r['builddir']==1 else 1
                expected=[i+shift for i in [x//16,x//16+1] if 0<=i+shift<16]
            patches+=len(expected)
            band=r;band['expected_patches']=expected;parts=[]
        elif event=='ovstage':
            assert not control and not ovstage and not ovbegin and not ovdone and not r['vb']%2 and r['ovpending']
            d=s11(r['desired']-r['display'])
            assert r['ovcam']==(r['display']+(1 if d>0 else -1 if d<0 else 0))%2048
            assert r['ovcoarse']==((r['ovcam']+8)&2047)//16
            assert r['valid'][r['ovpage']] and r['tags'][r['ovpage']]==r['ovcoarse']
            assert (r['ovtick'],r['ovdes'],r['ovtarget'],r['ovy'],r['ovload'],r['ovx'])==(r['vb'],r['desired'],r['targetx'],r['y'],r['load'],48+2*(r['vb']&63))
            ovstage=r
        elif event=='ovbegin':
            assert ovstage and not ovbegin and not ovdone and not band and not pending and r['busy']==2
            assert r['vb']==ovstage['vb']==lines[-1]['vb']
            assert (r['ovoldvalid'],r['ovoldx'])==receipt(r,r['ovpage'])
            assert r['ovcount']==2*r['ovoldvalid']+r['ovload']
            delay=1000*(r['time']-lines[-1]['time'])
            assert 0<=delay<.5
            ov_delays.append(delay);ovbegin=r;ovparts=[]
        elif event=='submit':
            assert not pending and r['active']==1
            if r['busy']==1:
                assert band and not ovbegin and r['victim']!=r['front']
                assert r['part']==len(parts) and tuple(r[k] for k in ('victim','target','source','builddir','edge','line','height'))==tuple(band[k] for k in ('victim','target','source','builddir','edge','line','height'))
                if r['part']>=2:
                    expected=band['expected_patches']
                    assert r['patchcount']==len(expected) and [r[f'patch{i}'] for i in range(len(expected))]==expected,(name,r,expected)
            else:
                assert r['busy']==2 and ovbegin and r['ovidx']==len(ovparts)
            pending=True
        elif event=='complete':
            assert pending and not(r['status']&1) and r['active']==0
            pending=False
            if r['busy']==1:
                assert band
                parts.append(r['part'])
                if len(parts)==2+len(band['expected_patches']):
                    times.append(1000*(r['time']-band['time']))
                    assert r['vb']==band['vb'],(name,band,r)
                    band=None
            else:
                assert r['busy']==2 and ovbegin
                ovparts.append(r['ovidx'])
        elif event=='ovdone':
            assert ovbegin and not pending and not band and len(ovparts)==ovbegin['ovcount']
            assert r['vb']==ovbegin['vb'] and r['ovready'] and not r['busy'] and not r['status']&65
            assert receipt(r,r['ovpage'])==(r['ovload'],r['ovx'])
            ovtimes.append(1000*(r['time']-ovbegin['time']))
            ov_line_times.append(1000*(r['time']-lines[-1]['time']))
            ovdone=r;ovbegin=None;ovstage=None
        elif event=='cache':
            assert not pending and not band and r['line']==212 and not r['build']
            assert r['valid'][r['victim']]==1 and r['tags'][r['victim']]==r['target'] and not receipt(r,r['victim'])[0]
            cache_count+=1;seen_tags.add(r['target']);current=None
        elif event=='fence':
            assert not(r['status']&1) and r['status']&64 and not r['busy'] and not r['active'],(name,r)
            fences.append(r)
        elif event=='top':
            assert r['status']&64 and r['r5']==231 and 0<=r['vb']-r['pubtick']<=1
            tops.append(r)
        elif event=='pub':
            assert not(r['status']&1) and not r['busy'] and r['r2']==31+32*r['front'] and r['r18']==(r['fine']&15) and r['r5']==231
            assert -8<=s8(r['fine'])<=7 and (r['coarse']*16+s8(r['fine']))%2048==r['display']
            assert r['coarse']==(((r['display']+8)&2047)//16)
            assert r['pubs']==len(pubs)+1 and abs(s11(r['display']-last['display']))<=1
            if r['pubtick']!=r['vb']:
                assert ovdone and r['pubtick']==r['vb']-1==ovdone['ovtick']
                assert (r['front'],r['display'])==(ovdone['ovpage'],ovdone['ovcam'])
                ovpubs+=1;ovdone=None
            else:assert not ovdone
            assert r['ovpubs']==ovpubs
            want=sim[r['pubtick']]
            assert (r['pubdesired'],r['pubtarget'],r['puby'],r['pubload'])==(want[0],want[4],want[3],want[8])
            dirty,x=receipt(r,r['front'])
            assert dirty==int(not control and r['pubload'])
            if dirty:assert x==48+2*(r['pubtick']&63)
            lag=abs(s11(r['desired']-r['display']));maxlag=max(maxlag,lag)
            assert lag<=1
            mx=max_line_sprites(r);assert mx<=8,(name,r,mx);maxsprites=max(mx,maxsprites)
            pubs.append(r);last=r
        elif event=='hold':
            assert r['pubs']==len(pubs) and r['display']==last['display'] and r['r2']==last['r2'] and r['r18']==last['r18']
            assert r['r5']==231 and r['pubtick']==last['pubtick']
            holds.append(r);maxlag=max(maxlag,abs(s11(r['desired']-r['display'])))
        elif event=='line':
            assert r['r5']==239 and not(r['status']&64) and r['pubtick']==last['pubtick']
            lines.append(r)
        assert r['submits']>=r['completes'] and r['submits']-r['completes']<=1
    assert len(pubs)+len(holds)==n and rows[-1]['holds']==len(holds)
    assert rows[-1]['cache']==cache_count
    assert len(fences)==len(tops)==len(pubs)
    assert [r['vb'] for r in lines]==list(range(1,n)),(name,len(lines))
    assert rows[-1]['lineirqs']==n-1
    assert rows[-1]['holdpace']==len(holds)
    assert rows[-1]['patches']==patches
    assert rows[-1]['ovstarts']==rows[-1]['ovdones']==len(ovtimes)==ovpubs
    assert maxlag<=1
    assert not pending and not ovstage and not ovbegin and not ovdone
    bytick={r['vb']:r for r in pubs}
    top_offsets=[1000*(r['time']-ticktime[r['vb']]) for r in tops]
    line_offsets=[1000*(r['time']-ticktime[r['vb']]) for r in lines]
    bottom_offsets=[1000*(r['time']-ticktime[r['vb']]) for r in pubs]
    assert max(top_offsets)<2.5 and max(bottom_offsets)<min(line_offsets)-4,(name,max(top_offsets),max(bottom_offsets),min(line_offsets))
    captures=0;mutations=0;bitmap_controls=0
    for f in sorted((p/'output').glob(name+'-*.bin')):
        suffix=f.stem[len(name)+1:]
        if not suffix.isdigit():continue
        tick=int(suffix);r=bytick[tick]
        data=f.read_bytes();actual=raster_from_capture(data,r);expected=independent_raster(r,control)
        assert actual==expected,(name,tick,sum(a!=b for a,b in zip(actual,expected)))
        if tick==129:
            assert raster_from_capture(data,r,split=180)!=expected
            mutations+=1
            if not control:
                assert r['pubload'] and independent_raster(r,control,True)!=expected
                bitmap_controls+=1
            im=Image.frombytes('P',(256,212),actual);im.putpalette(palette+[0]*(768-len(palette)))
            im.resize((768,636),Image.Resampling.NEAREST).save(p/'output'/f'{name}.png')
        captures+=1
    assert mutations==1 and bitmap_controls==int(not control)
    gaps=[1000*(b['time']-a['time']) for a,b in zip(pubs,pubs[1:])]
    gap_ticks=[(a['vb'],b['vb']) for a,b in zip(pubs,pubs[1:]) if b['vb']-a['vb']>2]
    assert gap_ticks==([] if control else [(60,63),(540,543),(1100,1103)])
    assert max(gaps)<(1 if control else 3)*1000/hz+.5
    wraps=sum(a['desired']==2047 and b['desired']==0 or a['desired']==0 and b['desired']==2047 for a,b in zip(ticks,ticks[1:]))
    coarse_swaps=sum(a['front']!=b['front'] for a,b in zip(pubs,pubs[1:]))
    moves=sum(a['display']!=b['display'] for a,b in zip(pubs,pubs[1:]))
    transitions=[(b['vb'],b['mode']) for a,b in zip(ticks,ticks[1:]) if a['mode']!=b['mode']]
    def phase(lo,hi):
        a=[r for r in pubs if lo<=r['vb']<=hi]
        ds=[b['vb']-a['vb'] for a,b in zip(a,a[1:])]
        return dict(pubs=len(a),gaps=dict(collections.Counter(ds)),fps=round(1/statistics.mean(b['time']-a['time'] for a,b in zip(a,a[1:])),6))
    phases={k:phase(lo,hi) for k,lo,hi in [('light',2,60),('heavy1',100,380),('recovery1',440,520),('heavy2',580,880),('recovery2',940,1080),('heavy3',1140,1580),('recovery3',1640,1800)]}
    for k,item in phases.items():assert set(item['gaps'])==({2} if k.startswith('heavy') and not control else {1}), (name,k,item)
    assert transitions==([] if control else [(62,1),(420,0),(542,1),(920,0),(1102,1),(1636,0)])
    if control:assert len(pubs)==n and not ovtimes and not patches
    else:assert len(pubs)==1162 and len(ovtimes)==604 and patches==148
    result=dict(ticks=n,simulation_hz=round(hz,6),visual_publishes=len(pubs),holds=len(holds),holdbusy=rows[-1]['holdbusy'],holdpace=rows[-1]['holdpace'],holdcache=rows[-1]['holdcache'],camera_moves=moves,coarse_swaps=coarse_swaps,wrap_crossings=wraps,distinct_coarse_tags=len(seen_tags),max_camera_lag_px=maxlag,full_cache_builds=cache_count,cancels=rows[-1]['cancels'],physical_commands=rows[-1]['completes'],ghost_repair_commands=patches,bitmap_transactions=len(ovtimes),bitmap_publish_count=ovpubs,worst_bitmap_ms=round(max(ovtimes,default=0),6),worst_line_to_bitmap_done_ms=round(max(ov_line_times,default=0),6),worst_line_to_bitmap_start_ms=round(max(ov_delays,default=0),6),worst_band_ms=round(max(times),6),mean_band_ms=round(statistics.mean(times),6),worst_presentation_gap_ms=round(max(gaps),6),three_tick_entry_gaps=gap_ticks,top_sat_max_ms=round(max(top_offsets),6),bottom_sat_max_ms=round(max(bottom_offsets),6),line_irq_min_ms=round(min(line_offsets),6),line_irq_max_ms=round(max(line_offsets),6),line_irqs=len(lines),line_overflow=rows[-1]['overflow'],max_sprites_per_line=maxsprites,score=rows[-1]['score'],raster_samples=captures,negative_mask_controls=mutations,negative_bitmap_controls=bitmap_controls,transitions=transitions,phases=phases,rom_sha256=hashlib.sha256((p/'output'/f'{name}.rom').read_bytes()).hexdigest())
    return result

report={}
for name,standard,control in [('mixed-pal','pal',False),('mixed-ntsc','ntsc',False),('control-ntsc','ntsc',True),('mixed-ascii8','ntsc',False)]:
    report[name]=validate(name,1800,standard,control)
    print(name,report[name],flush=True)
def signature(name):
    fields='vb ticks desired direction key y targetx score beep audio psg load'.split()
    return [tuple(r[k] for k in fields) for r in read(name) if r['event']=='tick']
assert signature('mixed-ntsc')==signature('control-ntsc')==signature('mixed-pal')==signature('mixed-ascii8')
report['matched_route']=dict(ticks=1800,identical=True,profiles=4)
bad=read('bad-patch')
violations=[r for r in bad if not r['cacheok']]
assert violations and violations[0]['event']=='cache' and violations[0]['vb']==85
assert violations[0]['sourcesok']==violations[0]['special']==1
report['bad-patch']=dict(first_failure_event='cache',first_failure_tick=85,cache_violations=len(violations))
rom=(p/'output/mixed-ascii8.rom').read_bytes()
assert len(rom)==65536 and rom[32768:33024]==mapping+bitmap
assert (p/'output/mixed-ascii8-bank.tsv').read_text()=='bank4\t1\n'
report['ascii8_bootstrap']=dict(rom_bytes=len(rom),bank=4,verified_bytes=256)
(p/'results.json').write_text(json.dumps(report,indent=2)+'\n')
print('PASS: independent simulation and map, cache/overlay pixel oracles, ghost repairs, split SAT/raster, deadline, adaptive cadence, ASCII8 bank bootstrap, negative controls.')
