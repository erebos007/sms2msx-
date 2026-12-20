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
palette_rb=[0x00,0x00,0x12,0x22,0x13,0x23,0x35,0x17,0x27,0x52,0x72,0x73,0x43,0x64,0x56,0x77]
palette_g=[0,0,1,1,1,2,3,6,7,2,4,6,4,5,6,7]
palette=[v*255//7 for rb,g in zip(palette_rb,palette_g) for v in (rb>>4,g,rb&7)]
def s8(x):return (x+128)%256-128
def s11(x):return (x+1024)%2048-1024

def read(name):
    rows=[]
    for line in (p/'output'/f'{name}.tsv').read_text().splitlines():
        a=line.split('\t');assert len(a)==62,(name,len(a))
        nums=list(map(int,a[2:]))
        m=dict(zip('vb ticks pubs front coarse desired display fine direction key y targetx score beep audio active busy build target victim line height part lastslice submits completes cache cancels holds source builddir edge load'.split(),nums[:33]))
        tail=dict(zip('mode fast lastpub lineirqs overflow holdbusy holdpace holdcache pubtick pubload pubdesired pubtarget puby status r2 r18 r5 psg cacheok sourcesok special'.split(),nums[39:]))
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

def independent_raster(r):
    # Independent world mapping (not the cached view or SAT).
    bg=unpack(atlas);out=bytearray(256*212)
    for y in range(212):
        for x in range(8,248):
            wx=(r['display']+x)&2047
            tile=mapping[wx//16]
            out[y*256+x]=bg[y*256+tile*16+wx%16]
    fine=s8(r['fine']);coarse=r['coarse']*16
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

def validate(name,n,standard,stress=False,route_stress=False,rom=None):
    rows=read(name)
    assert rows[0]['event']=='start' and rows[-1]['event']=='end',name
    ticks=[r for r in rows if r['event']=='tick']
    assert [r['vb'] for r in ticks]==list(range(1,n+1)),name
    sim=route(n,stress or route_stress)
    for r in ticks:
        assert r['ticks']==r['audio']==r['vb']
        assert tuple(r[k] for k in ('desired','direction','key','y','targetx','score','beep','psg','load'))==sim[r['vb']],(name,r,sim[r['vb']])
    hz=1/statistics.mean(b['time']-a['time'] for a,b in zip(ticks,ticks[1:]))
    assert abs(hz-(60 if standard=='ntsc' else 50))<.5,(name,hz)
    ticktime={r['vb']:r['time'] for r in ticks}
    pending=False;current=None;band=None;parts=[];pubs=[];holds=[];times=[];cache_count=0;last=rows[0];tops=[];lines=[];fences=[];maxlag=0;maxsprites=0
    seen_tags=set(last['tags'])
    for r in rows:
        event=r['event']
        assert r['cacheok']==r['sourcesok']==r['special']==1,(name,r)
        assert r['valid'][r['front']]==1 and r['tags'][r['front']]==r['coarse'],(name,r)
        assert r['overflow']==0,(name,r)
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
            assert 0<r['height']<=(24 if stress and r['load'] else 10) and r['line']+r['height']<=212
            band=r;parts=[]
        elif event=='submit':
            assert band and not pending and r['busy']==r['active']==1 and r['victim']!=r['front']
            assert r['part']==len(parts) and tuple(r[k] for k in ('victim','target','source','builddir','edge','line','height'))==tuple(band[k] for k in ('victim','target','source','builddir','edge','line','height'))
            pending=True
        elif event=='complete':
            assert pending and band and not(r['status']&1) and r['active']==0
            pending=False;parts.append(r['part'])
            if len(parts)==2:
                times.append(1000*(r['time']-band['time']))
                assert stress or r['vb']==band['vb'],(name,band,r)
                band=None
        elif event=='cache':
            assert not pending and not band and r['line']==212 and not r['build']
            assert r['valid'][r['victim']]==1 and r['tags'][r['victim']]==r['target']
            cache_count+=1;seen_tags.add(r['target']);current=None
        elif event=='fence':
            assert not(r['status']&1) and r['status']&64 and not r['busy'] and not r['active'],(name,r)
            fences.append(r)
        elif event=='top':
            # Active table complete before vertical retrace ends; second table inactive.
            assert r['status']&64 and r['r5']==231 and r['vb']==r['pubtick']
            tops.append(r)
        elif event=='pub':
            assert not(r['status']&1) and not r['busy'] and r['r2']==31+32*r['front'] and r['r18']==(r['fine']&15) and r['r5']==231
            assert -8<=s8(r['fine'])<=7 and (r['coarse']*16+s8(r['fine']))%2048==r['display']
            assert r['coarse']==(((r['display']+8)&2047)//16)
            assert r['pubs']==len(pubs)+1 and abs(s11(r['display']-last['display']))<=1
            assert r['pubtick']==r['vb'] and (r['pubdesired'],r['pubtarget'],r['puby'],r['pubload'])==(r['desired'],r['targetx'],r['y'],r['load'])
            lag=abs(s11(r['desired']-r['display']));maxlag=max(maxlag,lag)
            if not stress:assert lag==0,(name,r)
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
    assert rows[-1]['holdbusy']+rows[-1]['holdpace']+rows[-1]['holdcache']==len(holds)
    if not stress:assert len(pubs)==n and not holds
    else:assert holds and rows[-1]['mode']==0
    # Active table upload completed before display; inactive table ready with
    # ample margin before line IRQ. Check measured IRQ cadence.
    bytick={r['vb']:r for r in pubs}
    top_offsets=[1000*(r['time']-ticktime[r['vb']]) for r in tops]
    line_offsets=[1000*(r['time']-ticktime[r['vb']]) for r in lines]
    bottom_offsets=[1000*(r['time']-ticktime[r['vb']]) for r in pubs]
    assert max(top_offsets)<2.5 and max(bottom_offsets)<min(line_offsets)-4,(name,max(top_offsets),max(bottom_offsets),min(line_offsets))
    # Sample actual VRAM and both SATs using independent map/raster oracle.
    captures=0;mutations=0
    for f in sorted((p/'output').glob(name+'-*.bin')):
        suffix=f.stem[len(name)+1:]
        if not suffix.isdigit():continue
        tick=int(suffix);r=bytick[tick]
        data=f.read_bytes();actual=raster_from_capture(data,r);expected=independent_raster(r)
        assert actual==expected,(name,tick,sum(a!=b for a,b in zip(actual,expected)))
        if tick==128 and not stress:
            # At a deliberately wrong split, bottom mask fails beyond y128.
            assert raster_from_capture(data,r,split=180)!=expected
            mutations+=1
            im=Image.frombytes('P',(256,212),actual);im.putpalette(palette+[0]*(768-len(palette)))
            im.resize((768,636),Image.Resampling.NEAREST).save(p/'output'/f'{name}.png')
        captures+=1
    gaps=[1000*(b['time']-a['time']) for a,b in zip(pubs,pubs[1:])]
    assert max(gaps)<2*1000/hz+.5 if stress else max(gaps)<1000/hz+.5
    wraps=sum(a['desired']==2047 and b['desired']==0 or a['desired']==0 and b['desired']==2047 for a,b in zip(ticks,ticks[1:]))
    coarse_swaps=sum(a['front']!=b['front'] for a,b in zip(pubs,pubs[1:]))
    moves=sum(a['display']!=b['display'] for a,b in zip(pubs,pubs[1:]))
    transitions=[(b['vb'],b['mode']) for a,b in zip(ticks,ticks[1:]) if a['mode']!=b['mode']]
    def phase(lo,hi):
        a=[r for r in pubs if lo<=r['vb']<=hi]
        if len(a)<2:return {}
        ds=[b['vb']-a['vb'] for a,b in zip(a,a[1:])]
        return dict(pubs=len(a),gaps=dict(collections.Counter(ds)),fps=round(1/statistics.mean(b['time']-a['time'] for a,b in zip(a,a[1:])),6))
    result=dict(ticks=n,simulation_hz=round(hz,6),visual_publishes=len(pubs),holds=len(holds),holdbusy=rows[-1]['holdbusy'],holdpace=rows[-1]['holdpace'],holdcache=rows[-1]['holdcache'],camera_moves=moves,coarse_swaps=coarse_swaps,wrap_crossings=wraps,distinct_coarse_tags=len(seen_tags),max_camera_lag_px=maxlag,full_cache_builds=cache_count,cancels=rows[-1]['cancels'],physical_commands=rows[-1]['completes'],worst_band_ms=round(max(times),6),mean_band_ms=round(statistics.mean(times),6),worst_presentation_gap_ms=round(max(gaps),6),top_sat_max_ms=round(max(top_offsets),6),bottom_sat_max_ms=round(max(bottom_offsets),6),line_irq_min_ms=round(min(line_offsets),6),line_irq_max_ms=round(max(line_offsets),6),line_irqs=len(lines),line_overflow=rows[-1]['overflow'],max_sprites_per_line=maxsprites,score=rows[-1]['score'],raster_samples=captures,negative_mask_controls=mutations,transitions=transitions,rom_sha256=hashlib.sha256((p/'output'/f'{rom or name}.rom').read_bytes()).hexdigest())
    if stress or route_stress:
        result['phases']={'light':phase(2,60),'heavy':phase(100,300),'recovery':phase(360,600)}
        assert set(result['phases']['light']['gaps'])=={1} and set(result['phases']['recovery']['gaps'])=={1}
        assert set(result['phases']['heavy']['gaps'])==({2} if stress else {1})
        if stress:assert [m for _,m in transitions]==[1,0],transitions
    return result

report={}
for standard in ('pal','ntsc'):
    name='stream-'+standard
    report[name]=validate(name,2400,standard)
    print(name,report[name])
report['heavy-ntsc']=validate('heavy-ntsc',600,'ntsc',stress=True)
print('heavy-ntsc',report['heavy-ntsc'])
report['stream-ntsc-control']=validate('stream-ntsc-control',600,'ntsc',route_stress=True,rom='stream-ntsc')
print('matched control',report['stream-ntsc-control'])
def signature(name):
    fields='vb ticks desired direction key y targetx score beep audio psg load'.split()
    return [tuple(r[k] for k in fields) for r in read(name) if r['event']=='tick']
assert signature('heavy-ntsc')==signature('stream-ntsc-control')
report['matched_route']=dict(ticks=600,identical=True)
print('matched control: exact simulation/input/PSG state at all 600 ticks')
bad=read('bad-split')
violations=[r for r in bad if r['event']=='line' and (not r['special'] or r['r5']!=239)]
assert len(violations)==239
report['bad-split']=dict(rejected_line_switches=len(violations))
print('bad-split',report['bad-split'])
(p/'results.json').write_text(json.dumps(report,indent=2)+'\n')
print('PASS: independent simulation and map, neighbor provenance, per-band byte oracle, CE fence, VBlank top SAT, inactive bottom SAT before line switch, no SPR2 overflow, masked raster samples.')
