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
        a=line.split('\t');assert len(a)==152,(name,len(a))
        nums=list(map(int,a[2:]))
        m=dict(zip('vb ticks pubs front coarse desired display fine direction key y targetx score beep audio active busy build target victim line height part lastslice submits completes cache cancels holds source builddir edge load'.split(),nums[:33]))
        tail=dict(zip('mode fast lastpub lineirqs overflow holdbusy holdpace holdcache pubtick pubload pubdesired pubtarget puby status r2 r18 r5 psg dirty0 dirty1 dirty2 dirtyx0 dirtyx1 dirtyx2 patchcount patch0 patch1 patch2 patch3 patches ovtick ovdes ovtarget ovy ovload ovcam ovcoarse ovpage ovx ovpending ovready lineready ovcount ovidx ovoldx ovoldvalid ovfault ovdrops ovstarts ovdones ovfront ovpubs dirtyy0_0 dirtyy0_1 dirtyy0_2 dirtyx1_0 dirtyx1_1 dirtyx1_2 dirtyy1_0 dirtyy1_1 dirtyy1_2 ovy0 ovx1 ovy1 ovoldy0 ovoldx1 ovoldy1 slot latearm lates r19 cut phase op0 op1 op2 op3 op4 op5 op lateold resumes rejects earlyarm earlys prearm preslice prestarts predeadlines earlyline geomenable phasemask predead premin precount postband presplit lateline costmode costearly costpre costbad costrejects prebuilt prehits streambuilt streamhits r1 cacheok sourcesok special'.split(),nums[39:]))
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

def position(t,edge=False):
    edges={100:(0,0,240,112),102:(240,32,240,32),104:(145,32,159,48),106:(1,32,15,49),108:(239,0,239,112),110:(1,0,15,0)}
    if edge and 64<=t<=96:return (65,32,79,32)
    if edge and t in edges:return edges[t]
    q=(t>>1)&255
    if q>=128:q=255-q
    y0,y1=(t>>1)&31,6+q+q//2
    if not(t&256) and 216<=t%256<240:y0=176
    if t&512:y0,y1=y1,y0
    v=t&255
    if not(t&256):
        if 80<=v<100:y0=54+(v&7);y1=y0+3
        if 112<=v<144:y0=74+((v&15)>>1);y1=y0+7
        if 136<=v<144:y0=89+((v&7)>>1)
        if 148<=v<166:y0=124 if v==164 else (104 if v>=152 else 116)+((v&7)>>1);y1=y0+4
        if 170<=v<190:
            if t&512:y1=94+((v&7)>>1)
            else:y0=94+((v&7)>>1)
        if 196<=v<216:y0=148+(v&7)
    if edge and 152<=t<164:return (65,y0,72,y1)
    return (48+(t&127)+((t>>7)&1),y0,48+((t>>1)&127),y1)

