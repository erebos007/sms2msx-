"""Independent simulation, cache protocol, CE fencing, and logical raster oracle."""
from pathlib import Path
import collections, hashlib, json, statistics
from PIL import Image

p=Path(__file__).parent
world=(p/'world.bin').read_bytes()
patterns=(p/'patterns.bin').read_bytes()
colors=(p/'colors.bin').read_bytes()
palette_rb=[0x00,0x00,0x12,0x22,0x13,0x23,0x35,0x17,0x27,0x52,0x72,0x73,0x43,0x64,0x56,0x77]
palette_g=[0,0,1,1,1,2,3,6,7,2,4,6,4,5,6,7]
palette=[v*255//7 for rb,g in zip(palette_rb,palette_g) for v in (rb>>4,g,rb&7)]
def s8(x):return (x+128)%256-128

def read(name):
    rows=[]
    for line in (p/'output'/f'{name}.tsv').read_text().splitlines():
        a=line.split('\t');assert len(a)==44,(name,len(a))
        nums=list(map(int,a[2:]))
        m=dict(zip('vb ticks pubs front coarse desired display fine direction key y targetx score beep audio active busy build target victim line height part lastslice submits completes cache cancels holds'.split(),nums[:29]))
        rows.append(dict(event=a[0],time=float(a[1]),**m,tags=nums[29:32],valid=nums[32:35],ce=nums[35],r2=nums[36],r18=nums[37],psg=nums[38],cacheok=nums[39],sourcesok=nums[40],special=nums[41]))
    return rows

def route(n,fast):
    desired,y,target,score,beep,direction=0,104,160,0,0,1
    trace={}
    for t in range(1,n+1):
        right= t<=18 or 35<=t<=60 or 67<=t<=420 or 461<=t<=800
        left=19<=t<=34 or 61<=t<=66 or 421<=t<=460 or 801<=t<=860
        down=101<=t<=116
        up=131<=t<=146
        key=255-(128*right+16*left+64*down+32*up+fast)
        if fast or t%2==0:
            if right:desired=(desired+1)%256;direction=1
            if left:desired=(desired-1)%256;direction=255
        if down:y=min(176,y+1)
        if up:y=max(32,y-1)
        if abs(s8(desired+112-target))<8 and abs(y-104)<8:
            target=(target+64)%256;score=(score+1)%256;beep=5
        psg=9 if beep else 0
        beep=max(0,beep-1)
        trace[t]=(desired,direction,key,y,target,score,beep,psg)
    return trace

def unpack(packed):
    return bytes(v for b in packed for v in (b>>4,b&15))

def normal(c):
    return 0 if c==1 else c

def sprite_pixel(pat,dx,dy):
    return bool(patterns[pat*8+16*(dx//8)+dy]&(128>>(dx%8)))

def raster_from_capture(data,r):
    assert len(data)==27136+128
    bg=unpack(data[:27136]);sat=data[27136:]
    fine=s8(r['fine']);actual=bytearray(256*212)
    for y in range(212):
        for x in range(256):
            rx=x+fine
            if 0<=rx<256:actual[y*256+x]=bg[y*256+rx]
    # Draw later sprites first (lower priority), then masks.
    for i in reversed(range(30)):
        sy,sx,pat,_=sat[i*4:i*4+4]
        for dy in range(16):
            yy=(sy+1+dy)&255
            if yy>=212:continue
            color=colors[i*16+dy]
            rx=sx-(32 if color&128 else 0)
            for dx in range(16):
                xx=rx+dx-fine
                if 0<=rx+dx<256 and 0<=xx<256 and color&15 and sprite_pixel(pat,dx,dy):
                    actual[yy*256+xx]=color&15
    return bytes(map(normal,actual))

def independent_raster(r):
    # Reference: physical viewport of cyclic world, actors in world coordinates;
    # outside viewport always black. No use of captured bytes or SAT positions.
    bg=unpack(world);out=bytearray(256*212)
    for y in range(212):
        for x in range(8,248):
            out[y*256+x]=bg[y*256+(r['display']+x)%256]
    # Hardware clips sprites at the source raw screen edges; inside fixed
    # viewport every pixel has a valid raw coordinate. World sprite raw
    # positions are mod256 but the 16-pixel shape itself never wraps.
    for worldx,y,pat,color in [(r['targetx'],104,8,10),((r['desired']+112)%256,r['y'],4,7)]:
        rawx=(worldx-r['coarse'])%256
        xpos=rawx-s8(r['fine'])
        for dy in range(16):
            for dx in range(16):
                if 8<=xpos+dx<248 and 0<=y+dy<212 and rawx+dx<256 and sprite_pixel(pat,dx,dy):
                    out[(y+dy)*256+xpos+dx]=color
    return bytes(map(normal,out))

def validate(name,n,fast,standard,overload=False):
    rows=read(name)
    assert rows[0]['event']=='start' and rows[-1]['event']=='end',name
    ticks=[r for r in rows if r['event']=='tick']
    assert [r['vb'] for r in ticks]==list(range(1,n+1)),name
    sim=route(n,fast)
    for r in ticks:
        assert r['ticks']==r['audio']==r['vb']
        assert tuple(r[k] for k in ('desired','direction','key','y','targetx','score','beep','psg'))==sim[r['vb']],(name,r,sim[r['vb']])
    fps=1/statistics.mean(b['time']-a['time'] for a,b in zip(ticks,ticks[1:]))
    assert abs(fps-(60 if standard=='ntsc' else 50))<.5,(name,fps)
    pending=False;current=None;band=None;parts=[];pubs=[];holds=[];times=[];cache_count=0;last=rows[0];maxlag=0
    for r in rows:
        event=r['event']
        assert r['cacheok']==r['sourcesok']==r['special']==1,(name,r)
        assert r['valid'][r['front']]==1 and r['tags'][r['front']]==r['coarse'],(name,r)
        if r['build']:
            assert r['victim']!=r['front'] and (not r['valid'][r['victim']] or event=='cache'),(name,r)
        if event=='admit':
            assert not r['active'] and not r['busy'] and not pending and r['line']==0 and r['build'],(name,r)
            current=(r['victim'],r['target'])
        elif event=='cancel':
            assert not r['busy'] and not r['active'] and not pending and current is not None
            current=None
        elif event=='band':
            assert not pending and not band and current==(r['victim'],r['target']) and r['busy']==1
            assert 0<r['height']<=(32 if overload else 16) and r['line']+r['height']<=212
            band=r;parts=[]
        elif event=='submit':
            assert band and not pending and r['busy']==r['active']==1 and r['victim']!=r['front']
            assert r['part']==len(parts) and (r['victim'],r['target'],r['line'],r['height'])==tuple(band[k] for k in ('victim','target','line','height'))
            pending=True
        elif event=='complete':
            assert pending and band and r['ce']==0 and r['active']==0
            pending=False;parts.append(r['part'])
            if len(parts)==(2 if r['target'] else 1):
                times.append(1000*(r['time']-band['time']))
                assert overload or r['vb']==band['vb'],(name,band,r)
                band=None
        elif event=='cache':
            assert not pending and not band and r['line']==212 and not r['build']
            assert r['valid'][r['victim']]==1 and r['tags'][r['victim']]==r['target']
            cache_count+=1;current=None
        elif event=='fence':
            assert not r['ce'] and not r['busy'] and not r['active'],(name,r)
        elif event=='pub':
            assert not r['ce'] and not r['busy'] and r['r2']==31+32*r['front'] and r['r18']==(r['fine']&15)
            assert -8<=s8(r['fine'])<=7 and (r['coarse']+r['fine'])%256==r['display']
            assert r['coarse']==((r['display']+8)&0xf0)
            assert r['pubs']==len(pubs)+1 and abs(s8(r['display']-last['display']))<=1
            lag=abs(s8(r['desired']-r['display']));maxlag=max(maxlag,lag)
            if not overload:assert lag==0,(name,r)
            pubs.append(r);last=r
        elif event=='hold':
            assert r['pubs']==len(pubs) and r['display']==last['display'] and r['r2']==last['r2'] and r['r18']==last['r18']
            holds.append(r)
        assert r['submits']>=r['completes'] and r['submits']-r['completes']<=1
    assert len(pubs)+len(holds)==n and rows[-1]['holds']==len(holds)
    assert rows[-1]['cache']==cache_count
    if not overload:assert len(pubs)==n and not holds
    else:assert holds
    # Verify samples against independent reference and compose diagnostic PNG.
    bytick={r['vb']:r for r in pubs}
    captures=0;mutations=0
    for f in sorted((p/'output').glob(name+'-*.bin')):
        suffix=f.stem[len(name)+1:]
        if not suffix.isdigit():continue
        tick=int(suffix);r=bytick[tick]
        data=f.read_bytes();actual=raster_from_capture(data,r);expected=independent_raster(r)
        assert actual==expected,(name,tick,sum(a!=b for a,b in zip(actual,expected)))
        # Negative mask control: move the left mask 5 px right in SAT.
        if tick==16 and not overload:
            altered=bytearray(data)
            for i in range(14):altered[27136+4*i+1]=(altered[27136+4*i+1]+5)&255
            assert raster_from_capture(altered,r)!=expected
            mutations+=1
        if tick==128 and not overload:
            im=Image.frombytes('P',(256,212),actual);im.putpalette(palette+[0]*(768-len(palette)))
            im.resize((768,636),Image.Resampling.NEAREST).save(p/'output'/f'{name}.png')
        captures+=1
    gaps=[1000*(b['time']-a['time']) for a,b in zip(pubs,pubs[1:])]
    reach=[(int(t['desired']),int(t['direction'])) for t in ticks]
    wraps=sum(a[0]==255 and b[0]==0 or a[0]==0 and b[0]==255 for a,b in zip(reach,reach[1:]))
    coarse_swaps=sum(a['front']!=b['front'] for a,b in zip(pubs,pubs[1:]))
    moves=sum(a['display']!=b['display'] for a,b in zip(pubs,pubs[1:]))
    return dict(ticks=n,simulation_hz=round(fps,6),visual_publishes=len(pubs),holds=len(holds),camera_moves=moves,coarse_swaps=coarse_swaps,wrap_crossings=wraps,max_camera_lag_px=maxlag,full_cache_builds=cache_count,cancels=rows[-1]['cancels'],physical_commands=rows[-1]['completes'],worst_band_ms=round(max(times),6),mean_band_ms=round(statistics.mean(times),6),worst_presentation_gap_ms=round(max(gaps),6),score=rows[-1]['score'],raster_samples=captures,negative_mask_controls=mutations,rom_sha256=hashlib.sha256((p/'output'/f'{name.removesuffix("-fast")}.rom').read_bytes()).hexdigest())

report={}
for standard in ('pal','ntsc'):
    for fast in (False,True):
        name='scroll-'+standard+('-fast' if fast else '')
        report[name]=validate(name,900,fast,standard)
        print(name,report[name])
report['slow-safe']=validate('slow-safe',240,False,'ntsc',overload=True)
print('slow-safe',report['slow-safe'])
bad=read('bad-fence')
violations=[r for r in bad if r['event']=='fence' and (r['ce'] or r['busy'] or not r['special'])]
assert violations and any(r['ce'] for r in violations)
report['bad-fence']=dict(rejected_fences=len(violations),active_ce=sum(r['ce'] for r in violations))
print('bad-fence',report['bad-fence'])
(p/'results.json').write_text(json.dumps(report,indent=2)+'\n')
print('PASS: independently verified simulation, full valid page cache, ordered bands, masked logical raster samples, CE-safe R18 and overload policy.')