def independent_raster(r,control=False,omit_bitmap=False,edge=False):
    # Independent world mapping (not the cached view or SAT).
    bg=unpack(atlas);out=bytearray(256*212)
    for y in range(212):
        for x in range(8,248):
            wx=(r['display']+x)&2047
            tile=mapping[wx//16]
            out[y*256+x]=bg[y*256+tile*16+wx%16]
    fine=s8(r['fine']);coarse=r['coarse']*16
    if r['pubload'] and not control and not omit_bitmap:
        x0,y0,x1,y1=position(r['pubtick'],edge)
        for a,(rx,ry) in enumerate(((x0,y0),(x1,y1))):
            for y in range(16):
                for x in range(16):
                    xx=rx+x-fine
                    b=bitmap[y*16+a*8+x//2]
                    c=(b>>4) if x%2==0 else b&15
                    if c and 8<=xx<248:out[(ry+y)*256+xx]=c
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

def restore_ops(r,actor,x,y):
    if x%16==0:return [actor]
    if x<16 or x>=224 or r['ovoldy0']==r['ovoldy1'] and abs(r['ovoldx']-r['ovoldx1'])<16:return [actor,actor+4]
    width=16+2*(x%2);dx=x&254
    for pg in range(3):
        if pg==r['ovpage'] or not r['valid'][pg]:continue
        diff=(r['tags'][pg]-r['ovcoarse'])%128
        if diff not in (1,127):continue
        sx=dx-(16 if diff==1 else -16)
        if not 0<=sx<=256-width:continue
        rects=[(r[f'dirtyx{pg}'],r[f'dirtyy0_{pg}']),(r[f'dirtyx1_{pg}'],r[f'dirtyy1_{pg}'])] if r[f'dirty{pg}'] else []
        if all(sx+width<=xx or xx+16<=sx or y+16<=yy or yy+16<=y for xx,yy in rects):return [actor+6]
    return [actor,actor+4]

def legacy_phase_plan(r,old,y0,y1):
    ys=[y0,y1,r['ovy0'],r['ovy1']]
    enable=(3 if old else 0)|(12 if r['ovload'] else 0)
    front=r['ovpage']==r['front']
    active=[y for i,y in enumerate(ys) if enable>>i&1]
    largest=max(active,default=0)
    slot=255 if front and largest>112 else 128 if front and largest>=48 else 64
    mask=0;count=0;minimum=255;deadline=96;post=6;early=96 if slot==255 else 48
    split=0;costmode=0
    if front and slot!=64:
        if slot==255:
            split=112 if any(89<=y<104 for y in active) else 104
        for i,y in enumerate(ys):
            if not(enable>>i&1):continue
            if slot==255:
                assert y+16<=min(split,108) or y>=split
                if y>=split:mask|=1<<i;count+=1;minimum=min(minimum,y)
            elif y>=48:mask|=1<<i
    if slot==128 and enable&12:
        for i in (2,3):
            if any(mask>>j&1 and abs(ys[i]-ys[j])<16 for j in (0,1)):mask|=1<<i
        if mask&4 and abs(ys[2]-ys[3])<16:mask|=8
        if mask.bit_count()>=3:
            if ys[3]<56 and largest<=56:slot=64;mask=0
            else:
                assert enable==15
                i=3 if ys[3]>=56 else 2
                assert ys[i]>=56 and max(y for k,y in enumerate(ys) if k!=i)<=92
                if i==2:assert ys[3]+16<=ys[2]
                slot=255;mask=1<<i;count=1;minimum=ys[i];deadline=minimum-8
    if slot==255 and split:
        if count>=3:
            if minimum<148:
                assert minimum>=112 and enable==15
                if min(ys[2:])>=112:
                    costmode=1;split=0;mask=12;count=2;minimum=min(ys[2:]);post=7
                else:costmode=2;post=2
            else:post=2
            deadline=minimum-8
            if 105<=deadline<112:deadline=104
            elif 112<=deadline<120:deadline=112
        elif split==112:deadline=minimum-8-(minimum==120)
    if front:early=max([early]+[y+16 for i,y in enumerate(ys) if enable>>i&1 and not(mask>>i&1)])
    return slot,mask,early,deadline,count,minimum,enable,post,split,112 if slot==128 and largest<=96 else 128,costmode

def phase_plan(r,old,y0,y1):
    try:
        return legacy_phase_plan(r,old,y0,y1)
    except AssertionError:
        ys=[y0,y1,r['ovy0'],r['ovy1']]
        enable=(3 if old else 0)|(12 if r['ovload'] else 0)
        assert r['ovpage']==r['front']
        active=[(i,y) for i,y in enumerate(ys) if enable>>i&1]
        prefer_overlap=enable==15 and 104<=min(ys[2:]) and max(ys[2:])<112 and max(ys[:2])<=124
        for cut in ([] if prefer_overlap else sorted({y for _,y in active},reverse=True)):
            if cut<56:continue
            upper=[y for _,y in active if y<cut]
            lower=[(i,y) for i,y in active if y>=cut]
            if not upper or not lower or max(upper)+16>cut:continue
            mask=sum(1<<i for i,y in lower)
            early=max(48,max(upper)+16)
            if 105<=early<=112:early=112
            elif 113<=early<120:early=120
            deadline=cut-8
            if 105<=deadline<112:deadline=104
            elif 112<=deadline<120:deadline=112
            return 255,mask,early,deadline,len(lower),cut,enable,8,cut,128,3
        assert enable==15 and min(ys[2:])>=104
        early=max(96,max(ys[:2])+16)
        if 105<=early<=112:early=112
        elif 113<=early<120:early=120
        cut=min(ys[2:]);deadline=cut-8
        if 105<=deadline<112:deadline=104
        elif 112<=deadline<120:deadline=112
        return 255,12,early,deadline,2,cut,enable,7,0,128,4

def validate(name,n,standard,control=False,edge=False):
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
    ovstage=None;ovplan=None;ovbegin=None;ovdone=None;ovparts=[];ovtimes=[];ov_line_times=[];ov_delays=[];ovpubs=0;patches=0;late=[];resume=None;resume_delays=[];late_times=[];early_times=[];split_early_times=[];dedup_events=0;operation_counts=collections.Counter();overlap_pubs=0;deep_dual=0;mid_dual=0;provisional=0;split112=0;prov_masks=collections.Counter();provisional_margins=[];cost_modes=collections.Counter();overlap_margins=[];overlap_xy_mode4=0;gap_margins=[];prebuilt_margins=[];deep_prebuilt_margins=[];deep_full_prefix=0;mode4_async=0;prebuilt_commands=0;async_prebuilt=0;idle_prebuilt=0;cost_margins=[];cost_early_ratios=[];cost_pre_ratios=[];cost_band_ratios=[];cost_band_slack=[];phase_masks=collections.Counter();heavy_margins=[];front_writes=0;offscreen_writes=0;seen_positions=[set(),set()]; early_irqs=[]; prebegins=[]; predeadlines=[]; prepub=None; predone=None; pre_times=[]; pre_margins=[]; late_busy=0
    stream_async=stream_idle=stream_hits=mid_async=0
    stream_gaps={True:[],False:[]}
    stream_complete=None
    seen_tags=set(last['tags'])
    def receipt(r,pg):return (r[f'dirty{pg}'],r[f'dirtyx{pg}'],r[f'dirtyy0_{pg}'],r[f'dirtyx1_{pg}'],r[f'dirtyy1_{pg}'])
    for r in rows:
        event=r['event']
        assert r['cacheok']==r['sourcesok']==r['special']==1,(name,r)
        assert not any(r[k] for k in ('ovfault','ovdrops','overflow','holdbusy','holdcache','rejects','costrejects')),(name,r)
        assert r['r1']&64,(name,r)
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
            assert r['streambuilt']==1
            stream_complete=None
            assert not pending and not band and current==tuple(r[k] for k in ('victim','target','source','builddir','edge')) and r['busy']==1
            assert 0<r['height']<=(((8 if r['costmode']==3 else (12 if not r['cut'] else 9) if r['precount']>=3 else 7 if r['presplit'] else 9 if r['costmode'] in (1,4) else 5) if r['slot']==255 else 3) if r['ovpending'] else r['postband'] if r['preslice'] else 12 if r['load'] else 10) and r['line']+r['height']<=212
            dirty,x0,y0,x1,y1=receipt(r,r['source'])
            expected=[]
            if dirty:
                shift=-1 if r['builddir']==1 else 1
                for x,y in [(x0,y0),(x1,y1)]:
                    if r['line']<y+16 and r['line']+r['height']>y:
                        for k in range(x//16,(x+15)//16+1):
                            tile=k+shift
                            if 0<=tile<16:
                                if tile in expected:dedup_events+=1
                                else:expected.append(tile)
            patches+=len(expected)
            band=r;band['expected_patches']=expected;parts=[]
            if r['costmode'] in (1,3,4) and (r['ovpending'] or r['preslice']):
                cost=r['height']*(14+len(expected))+6*(2+len(expected))
                limit=192-r['costearly'] if r['ovpending'] else (202 if r['costmode']==3 else 200 if r['costmode']==4 and len(expected)>=3 else 210)-r['costpre']
                assert cost<=limit,(name,r,cost,limit)
                band['estimated_cost']=cost;cost_band_slack.append(limit-cost)
        elif event=='ovstage':
            assert not control and not ovstage and not ovplan and not ovbegin and not ovdone and not r['vb']%2 and r['ovpending']
            d=s11(r['desired']-r['display'])
            assert r['ovcam']==(r['display']+(1 if d>0 else -1 if d<0 else 0))%2048
            assert r['ovcoarse']==((r['ovcam']+8)&2047)//16
            assert r['valid'][r['ovpage']] and r['tags'][r['ovpage']]==r['ovcoarse']
            assert (r['ovtick'],r['ovdes'],r['ovtarget'],r['ovy'],r['ovload'])==(r['vb'],r['desired'],r['targetx'],r['y'],r['load'])
            assert (r['ovx'],r['ovy0'],r['ovx1'],r['ovy1'])==position(r['vb'],edge)
            old,x0,y0,x1,y1=receipt(r,r['ovpage'])
            slot,mask,line,deadline,count,minimum,enable,post,split,lateline,costmode=phase_plan(r,old,y0,y1)
            assert (r['slot'],r['phasemask'],r['earlyline'],r['predead'],r['precount'],r['premin'],r['geomenable'],r['postband'],r['presplit'],r['lateline'],r['costmode'])==(slot,mask,line,deadline,count,minimum,enable,post,split,lateline,costmode),(name,r, (slot,mask,line,deadline,count,minimum,enable,post))
            assert r['earlyarm']==(2 if line>=112 else 1) and r['r19']==min(line,112)
            phase_masks[r['phasemask']]+=1
            if r['costmode']:cost_modes[r['costmode']]+=1
            if r['costmode']==4 and abs(r['ovx']-r['ovx1'])<16 and abs(r['ovy0']-r['ovy1'])<16:overlap_xy_mode4+=1
            ovstage=r
        elif event=='plan':
            assert ovstage and not ovplan and not ovbegin and not pending and not band
            assert r['vb']==ovstage['vb'] and r['busy'] in (0,2)
            ovplan=r
        elif event=='early':
            assert ovstage and ovstage['vb']==r['vb'] and not ovbegin
            if r['busy']:assert r['busy']==1 and ovplan and (band or not pending)
            else:assert not pending and not band
            assert r['r5']==(239 if r['earlyline']>=112 else 231) and r['r19']==r['earlyline'] and not r['status']&64
            early_irqs.append(r)
        elif event=='ovbegin':
            assert ovstage and ovplan and not ovbegin and not ovdone and not band and not pending and r['busy']==2
            assert r['vb']==ovstage['vb']==early_irqs[-1]['vb']
            old,x0,y0,x1,y1=receipt(r,r['ovpage'])
            assert (r['ovoldvalid'],r['ovoldx'],r['ovoldy0'],r['ovoldx1'],r['ovoldy1'])==(old,x0,y0,x1,y1)
            assert r['ovcount']==old*(len(restore_ops(ovplan,0,x0,y0))+len(restore_ops(ovplan,1,x1,y1)))+2*r['ovload']
            early=[];later=[]
            for i,ops in enumerate((restore_ops(ovplan,0,x0,y0),restore_ops(ovplan,1,x1,y1),[2],[3])):
                if not(r['geomenable']>>i&1):continue
                (later if r['phasemask']>>i&1 else early).extend(ops)
            assert [r[f'op{i}'] for i in range(r['ovcount'])]==early+later
            assert r['cut']==len(early)
            def cost(op):
                if op in (2,3):return 48
                x=x0 if not op&1 else x1
                w=16+2*(x&1) if op>=6 else ((x&15)+1)&254 if op>=4 else 16-(x&14)
                return w+8
            if r['costmode']:
                assert r['costearly']==sum(map(cost,early)) and r['costpre']==sum(map(cost,later))
                assert r['earlyline']+r['costearly']<=208 and r['costpre']<=r['predead'] and not r['costbad']
            delay=1000*(r['time']-early_irqs[-1]['time'])
            assert 0<=delay<(7.0 if r['slot']==255 and not r['cut'] else 4.5 if r['slot']==255 else 2.5)
            ov_delays.append(delay);ovbegin=r;ovparts=[];resume=None
            if r['ovpage']==r['front']:front_writes+=1
            else:offscreen_writes+=1
        elif event=='late':
            assert ovbegin and ovbegin['slot']==128 and r['vb']==ovbegin['vb']
            assert r['r5']==239 and r['r19']==r['lateline'] and not r['status']&64
            # A still-active early command may finish after late IRQ, but
            # the late phase cannot start until the early cut is complete.
            assert r['busy'] in (2,3) and len(ovparts)<=ovbegin['cut'],(name,r)
            if r['busy']==2:late_busy+=1
            else:assert not pending and len(ovparts)==ovbegin['cut']
            late.append(r)
        elif event=='ovresume':
            assert ovbegin and not resume and late[-1]['vb']==r['vb']==ovbegin['vb']
            assert len(ovparts)==r['cut']==ovbegin['cut'] and r['phase']==1 and r['busy']==2
            delay=1000*(r['time']-late[-1]['time'])
            assert 0<=delay<4.0
            resume_delays.append(delay);resume=r
        elif event=='streamprep':
            assert pending and band and r['busy']==1 and r['part']==0 and r['height']>=5 and r['active']
            assert 2<=r['streambuilt']<=2+r['patchcount']
            if r['status']&1:stream_async+=1
            else:stream_idle+=1
        elif event=='prebuild':
            assert ovstage and ovplan and r['slot']==255 and r['ovcount']>=4
            if r['busy']==1:
                assert pending and band and r['part']==0 and r['height']>=5 and r['active']
                if r['status']&1:
                    async_prebuilt+=1
                    if r['costmode']==4:mode4_async+=1
                    if r['cut'] and r['costmode']!=4:mid_async+=1
                else:idle_prebuilt+=1
            else:
                assert r['busy']==4 and ovbegin and not pending and not band and r['cut']==0
                idle_prebuilt+=1
        elif event=='prebegin':
            assert ovbegin and ovbegin['slot']==255 and prepub and not predone
            assert r['vb']==ovbegin['vb']+1==prepub['vb'] and r['prearm'] and r['r19']==(112 if r['prearm']==2 else r['predead'])
            assert r['phase']==2 and r['busy']==2 and not pending and len(ovparts)==ovbegin['cut']
            prebegins.append(r)
        elif event=='predeadline':
            assert predone and predone['vb']==r['vb'] and not r['ovpending'] and r['busy'] in (0,1)
            assert r['r19']==r['predead'] and r['r5']==(239 if r['predead']>=112 else 231) and not r['status']&64
            pre_margins.append(1000*(r['time']-predone['time']))
            assert pre_margins[-1]>0
            if r['costmode']:cost_margins.append(pre_margins[-1])
            if r['costmode']==3:gap_margins.append(pre_margins[-1])
            if r['costmode']==4:overlap_margins.append(pre_margins[-1])
            if r['prebuilt']:prebuilt_margins.append(pre_margins[-1])
            if r['cut']==0 and r['prebuilt']:
                deep_prebuilt_margins.append(pre_margins[-1])
                if r['prebuilt']==r['ovcount']:deep_full_prefix+=1
            if r['precount']>=3:heavy_margins.append(pre_margins[-1])
            if not r['presplit']:provisional_margins.append(pre_margins[-1])
            predeadlines.append(r);predone=None
        elif event=='submit':
            assert not pending and r['active']==1
            if r['busy']==1:
                assert band and not ovbegin and r['victim']!=r['front']
                assert r['part']==len(parts) and tuple(r[k] for k in ('victim','target','source','builddir','edge','line','height'))==tuple(band[k] for k in ('victim','target','source','builddir','edge','line','height'))
                if r['part']>0:
                    cached=r['part']<r['streambuilt']
                    stream_hits+=cached
                    assert stream_complete is not None
                    stream_gaps[cached].append(1000*(r['time']-stream_complete))
                if r['part']>=2:
                    expected=band['expected_patches']
                    assert r['patchcount']==len(expected) and [r[f'patch{i}'] for i in range(len(expected))]==expected,(name,r,expected)
            else:
                assert r['busy']==2 and ovbegin and r['ovidx']==len(ovparts)
                assert r['op']==ovbegin[f'op{r["ovidx"]}']
                if r['ovidx']<r['prebuilt']:
                    assert r['slot']==255 and r['ovcount']>=4
                    prebuilt_commands+=1
                assert r['phase']==((2 if r['slot']==255 else 1) if r['ovidx']>=r['cut'] else 0)
                if r['ovpage']==r['front']:
                    y=r[('ovoldy0','ovoldy1','ovy0','ovy1','ovoldy0','ovoldy1','ovoldy0','ovoldy1')[r['op']]]
                    if r['phase']==2:assert y>=r['predead']+8 and r['prearm']
                    else:assert y+16<=(r['lateline'] if r['phase'] else r['earlyline'])
                operation_counts[r['op']]+=1
            pending=True
        elif event=='complete':
            assert pending and not(r['status']&1) and r['active']==0
            pending=False
            if r['busy']==1:
                assert band
                stream_complete=r['time']
                parts.append(r['part'])
                if len(parts)==2+len(band['expected_patches']):
                    times.append(1000*(r['time']-band['time']))
                    if 'estimated_cost' in band:
                        ratio=times[-1]/(band['estimated_cost']*.0636)
                        assert ratio<=1.005,(name,r,ratio)
                        cost_band_ratios.append(ratio)
                    assert r['vb']==band['vb'],(name,band,r)
                    band=None
            else:
                assert r['busy']==2 and ovbegin
                ovparts.append(r['ovidx'])
                final_complete=r
                if len(ovparts)==r['cut']:
                    early_times.append(1000*(r['time']-early_irqs[-1]['time']))
                    if r['costmode']:
                        ratio=1000*(r['time']-ovbegin['time'])/(r['costearly']*.0636)
                        assert ratio<=1.005,(name,r,ratio)
                        cost_early_ratios.append(ratio)
                    if r['slot']!=64:split_early_times.append(early_times[-1])
        elif event=='ovdone':
            assert ovbegin and not pending and not band and len(ovparts)==ovbegin['ovcount']
            assert not r['busy'] and not r['status']&1
            assert receipt(r,r['ovpage'])==(r['ovload'],r['ovx'],r['ovy0'],r['ovx1'],r['ovy1'])
            if r['slot']==255:
                assert prepub and r['phase']==2 and r['vb']==ovbegin['vb']+1==prepub['vb'] and r['prearm'] and not r['ovready']
                assert (r['front'],r['display'])==(r['ovpage'],r['ovcam'])
                predone=r;prepub=None
                pre_times.append(1000*(r['time']-prebegins[-1]['time']))
                if r['costmode']:
                    ratio=pre_times[-1]/(r['costpre']*.0636)
                    assert ratio<=1.005,(name,r,ratio)
                    cost_pre_ratios.append(ratio)
            else:
                assert r['vb']==ovbegin['vb'] and r['ovready']
                assert not final_complete['status']&64
                if r['slot']==128:
                    assert resume and resume['vb']==r['vb']
                    late_times.append(1000*(r['time']-late[-1]['time']))
                ovdone=r
                ov_line_times.append(1000*(r['time']-early_irqs[-1]['time']))
            ovtimes.append(1000*(r['time']-ovbegin['time']))
            ovbegin=None;ovstage=None;ovplan=None
        elif event=='cache':
            assert not pending and not band and r['line']==212 and not r['build']
            assert r['valid'][r['victim']]==1 and r['tags'][r['victim']]==r['target'] and not receipt(r,r['victim'])[0]
            cache_count+=1;seen_tags.add(r['target']);current=None
        elif event=='fence':
            assert not(r['status']&1) and r['status']&64 and r['busy'] in (0,4) and not r['active'],(name,r)
            fences.append(r)
        elif event=='top':
            assert r['status']&64 and r['r5']==231 and 0<=r['vb']-r['pubtick']<=1
            tops.append(r)
        elif event=='pub':
            assert not(r['status']&1) and r['busy'] in (0,4) and r['r2']==31+32*r['front'] and r['r18']==(r['fine']&15) and r['r5']==231
            assert -8<=s8(r['fine'])<=7 and (r['coarse']*16+s8(r['fine']))%2048==r['display']
            assert r['coarse']==(((r['display']+8)&2047)//16)
            assert r['pubs']==len(pubs)+1 and abs(s11(r['display']-last['display']))<=1
            if r['pubtick']!=r['vb']:
                if r['busy']==4:
                    assert ovbegin and ovbegin['slot']==255 and r['pubtick']==r['vb']-1==ovbegin['ovtick']
                    assert len(ovparts)==ovbegin['cut'] and r['prearm'] and not pending
                    assert (r['front'],r['display'])==(ovbegin['ovpage'],ovbegin['ovcam'])
                    prepub=r
                    if not r['presplit']:
                        provisional+=1;prov_masks[r['phasemask']]+=1
                    if r['presplit']==112:split112+=1
                else:
                    assert ovdone and r['pubtick']==r['vb']-1==ovdone['ovtick']
                    assert (r['front'],r['display'])==(ovdone['ovpage'],ovdone['ovcam'])
                    ovdone=None
                ovpubs+=1
            else:assert not ovdone and r['busy']==0
            assert r['ovpubs']==ovpubs
            want=sim[r['pubtick']]
            assert (r['pubdesired'],r['pubtarget'],r['puby'],r['pubload'])==(want[0],want[4],want[3],want[8])
            if r['busy']==4:
                # The Tcl pub oracle checked upper 104 lines against NEW
                # generation and lower 108 lines against OLD physical receipt.
                assert prepub and r['slot']==255
                if r['pubload']:x0,y0,x1,y1=position(r['pubtick'],edge)
            else:
                dirty,x0,y0,x1,y1=receipt(r,r['front'])
                assert dirty==int(not control and r['pubload'])
                if dirty:assert (x0,y0,x1,y1)==position(r['pubtick'],edge)
            if r['pubload'] and not control:
                seen_positions[0].add((x0,y0));seen_positions[1].add((x1,y1))
                if abs(x0-x1)<16 and abs(y0-y1)<16:overlap_pubs+=1
                if min(y0,y1)>=152:deep_dual+=1
                if 48<=min(y0,y1) and max(y0,y1)<=96:mid_dual+=1
            lag=abs(s11(r['desired']-r['display']));maxlag=max(maxlag,lag)
            assert lag<=1
            mx=max_line_sprites(r);assert mx<=8,(name,r,mx);maxsprites=max(mx,maxsprites)
            pubs.append(r);last=r
        elif event=='hold':
            assert r['pubs']==len(pubs) and r['display']==last['display'] and r['r2']==last['r2'] and r['r18']==last['r18']
            assert r['r5']==231 and r['pubtick']==last['pubtick']
            holds.append(r);maxlag=max(maxlag,abs(s11(r['desired']-r['display'])))
        elif event=='line':
            assert r['r5']==239 and r['r19']==112 and not(r['status']&64) and r['pubtick']==last['pubtick']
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
    assert rows[-1]['lates']==rows[-1]['resumes']==len(late)==len(late_times)==len(resume_delays)
    assert rows[-1]['earlys']==len(early_irqs)==len(ovtimes)
    assert rows[-1]['prestarts']==rows[-1]['predeadlines']==len(prebegins)==len(predeadlines)==len(pre_times)==len(pre_margins)
    assert maxlag<=1
    assert not pending and not ovstage and not ovplan and not ovbegin and not ovdone and not prepub and not predone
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
        data=f.read_bytes();actual=raster_from_capture(data,r);expected=independent_raster(r,control,edge=edge)
        assert actual==expected,(name,tick,sum(a!=b for a,b in zip(actual,expected)))
        if tick==129:
            assert raster_from_capture(data,r,split=180)!=expected
            mutations+=1
            if not control:
                assert r['pubload'] and independent_raster(r,control,True,edge=edge)!=expected
                bitmap_controls+=1
            im=Image.frombytes('P',(256,212),actual);im.putpalette(palette+[0]*(768-len(palette)))
            im.resize((768,636),Image.Resampling.NEAREST).save(p/'output'/f'{name}.png')
        captures+=1
    assert mutations==1 and bitmap_controls==int(not control)
    gaps=[1000*(b['time']-a['time']) for a,b in zip(pubs,pubs[1:])]
    gap_ticks=[(a['vb'],b['vb']) for a,b in zip(pubs,pubs[1:]) if b['vb']-a['vb']>2]
    assert gap_ticks==([] if control else [(60,63)] if edge else [(60,63),(540,543),(1100,1103)])
    assert max(gaps)<(1 if control else 3)*1000/hz+.5
    wraps=sum(a['desired']==2047 and b['desired']==0 or a['desired']==0 and b['desired']==2047 for a,b in zip(ticks,ticks[1:]))
    coarse_swaps=sum(a['front']!=b['front'] for a,b in zip(pubs,pubs[1:]))
    moves=sum(a['display']!=b['display'] for a,b in zip(pubs,pubs[1:]))
    transitions=[(b['vb'],b['mode']) for a,b in zip(ticks,ticks[1:]) if a['mode']!=b['mode']]
    def phase(lo,hi):
        a=[r for r in pubs if lo<=r['vb']<=hi]
        ds=[b['vb']-a['vb'] for a,b in zip(a,a[1:])]
        return dict(pubs=len(a),gaps=dict(collections.Counter(ds)),fps=round(1/statistics.mean(b['time']-a['time'] for a,b in zip(a,a[1:])),6))
    ranges=[('light',2,60),('heavy1',100,300)] if edge else [('light',2,60),('heavy1',100,380),('recovery1',440,520),('heavy2',580,880),('recovery2',940,1080),('heavy3',1140,1580),('recovery3',1640,1800)]
    phases={k:phase(lo,hi) for k,lo,hi in ranges}
    for k,item in phases.items():assert set(item['gaps'])==({2} if k.startswith('heavy') and not control else {1}), (name,k,item)
    assert transitions==([] if control else [(62,1)] if edge else [(62,1),(420,0),(542,1),(920,0),(1102,1),(1636,0)])
    if control:assert len(pubs)==n and not ovtimes and not patches
    elif edge:
        assert overlap_xy_mode4>=5
        assert len(pubs)==182 and len(ovtimes)==122 and dedup_events>0 and late and prebegins and overlap_pubs>0 and front_writes and offscreen_writes
        for t in (100,102,104,106,108,110):
            assert any(r['pubtick']==t for r in pubs),t
    else:assert len(pubs)==1162 and len(ovtimes)==604 and patches>0 and late and prebegins and overlap_pubs>0 and max(y for x,y in seen_positions[1])==196 and max(y for x,y in seen_positions[0])==196 and front_writes and offscreen_writes
    residues=[sorted({x%16 for x,y in a}) for a in seen_positions]
    if not control and not edge:
        assert all(len(a)==16 for a in residues),residues
        assert set(cost_modes)=={1,2,3,4} and prebuilt_margins and deep_prebuilt_margins and deep_full_prefix>0 and mode4_async>0 and prebuilt_commands>0 and async_prebuilt>0 and cost_band_ratios and cost_margins
        assert deep_dual>0 and mid_dual>0 and provisional>0 and set(prov_masks)=={4,8,12} and split112>0 and provisional_margins and heavy_margins and all(min(y for x,y in a)==0 for a in seen_positions)
    receipt_retrace=sum(r['event']=='ovdone' and r['slot']!=255 and bool(r['status']&64) for r in rows)
    assert rows[-1]['prehits']==prebuilt_commands
    assert rows[-1]['streamhits']==stream_hits
    if not control:assert stream_async>0 and stream_hits>0
    result=dict(stream_async=stream_async,stream_idle=stream_idle,stream_hits=stream_hits,mid_async=mid_async,
                stream_cached_gap_ms=round(statistics.mean(stream_gaps[True]),6) if stream_gaps[True] else 0,
                stream_live_gap_ms=round(statistics.mean(stream_gaps[False]),6) if stream_gaps[False] else 0,
                deep_prebuilt_min_margin_ms=round(min(deep_prebuilt_margins,default=0),6),deep_full_prefix=deep_full_prefix,mode4_async=mode4_async,overlap_xy_mode4=overlap_xy_mode4,async_prebuilt=async_prebuilt,idle_prebuilt=idle_prebuilt,prebuilt_commands=prebuilt_commands,prebuilt_min_margin_ms=round(min(prebuilt_margins,default=0),6),overlap_min_margin_ms=round(min(overlap_margins,default=0),6),gap_min_deadline_margin_ms=round(min(gap_margins,default=0),6),cost_modes=dict(cost_modes),split_first_early_irqs=sum(r['earlyline']>=112 for r in early_irqs),cost_min_deadline_margin_ms=round(min(cost_margins,default=0),6),cost_model_max_early_ratio=round(max(cost_early_ratios,default=0),6),cost_model_max_pre_ratio=round(max(cost_pre_ratios,default=0),6),cost_model_max_band_ratio=round(max(cost_band_ratios,default=0),6),cost_bands=len(cost_band_ratios),cost_min_band_slack_lines=min(cost_band_slack,default=0),provisional_mask_counts=dict(prov_masks),late_112_transactions=sum(r['lateline']==112 for r in late),mid_dual_publishes=mid_dual,provisional_publishes=provisional,split112_publishes=split112,min_provisional_margin_ms=round(min(provisional_margins,default=0),6),deep_dual_publishes=deep_dual,phase_masks=dict(phase_masks),dynamic_deadlines=sorted({r['predead'] for r in predeadlines}),min_heavy_deadline_margin_ms=round(min(heavy_margins,default=0),6),x_residues=residues,receipt_retrace=receipt_retrace,ticks=n,simulation_hz=round(hz,6),visual_publishes=len(pubs),holds=len(holds),holdbusy=rows[-1]['holdbusy'],holdpace=rows[-1]['holdpace'],holdcache=rows[-1]['holdcache'],camera_moves=moves,coarse_swaps=coarse_swaps,wrap_crossings=wraps,distinct_coarse_tags=len(seen_tags),max_camera_lag_px=maxlag,full_cache_builds=cache_count,cancels=rows[-1]['cancels'],physical_commands=rows[-1]['completes'],ghost_repair_commands=patches,patch_union_deduplications=dedup_events,bitmap_transactions=len(ovtimes),early_irqs=len(early_irqs),pre_transactions=len(pre_times),worst_pre_command_phase_ms=round(max(pre_times,default=0),6),min_pre_deadline_margin_ms=round(min(pre_margins,default=0),6),late_irq_while_early_active=late_busy,object_y_ranges=[(min(y for x,y in ps),max(y for x,y in ps)) if ps else None for ps in seen_positions],bitmap_ops=dict(operation_counts),late_transactions=len(late_times),front_transactions=front_writes,offscreen_transactions=offscreen_writes,overlap_publishes=overlap_pubs,distinct_actor_positions=list(map(len,seen_positions)),worst_early_end_ms=round(max(early_times,default=0),6),worst_split_early_end_ms=round(max(split_early_times,default=0),6),worst_late_end_ms=round(max(late_times,default=0),6),worst_resume_delay_ms=round(max(resume_delays,default=0),6),bitmap_publish_count=ovpubs,worst_bitmap_ms=round(max(ovtimes,default=0),6),worst_line_to_bitmap_done_ms=round(max(ov_line_times,default=0),6),worst_line_to_bitmap_start_ms=round(max(ov_delays,default=0),6),worst_band_ms=round(max(times),6),mean_band_ms=round(statistics.mean(times),6),worst_presentation_gap_ms=round(max(gaps),6),three_tick_entry_gaps=gap_ticks,top_sat_max_ms=round(max(top_offsets),6),bottom_sat_max_ms=round(max(bottom_offsets),6),line_irq_min_ms=round(min(line_offsets),6),line_irq_max_ms=round(max(line_offsets),6),line_irqs=len(lines),line_overflow=rows[-1]['overflow'],max_sprites_per_line=maxsprites,score=rows[-1]['score'],raster_samples=captures,negative_mask_controls=mutations,negative_bitmap_controls=bitmap_controls,transitions=transitions,phases=phases,rom_sha256=hashlib.sha256((p/'output'/f'{name}.rom').read_bytes()).hexdigest())
    return result

report={}
for name,standard,control in [('multi-pal','pal',False),('multi-ntsc','ntsc',False),('control-ntsc','ntsc',True),('multi-ascii8','ntsc',False)]:
    report[name]=validate(name,1800,standard,control)
    print(name,report[name],flush=True)
def signature(name):
    fields='vb ticks desired direction key y targetx score beep audio psg load'.split()
    return [tuple(r[k] for k in fields) for r in read(name) if r['event']=='tick']
assert signature('multi-ntsc')==signature('control-ntsc')==signature('multi-pal')==signature('multi-ascii8')
report['matched_route']=dict(ticks=1800,identical=True,profiles=4)
report['edges']=validate('edges',305,'ntsc',edge=True)
assert signature('edges')==signature('multi-ntsc')[:305]
print('edge sequence',report['edges'],flush=True)
bounds=read('bad-bounds')
rejects=[r for r in bounds if r['event']=='reject']
assert [r['vb'] for r in rejects]==[112,114,116,200]
assert all(r['cacheok']==r['sourcesok']==r['special']==1 and not r['ovfault'] and not r['ovdrops'] for r in bounds)
assert all(not r['ovpending'] and not r['busy'] for r in rejects)
assert all(r['vb'] not in {112,114,116,200} for r in bounds if r['event'] in ('ovstage','ovbegin','ovdone'))
assert all(r['vb'] not in {113,115,117,201} for r in bounds if r['event']=='pub')
assert bounds[-1]['rejects']==4 and bounds[-1]['vb']==321
assert signature('bad-bounds')==signature('multi-ntsc')[:321]
report['bad-bounds']=dict(rejected_ticks=[r['vb'] for r in rejects],cache_integrity=True,simulation_preserved=True,publication_resumed=any(r['event']=='pub' and r['vb']==119 for r in bounds))
assert report['bad-bounds']['publication_resumed']
bad=read('bad-patch')
violations=[r for r in bad if not r['cacheok']]
assert violations and violations[0]['event']=='cache' 
assert violations[0]['sourcesok']==violations[0]['special']==1
report['bad-patch']=dict(first_failure_event='cache',first_failure_tick=violations[0]['vb'],cache_violations=len(violations))
badlate=read('bad-late')
unsafe=[r for r in badlate if r['event']=='submit' and r['busy']==2 and not r['special']]
assert unsafe and unsafe[0]['ovpage']==unsafe[0]['front'] and unsafe[0]['phase']==0
assert unsafe[0][('ovoldy0','ovoldy1','ovy0','ovy1','ovoldy0','ovoldy1','ovoldy0','ovoldy1')[unsafe[0]['op']]]+16>unsafe[0]['earlyline']
report['bad-late']=dict(first_unsafe_tick=unsafe[0]['vb'],unsafe_submissions=len(unsafe))
badpre=read('bad-pre')
faults=[r for r in badpre if r['event']=='prefault']
assert len(faults)==1
f=faults[0]
assert f['ovfault']==1 and not f['r1']&64 and f['r19']==112
assert f['phase']==2 and f['ovpending'] and f['special']==1
deadline=next(r for r in badpre if r['event']=='predeadline' and r['vb']==f['vb'])
assert deadline['vb']==f['vb'] and deadline['r19']==48 and deadline['ovpending']
assert deadline['time']<=f['time']
assert all(r['cacheok']==r['sourcesok']==1 for r in badpre)
report['bad-pre']=dict(first_fault_tick=f['vb'],deadline_line=48,display_blanked=True,elapsed_us=round(1e6*(f['time']-deadline['time']),3))
badcost=read('bad-cost')
crej=[r for r in badcost if r['event']=='costreject']
assert [r['vb'] for r in crej]==[150,158,174] and crej[-1]['costrejects']==3 and crej[-1]['rejects']==4
cp=next(r for r in badcost if r['event']=='plan' and r['vb']==150)
assert cp['costmode']==1 and cp['costpre']>80 and cp['costbad']==1
gr=[r for r in badcost if r['event']=='reject']
assert [r['vb'] for r in gr]==[162] and not gr[0]['ovpending'] and not gr[0]['busy']
gp=next(r for r in badcost if r['event']=='plan' and r['vb']==174)
assert gp['costmode']==3 and gp['costbad']==1 and gp['earlyline']+gp['costearly']>208
assert all(r['cacheok']==r['sourcesok']==r['special']==1 and not r['ovfault'] and not r['ovdrops'] for r in badcost)
assert not any(r['vb'] in {150,158,162,174} and r['event']=='submit' and r['busy']==2 for r in badcost)
assert not any(r['vb']==158 and r['event'] in ('plan','submit','band') for r in badcost)
assert not any(r['vb'] in {151,159,163,175} and r['event']=='pub' for r in badcost)
assert all(any(r['vb']==t and r['event']=='pub' for r in badcost) for t in (153,161,165,177))
assert signature('bad-cost')==signature('multi-ntsc')[:321]
report['bad-cost']=dict(rejected_ticks=[150,158,174],overlap_rejected_tick=162,gap_budget_exceeded=gp['earlyline']+gp['costearly'],forced_budget_lines=80,forecast_lines=cp['costpre'],late_planner_rejected=True,no_bitmap_mutation=True,publication_resumed=True)
rom=(p/'output/multi-ascii8.rom').read_bytes()
assert len(rom)==65536 and rom[32768:33152]==mapping+bitmap
assert (p/'output/multi-ascii8-bank.tsv').read_text()=='bank4\t1\n'
report['ascii8_bootstrap']=dict(rom_bytes=len(rom),bank=4,verified_bytes=384)
(p/'results.json').write_text(json.dumps(report,indent=2)+'\n')
print('PASS: independent simulation and map, cache/overlay pixel oracles, ghost repairs, split SAT/raster, deadline, adaptive cadence, ASCII8 bank bootstrap, negative controls.')
