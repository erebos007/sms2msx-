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
pair=(p/'pair.bin').read_bytes()
assert len(pair)==320
# Independent pixel reference for the two immutable source rectangles.
for order in range(2):
    for y in range(20):
        for x in range(16):
            expected=0
            for actor in (0,1):
                sy=y-(4 if actor!=order else 0)
                if 0<=sy<16:
                    b=bitmap[sy*24+actor*8+x//2]
                    c=(b&15) if x&1 else b>>4
                    if c:expected=c
            b=pair[y*16+order*8+x//2]
            assert ((b&15) if x&1 else b>>4)==expected
palette_rb=[0x00,0x00,0x12,0x22,0x13,0x23,0x35,0x17,0x27,0x52,0x72,0x73,0x43,0x64,0x56,0x77]
palette_g=[0,0,1,1,1,2,3,6,7,2,4,6,4,5,6,7]
palette=[v*255//7 for rb,g in zip(palette_rb,palette_g) for v in (rb>>4,g,rb&7)]
def s8(x):return (x+128)%256-128
def s11(x):return (x+1024)%2048-1024

def read(name):
    rows=[]
    for line in (p/'output'/f'{name}.tsv').read_text().splitlines():
        a=line.split('\t');assert len(a)==183,(name,len(a))
        nums=list(map(int,a[2:]))
        m=dict(zip('vb ticks pubs front coarse desired display fine direction key y targetx score beep audio active busy build target victim line height part lastslice submits completes cache cancels holds source builddir edge load'.split(),nums[:33]))
        tail=dict(zip('mode fast lastpub lineirqs overflow holdbusy holdpace holdcache pubtick pubload pubdesired pubtarget puby status r2 r18 r5 psg dirty0 dirty1 dirty2 dirtyx0 dirtyx1 dirtyx2 patchcount patch0 patch1 patch2 patch3 patches ovtick ovdes ovtarget ovy ovload ovcam ovcoarse ovpage ovx ovpending ovready lineready ovcount ovidx ovoldx ovoldvalid ovfault ovdrops ovstarts ovdones ovfront ovpubs dirtyy0_0 dirtyy0_1 dirtyy0_2 dirtyx1_0 dirtyx1_1 dirtyx1_2 dirtyy1_0 dirtyy1_1 dirtyy1_2 ovy0 ovx1 ovy1 ovoldy0 ovoldx1 ovoldy1 slot latearm lates r19 cut phase op0 op1 op2 op3 op4 op5 op lateold resumes rejects earlyarm earlys prearm preslice prestarts predeadlines earlyline geomenable phasemask predead premin precount postband presplit lateline costmode costearly costpre costbad costrejects prebuilt prehits streambuilt streamhits ovx2 ovy2 ovoldx2 ovoldy2 dirtyx2_0 dirtyx2_1 dirtyx2_2 dirtyy2_0 dirtyy2_1 dirtyy2_2 pa0 pa1 pa2 pa3 pa4 pa5 oa0 oa1 oa2 oa3 oa4 oa5 oa6 oa7 oa8 merge_mask merge_x merge_y merge_h merge_first r15 r1 cacheok sourcesok special'.split(),nums[39:]))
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
    q=(t>>1)&255
    xy=[(48+(q&127),q&7),(48+(q&112),8+(q&7)),(48+((q+40)&112),136+(q&31))]
    if t&256:
        xy=[(xy[0][0],40+(q&15)),(xy[1][0],168+(q&7)),(xy[1][0] if (q&15)<12 else xy[2][0],176+(q&7))]
    if t&128:xy[0],xy[2]=xy[2],xy[0]
    elif t&256:xy[1],xy[2]=xy[2],xy[1]
    if edge is True and t in (100,102):
        xs=(0,240,239) if t==100 else (1,15,240)
        xy=[(x,y) for x,(_,y) in zip(xs,xy)]
    if edge is True and t in (104,106):
        xy[2]=(xy[2][0],112 if t==104 else 120)
    if (edge=='pair' and 64<=t<180) or (edge=='revisit' and 64<=t<126):
        x=64+4*(t&12);y=97+((t>>1)&3) if 80<=t<112 else 8
        yy=y+4
        if t&2:y,yy=yy,y
        xy=[(x,y),(x,yy),(160,176)]
    if edge=='cross' and 64<=t<180:
        x=64+4*(t&12);xy=[(x,8),(x,12),(160,176)]
        if t==94:xy[2]=(160,112)
        if t==146:xy=[(160,100),(160,104),(160,176)]
    if edge=='middle' and 262<=t<302:
        xy[0]=(96,89+((t>>1)&15))
        if 266<=t<274 or 282<=t<290:
            xy[1:]=[(112,168),(112,171 if t<274 else 179)]
    if edge=='unions':
        if 64<=t<132:
            d=(t-64)//4;ya,yb=8+d,8
            if t&2:ya,yb=yb,ya
            xy=[(96,ya),(96,yb),(160,176)]
        elif 162<=t<230:
            d=(t-162)//4;ya,yb=168+d,168
            if t&2:ya,yb=yb,ya
            xy=[(49,40),(96,ya),(96,yb)]
    return tuple(xy)

def independent_raster(r,control=False,omit_bitmap=False,edge=False,omitted_actor=None):
    # Independent world mapping (not the cached view or SAT).
    bg=unpack(atlas);out=bytearray(256*212)
    for y in range(212):
        for x in range(8,248):
            wx=(r['display']+x)&2047
            tile=mapping[wx//16]
            out[y*256+x]=bg[y*256+tile*16+wx%16]
    fine=s8(r['fine']);coarse=r['coarse']*16
    if r['pubload'] and not control and not omit_bitmap:
        for a,(rx,ry) in enumerate(position(r['pubtick'],edge)):
            if a==omitted_actor:continue
            for y in range(16):
                for x in range(16):
                    xx=rx+x-fine
                    b=bitmap[y*24+a*8+x//2]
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

def receipt(r,pg):
    return r[f'dirty{pg}'], ((r[f'dirtyx{pg}'],r[f'dirtyy0_{pg}']),(r[f'dirtyx1_{pg}'],r[f'dirtyy1_{pg}']),(r[f'dirtyx2_{pg}'],r[f'dirtyy2_{pg}']))
def newxy(r):
    return ((r['ovx'],r['ovy0']),(r['ovx1'],r['ovy1']),(r['ovx2'],r['ovy2']))
def oldxy(r):
    return ((r['ovoldx'],r['ovoldy0']),(r['ovoldx1'],r['ovoldy1']),(r['ovoldx2'],r['ovoldy2']))
def dynamic_fences(r):
    old,xy=receipt(r,r['ovpage'])
    visible=(list(xy) if old else [])+(list(newxy(r)) if r['ovload'] else [])
    upper=[y+16 for x,y in visible if y<112]
    lower=[y for x,y in visible if y>=112]
    assert upper and lower and max(upper)<=120 and min(lower)>=112
    early=max(32,max(upper))
    if 105<=early<=112:early=112
    elif 113<=early<=120:early=120
    pre=min(lower)-8
    if pre<early:
        assert r['ovpage']!=r['ovfront'] and r['ovload']
        new_upper=max([32]+[y+16 for x,y in newxy(r) if y<112])
        if 105<=new_upper<=112:new_upper=112
        elif new_upper>=113:new_upper=120
        assert min(y for x,y in newxy(r) if y>=112)-8>=new_upper
        return 32,0,min(lower),0
    if 105<=pre<112:pre=104
    elif 112<=pre<120:pre=112
    partition=max(112,early)
    # Distinguish geometric partition from raster write permission.
    new_upper=[y+16 for x,y in newxy(r) if y<112] if r['ovload'] else []
    if early>=112 and r['ovpage']!=r['ovfront']:
        if max([32]+new_upper)<=104:
            early=64
        elif not old and r['ovload']:
            return 32,0,min(lower),0
    return early,pre,min(lower),partition

def merger(r):
    old,xy=receipt(r,r['ovpage'])
    if old:
        for i,(x,y) in enumerate(xy):
            for j in range(i+1,3):
                xx,yy=xy[j]
                if x==xx and x%16==0 and abs(y-yy)<=16:
                    return (i,j,x,min(y,yy),16+abs(y-yy))
    return None

def plan(r):
    old,xy=receipt(r,r['ovpage'])
    m=merger(r)
    parts=[];costs=[]
    for deep in (False,True):
        ops=[];cost=0
        if old:
            for i,(x,y) in enumerate(xy):
                if (y>=112)!=deep:continue
                if m and i in m[:2]:
                    if i==m[0]:ops.append(12);cost+=m[4]+8
                    continue
                ops.append(i)
                width=16-(x&14)
                cost+=width+8
                if x&15:
                    ops.append(i+4);cost+=((x&15)+1)&254;cost+=8
        if r['ovload']:
            (x,y),(xx,yy),_=newxy(r)
            if not deep and x==xx and x%16==0 and abs(y-yy)==4 and max(y,yy)<112:
                ops.append(13);cost+=60
                parts.append(ops);costs.append(cost)
                continue
            for i,(x,y) in enumerate(newxy(r)):
                if (y>=112)==deep:ops.append(i+8);cost+=48
        parts.append(ops);costs.append(cost)
    return parts,costs

def patches_for(r):
    dirty,xy=receipt(r,r['source'])
    result=[];dedup=0;third=0
    if dirty:
        shift=-1 if r['builddir']==1 else 1
        for i,(x,y) in enumerate(xy):
            if r['line']<y+16 and r['line']+r['height']>y:
                for tile in range(x//16,(x+15)//16+1):
                    tile+=shift
                    if 0<=tile<16:
                        if tile in result:dedup+=1
                        else:result.append(tile);third+=i==2
    return result,dedup,third

def validate(name,n,standard,control=False,edge=False,quick=False,allow_full=True):
    rows=read(name)
    assert rows[0]['event']=='start' and rows[-1]['event']=='end',name
    ticks=[r for r in rows if r['event']=='tick']
    assert [r['vb'] for r in ticks]==list(range(1,n+1)),name
    sim=route(n,False);tt={r['vb']:r['time'] for r in ticks}
    for r in ticks:
        assert r['ticks']==r['audio']==r['vb']
        assert tuple(r[k] for k in ('desired','direction','key','y','targetx','score','beep','psg','load'))==sim[r['vb']],(name,r)
    hz=1/statistics.mean(b['time']-a['time'] for a,b in zip(ticks,ticks[1:]))
    assert abs(hz-(60 if standard=='ntsc' else 50))<.5
    full_done=None;full_records=[]
    pending=None;band=None;stage=None;ops=None;ovis=[];prepub=None;predone=None;begin=None;early=None;pre=None
    pubs=[];holds=[];lines=[];fences=[];tops=[];margins=[];early_margins=[];band_times=[];band_margins=[];pre_times=[];stream_gaps=[];plan_costs=[]
    union_heights=collections.Counter();union_orders=collections.Counter()
    opcounts=collections.Counter();deep_ids=collections.Counter();coords=[set() for _ in range(3)]
    classes=collections.Counter();fence_pairs=collections.Counter();class_margins=collections.defaultdict(list);count_changes=0
    prev_deep=None
    stream_hits=0;stream_async=0;stream_after=0;bitmap_hits=0;bitmap_async=0;bitmap_idle=0;cache_count=0;patch_count=0;dedup=0;third_patch=0;maxsprites=0;maxlag=0;overlap=0;front_writes=0;offscreen_writes=0
    cache_pages=set();current=None;last=rows[0];prev_complete=None;max_plan=0
    for r in rows:
        event=r['event']
        inirq=event in {'tick','hold','ovstage','reject','line','early','predeadline','prefault','late','top','pub','fence','ovdrop'}
        assert r['r15'] in ((1,2) if event=='end' else (1,) if inirq else (2,)),(name,event,r['vb'],r['r15'])
        assert r['cacheok']==r['sourcesok']==r['special']==1,(name,event,r['vb'])
        assert not any(r[k] for k in ('ovfault','ovdrops','overflow','holdbusy','holdcache','rejects','costrejects')),(name,event,r['vb'],{k:r[k] for k in ('ovfault','ovdrops','overflow','holdbusy','holdcache','rejects','costrejects')})
        assert r['r1']&64 and r['valid'][r['front']] and r['tags'][r['front']]==r['coarse'],(name,event,r['vb'])
        assert r['submits']>=r['completes'] and r['submits']-r['completes']<=1
        if r['build']:
            assert r['victim']!=r['front'] and not r['valid'][r['victim']] and r['valid'][r['source']] and r['source']!=r['victim']
        if event=='admit':
            assert not r['busy'] and not pending and not band and r['line']==0 and r['build']
            assert r['tags'][r['source']]==(r['target']-(1 if r['builddir']==1 else -1))%128
            assert r['edge']==mapping[(r['target']+(15 if r['builddir']==1 else 0))%128]
            current=tuple(r[k] for k in ('victim','target','source','builddir','edge'))
        elif event=='cancel':
            assert not r['busy'] and not pending and not band and current is not None
            current=None
        elif event=='band':
            assert not pending and not band and r['busy']==1 and r['streambuilt']==1
            assert current==tuple(r[k] for k in ('victim','target','source','builddir','edge'))
            assert 0<r['height']<=12 and r['line']+r['height']<=212
            expected,dd,third=patches_for(r);dedup+=dd;third_patch+=third
            assert r['patchcount']==len(expected)<=6 and [r[f'pa{i}'] for i in range(len(expected))]==expected,(name,r['vb'],expected)
            patch_count+=len(expected)
            band=dict(r,expected=expected,parts=[])
        elif event=='streamprep':
            assert pending and band and r['busy']==1 and r['part']==0 and r['height']>=3 and 2<=r['streambuilt']<=r['patchcount']+2
            if r['status']&1:stream_async+=1
            else:stream_after+=1
        elif event=='ovstage':
            assert not stage and not begin and not pending and not band and not control and not r['vb']%2 and r['ovpending']
            assert newxy(r)==position(r['vb'],edge)
            assert all(0<=x<=240 and (0<=y<=104 or 112<=y<=196) for x,y in newxy(r))
            assert sum(y>=112 for x,y in newxy(r)) in (1,2)
            assert (r['slot'],r['costmode'])==(255,8 if not dynamic_fences(r)[3] else 6)
            assert (r['earlyline'],r['predead'],r['premin'],r['presplit'])==dynamic_fences(r),(name,r['vb'],dynamic_fences(r))
            fence_pairs[(r['earlyline'],r['predead'])]+=1
            old,xy=receipt(r,r['ovpage'])
            back=sum(y>=112 for x,y in xy) if old else 0
            front=sum(y>=112 for x,y in newxy(r)) if r['ovload'] else 0
            classes[(back,front)]+=1
            assert r['valid'][r['ovpage']] and r['tags'][r['ovpage']]==r['ovcoarse']
            d=s11(r['desired']-r['display'])
            assert r['ovcam']==(r['display']+(1 if d>0 else -1 if d<0 else 0))%2048
            stage=r;ops=None;ovis=[];early=None;pre=None
        elif event=='plan':
            assert stage and not pending and not band and r['vb']==stage['vb']
            assert r['ovoldvalid']==receipt(r,r['ovpage'])[0]
            assert oldxy(r)==receipt(r,r['ovpage'])[1]
            m=merger(r)
            if m:
                assert (r['merge_mask'],r['merge_x'],r['merge_y'],r['merge_h'],r['merge_first'])==((1<<m[0])|(1<<m[1]),m[2],m[3],m[4],m[0])
            else:assert not r['merge_mask']
            pp,cc=plan(r);ops=pp[0]+pp[1]
            global_mode=stage['costmode']==8
            if global_mode:
                # Restore globally before any draw, stable actor identity, pair 0/1 atomic.
                restores=sorted((op for op in ops if op<8 or op==12),key=lambda op:(m[0] if op==12 else op&3,op))
                draws=sorted((op for op in ops if op in (8,9,10,13)),key=lambda op:0 if op==13 else op-8)
                ops=restores+draws
            full=allow_full and r['ovpage']!=r['ovfront'] and sum(cc)+r['earlyline']<=208
            assert r['costmode']==(8 if global_mode else 7 if full else 6)
            if full:pp=[ops,[]];cc=[sum(cc),0]
            assert r['cut']==len(pp[0]) and r['ovcount']==len(ops)<=9
            assert ops==[r[f'oa{i}'] for i in range(len(ops))],(name,r['vb'],ops)
            assert cc==[r['costearly'],r['costpre']] and cc[0]+r['earlyline']<=208 and cc[1]<=r['predead']
            assert r['prebuilt']==0;plan_costs.append(cc);max_plan=max(max_plan,len(ops))
        elif event=='early':
            assert stage and ops is not None and r['vb']==stage['vb'] and r['r19']==r['earlyline'] and r['r5']==(239 if r['earlyline']>=112 else 231)
            early=r
        elif event=='prebuild':
            assert stage and ops is not None and 0<r['prebuilt']<=len(ops)
            if r['busy']==1:
                assert pending and band and r['part']==0
                bitmap_async+=bool(r['status']&1);bitmap_idle+=not bool(r['status']&1)
            else:
                assert r['busy']==4 and begin and len(ovis)==r['cut'] and r['prebuilt']>r['cut']
                bitmap_idle+=1
        elif event=='ovbegin':
            assert stage and ops is not None and early and not begin and not pending and not band and r['vb']==stage['vb']
            assert r['busy']==2 and r['r19']==112
            begin=r
            front_writes+=r['ovpage']==r['front'];offscreen_writes+=r['ovpage']!=r['front']
        elif event=='prebegin':
            assert begin and prepub and not pending and r['vb']==begin['vb']+1 and r['phase']==2 and r['ovidx']==r['cut']
            pre=r
        elif event=='submit':
            assert not pending and r['active']
            if r['busy']==1:
                assert band and r['part']==len(band['parts'])
                assert tuple(r[k] for k in ('line','height','source','victim','target'))==tuple(band[k] for k in ('line','height','source','victim','target'))
                if r['part']>0:
                    assert prev_complete is not None
                    if r['part']<r['streambuilt']:
                        stream_hits+=1;stream_gaps.append(1000*(r['time']-prev_complete['time']))
            else:
                assert r['busy']==2 and begin and ops and r['ovidx']==len(ovis) and r['op']==ops[len(ovis)]
                phase=0 if len(ovis)<r['cut'] else 2
                assert r['phase']==phase and r['vb']==begin['vb']+(phase==2)
                i=r['op']&3
                if r['op']==12:
                    y,h=r['merge_y'],r['merge_h']
                    zone='upper' if y<112 else 'lower'
                    union_heights[(zone,h)]+=1
                    m=merger(r);assert m
                    old=oldxy(r);dy=old[m[1]][1]-old[m[0]][1]
                    union_orders[(zone,h,(dy>0)-(dy<0))]+=1
                elif r['op']==13:
                    y=min(newxy(r)[0][1],newxy(r)[1][1]);h=20
                else:y,h=(newxy(r) if r['op']&8 else oldxy(r))[i][1],16
                if phase==0:
                    if r['costmode'] in (7,8):
                        assert r['ovpage']!=r['front']==r['ovfront'] and r['r2']==31+32*r['front']
                    else:assert y+h<=r['presplit']
                    if y+h>r['earlyline']:
                        assert r['ovpage']!=r['front']==r['ovfront'] and r['r2']==31+32*r['front']
                else:assert y>=r['predead']+8
                if r['ovidx']<r['prebuilt']:bitmap_hits+=1
                opcounts[r['op']]+=1
            pending=r
        elif event=='complete':
            assert pending and not r['active'] and not r['status']&1 and r['busy']==pending['busy']
            if r['busy']==1:
                assert band and r['part']==pending['part']==len(band['parts'])
                band['parts'].append(r['part']);prev_complete=r
                if len(band['parts'])==2+len(band['expected']):
                    assert r['vb']==band['vb'],(name,r['vb'],band['vb'])
                    band_times.append(1000*(r['time']-band['time']))
                    if r['vb']+1 in tt:band_margins.append(1000*(tt[r['vb']+1]-r['time']))
                    band=None
            else:
                assert r['op']==pending['op'] and r['ovidx']==len(ovis)
                ovis.append(r['op'])
                if len(ovis)==r['cut'] and r['vb']+1 in tt:early_margins.append(1000*(tt[r['vb']+1]-r['time']))
            pending=None
        elif event=='ovdone':
            assert begin and not pending and not band and ovis==ops and not r['busy'] and not r['ovpending']
            assert receipt(r,r['ovpage'])==(r['ovload'],newxy(r))
            if r['costmode'] in (7,8):
                assert not pre and not prepub and r['vb']==begin['vb'] and r['phase']==0 and r['ovready'] and r['ovpage']!=r['front']==r['ovfront']
                assert not r['prearm'] and not r['active']
                full_done=r
                assert r['vb']+1 in tt
                full_records.append({'mode':r['costmode'],'tick':r['vb'],'old_dirty':r['ovoldvalid'],'cost':r['costearly'],'earlyline':r['earlyline'],'ops':r['ovcount'],'margin_ms':round(1000*(tt[r['vb']+1]-r['time']),6)})
            else:
                assert pre and prepub and r['vb']==begin['vb']+1 and r['phase']==2
                pre_times.append(1000*(r['time']-pre['time']))
                predone=r
            stage=None;ops=None;begin=None;prepub=None;pre=None
        elif event=='predeadline':
            assert predone and predone['vb']==r['vb'] and r['r19']==r['predead'] and r['r5']==(239 if r['predead']>=112 else 231) and not r['ovpending']
            margins.append(1000*(r['time']-predone['time']));assert margins[-1]>0
            predone=None
        elif event=='cache':
            assert not band and not pending and r['line']==212 and not r['build'] and r['valid'][r['victim']]
            assert not receipt(r,r['victim'])[0] and r['tags'][r['victim']]==r['target']
            cache_count+=1;cache_pages.add(r['target']);current=None
        elif event=='fence':
            assert not r['status']&1 and r['status']&64 and r['busy'] in (0,4)
            fences.append(r)
        elif event=='top':
            assert r['r5']==231 and r['status']&64
            tops.append(r)
        elif event=='pub':
            assert not r['status']&1 and r['busy'] in (0,4) and r['r2']==31+32*r['front'] and r['r18']==r['fine']&15 and r['r5']==231
            assert r['pubs']==len(pubs)+1 and abs(s11(r['display']-last['display']))<=1
            assert (r['coarse']*16+s8(r['fine']))%2048==r['display']
            if r['busy']==4:
                assert begin and not pending and len(ovis)==r['cut'] and r['pubtick']==r['vb']-1==begin['ovtick']
                prepub=r
            elif full_done:
                assert r['vb']==full_done['vb']+1 and r['pubtick']==full_done['ovtick'] and r['front']==full_done['ovpage'] and not r['prearm']
                assert receipt(r,r['front'])==(full_done['ovload'],newxy(full_done))
                full_done=None
            else:assert r['pubtick']==r['vb']
            want=sim[r['pubtick']]
            assert (r['pubdesired'],r['pubtarget'],r['puby'],r['pubload'])==(want[0],want[4],want[3],want[8])
            if r['pubload'] and not control:
                xy=position(r['pubtick'],edge)
                ds=tuple(i for i,(_,y) in enumerate(xy) if y>=112)
                for i in ds:deep_ids[i]+=1
                if prev_deep is not None and len(ds)!=prev_deep:count_changes+=1
                prev_deep=len(ds)
                for i,pos in enumerate(xy):coords[i].add(pos)
                overlap+=any(abs(x-u)<16 and abs(y-v)<16 for i,(x,y) in enumerate(xy) for u,v in xy[i+1:])
            lag=abs(s11(r['desired']-r['display']));maxlag=max(maxlag,lag);assert lag<=1
            mx=max_line_sprites(r);maxsprites=max(mx,maxsprites);assert mx<=8
            pubs.append(r);last=r
        elif event=='hold':
            assert r['pubs']==len(pubs) and r['display']==last['display'] and r['pubtick']==last['pubtick'] and r['r5']==231
            holds.append(r);maxlag=max(maxlag,abs(s11(r['desired']-r['display'])))
        elif event=='line':
            assert r['r5']==239 and r['r19']==112 and not r['status']&64
            lines.append(r)
    assert len(pubs)+len(holds)==n and rows[-1]['holds']==len(holds)==rows[-1]['holdpace']
    assert rows[-1]['cache']==cache_count and rows[-1]['prehits']==bitmap_hits and rows[-1]['streamhits']==stream_hits
    assert len(fences)==len(tops)==len(pubs)
    assert [r['vb'] for r in lines]==list(range(1,n+(rows[-1]['event']=='end' and rows[-1]['r5']==239)))
    if not quick:
        assert not pending and not band and not stage and not begin and not predone
        assert rows[-1]['patches']==patch_count
        assert rows[-1]['ovstarts']==rows[-1]['ovdones']==len(pre_times)+len(full_records) and len(pre_times)==len(margins)==rows[-1]['prestarts']==rows[-1]['predeadlines'] and not full_done
    else:
        assert rows[-1]['patches']<=patch_count
    if control:assert len(pubs)==n and not plan_costs
    else:
        assert len(pubs)==(182 if edge else 190 if quick else 1162),(name,len(pubs))
        assert set(deep_ids)=={0,1,2} and overlap and third_patch and bitmap_hits and stream_hits and max_plan>=7
        assert (1,2) in classes and (2,1) in classes if not quick else (1,2) in classes
        assert count_changes and len(fence_pairs)>8
    ranges={'light':(2,60),'heavy1':(80,360),'recovery1':(430,539),'heavy2':(560,860),'recovery2':(930,1099),'heavy3':(1120,1560),'recovery3':(1640,1800)}
    phases={}
    for k,(lo,hi) in ranges.items():
        hi=min(hi,n-2);sample=[r for r in pubs if lo<=r['vb']<=hi]
        if len(sample)<2:continue
        g=collections.Counter(b['vb']-a['vb'] for a,b in zip(sample,sample[1:]))
        assert set(g)==({2} if k.startswith('heavy') and not control else {1}),(name,k,g)
        phases[k]={'fps':round((len(sample)-1)/(sample[-1]['time']-sample[0]['time']),6),'gaps':dict(g)}
    captures=0;neg_bitmap=0;neg_split=0;individual_omissions=0
    bytick={r['vb']:r for r in pubs}
    for f in (p/'output').glob(name+'-*.bin'):
        suffix=f.stem[len(name)+1:]
        if not suffix.isdigit():continue
        tick=int(suffix);r=bytick[tick]
        data=f.read_bytes();actual=raster_from_capture(data,r);expected=independent_raster(r,control,edge=edge)
        assert actual==expected,(name,tick,sum(a!=b for a,b in zip(actual,expected)))
        if tick==129:
            assert raster_from_capture(data,r,split=180)!=expected;neg_split+=1
            if not control:
                assert independent_raster(r,control,True,edge=edge)!=expected;neg_bitmap+=1
                for a in range(3):
                    assert independent_raster(r,control,edge=edge,omitted_actor=a)!=expected,(name,tick,a)
                    individual_omissions+=1
            im=Image.frombytes('P',(256,212),actual);im.putpalette(palette+[0]*(768-len(palette)))
            im.resize((768,636),Image.Resampling.NEAREST).save(p/'output'/f'{name}-raster.png')
        captures+=1
    assert captures and neg_split and (control or neg_bitmap)
    pair_evidence=None
    if edge in ('pair','revisit'):
        pair_rows=[r for r in rows if r['event']=='submit' and r['busy']==2 and r['op']==13 and min(y for x,y in newxy(r)[:2])>=97]
        assert len(pair_rows)>=12 and {newxy(r)[0][1]<newxy(r)[1][1] for r in pair_rows}=={True,False}
        assert all(r['earlyline']==120 or (r['earlyline']==32 and r['costmode']==8 and not r['ovoldvalid'] and r['ovpage']!=r['ovfront']) for r in pair_rows)
        completed={r['vb']:r for r in rows if r['event']=='complete' and r['busy']==2 and r['op']==13}
        cross_margins=[1000*(tt[r['vb']+1]-completed[r['vb']]['time']) for r in pair_rows]
        assert min(cross_margins)>0
        pair_evidence={'composite_draws':opcounts[13],'crossing_draws':len(pair_rows),'source_orders':2,'crossing_min_margin_ms':round(min(cross_margins),6),'crossing_ticks':[r['vb'] for r in pair_rows]}
    revisit_evidence=None
    if edge in ('pair','revisit'):
        stages=[r for r in rows if r['event']=='ovstage' and r['earlyline']<r['presplit'] and r['presplit']==120]
        assert stages and any(r['vb']==146 for r in stages),[(r['vb'],r['front'],r['ovpage']) for r in stages]
        completed={r['vb']:r for r in rows if r['event']=='complete' and r['busy']==2 and r['phase']==0 and r['ovidx']==r['cut']-1}
        for r in stages:
            assert r['ovpage']!=r['front']==r['ovfront'] and r['earlyline']==64
        revisit_evidence=[{'tick':r['vb'],'front':r['front'],'target':r['ovpage'],'logical_cut':r['presplit'],'earlyline':r['earlyline'],'cost_early':completed[r['vb']]['costearly'],'margin_ms':round(1000*(tt[r['vb']+1]-completed[r['vb']]['time']),6)} for r in stages]
        if edge=='revisit':
            assert any(r['cost_early']+120>208 for r in revisit_evidence)
    if edge in ('pair','revisit','middle'):
        gl=[x for x in full_records if x['mode']==8 and not x['old_dirty']]
        assert [x['tick'] for x in gl]==[272 if edge=='middle' else 96],(name,gl)
        assert gl[0]['cost']==(144 if edge=='middle' else 108) and gl[0]['earlyline']==32 and gl[0]['margin_ms']>0
    if edge=='cross':
        gl=[x for x in full_records if x['mode']==8]
        assert [x['tick'] for x in gl]==[146] and gl[0]['old_dirty']
        gp=next(r for r in rows if r['event']=='plan' and r['costmode']==8)
        assert [gp[f'oa{i}'] for i in range(gp['ovcount'])]==[12,2,13,10]
        # Actual nominal conflict: old lower footprint intersects new upper.
        assert oldxy(gp)[2]==(160,112) and newxy(gp)[1]==(160,104)
    if edge=='middle':
        assert {112,120}<=set(x for x,y in fence_pairs)
        assert set(range(89,105))<=set(y for x,y in coords[0])
        assert all(('lower',h,1) in union_orders for h in (19,27)),union_orders
    if edge=='unions':
        assert all((zone,h) in union_heights for zone in ('upper','lower') for h in range(16,33)),union_heights
    def minimum(v):return round(min(v),6) if v else None
    return dict(full_evidence=full_records,full_transactions=len(full_records),min_full_margin_ms=minimum([x['margin_ms'] for x in full_records]),revisit_evidence=revisit_evidence,pair_evidence=pair_evidence,ticks=n,hz=round(hz,6),visual_publishes=len(pubs),bitmap_transactions=len(pre_times)+len(full_records),holds=len(holds),holdbusy=rows[-1]['holdbusy'],holdcache=rows[-1]['holdcache'],cache_builds=cache_count,cache_tags=len(cache_pages),physical_commands=rows[-1]['completes'],patches=rows[-1]['patches'],dedup_repairs=dedup,third_identity_repairs=third_patch,max_ops=max_plan,op_counts=dict(opcounts),union_heights={f'{z}:{h}':n for (z,h),n in union_heights.items()},union_orders={f'{z}:{h}:{o}':n for (z,h,o),n in union_orders.items()},deep_actor_counts=dict(deep_ids),zone_receipt_classes={f"{a}->{b}":n for (a,b),n in classes.items()},zone_count_changes=count_changes,early_lines=sorted({x for x,y in fence_pairs}),predeadlines=sorted({y for x,y in fence_pairs}),fence_pairs=len(fence_pairs),vertical_ranges=[(min(y for x,y in c),max(y for x,y in c)) if c else None for c in coords],overlap_publishes=overlap,positions=[len(c) for c in coords],front_transactions=front_writes,offscreen_transactions=offscreen_writes,stream_cache_hits=stream_hits,stream_async=stream_async,stream_after_ce=stream_after,bitmap_cache_hits=bitmap_hits,bitmap_async=bitmap_async,bitmap_idle=bitmap_idle,mean_cached_stream_gap_ms=round(statistics.mean(stream_gaps),6) if stream_gaps else None,min_stream_to_vblank_ms=minimum(band_margins),min_early_to_vblank_ms=minimum(early_margins),min_predeadline_margin_ms=minimum(margins),mean_band_ms=round(statistics.mean(band_times),6),worst_band_ms=round(max(band_times),6),worst_pre_ms=round(max(pre_times),6) if pre_times else None,peak_cost_lines=[max(c[i] for c in plan_costs) for i in (0,1)] if plan_costs else [],max_camera_lag_px=maxlag,max_sprites_per_line=maxsprites,split_irqs=len(lines),captures=captures,negative_bitmap_control=neg_bitmap,individual_actor_omission_controls=individual_omissions,negative_split_control=neg_split,phases=phases,rom_sha256=hashlib.sha256((p/'output'/f'{name}.rom').read_bytes()).hexdigest())

def signature(name):
    fields='vb ticks desired direction key y targetx score beep audio psg load'.split()
    return [tuple(r[k] for k in fields) for r in read(name) if r['event']=='tick']

if __name__=='__main__':
    import sys
    if '--quick' in sys.argv:
        for name,std,n,edge in [('multi-ntsc','ntsc',321,False),('multi-pal','pal',321,False),('edges','ntsc',305,True),('unions','ntsc',305,'unions'),('middle','ntsc',305,'middle')]:
            if len(signature(name))==n:print(name,validate(name,n,std,edge=edge,quick=True),flush=True)
        sys.exit()
    report={}
    for name,std,control in [('multi-pal','pal',False),('multi-ntsc','ntsc',False),('control-ntsc','ntsc',True),('multi-ascii8','ntsc',False)]:
        report[name]=validate(name,1800,std,control=control)
        print(name,report[name],flush=True)
    assert signature('multi-ntsc')==signature('multi-pal')==signature('control-ntsc')==signature('multi-ascii8')
    report['matched_route']={'ticks':1800,'identical':True,'profiles':4}
    report['edges']=validate('edges',305,'ntsc',edge=True,quick=True)
    assert signature('edges')==signature('multi-ntsc')[:305]
    print('edges',report['edges'],flush=True)
    report['unions']=validate('unions',305,'ntsc',edge='unions',quick=True)
    assert signature('unions')==signature('multi-ntsc')[:305]
    print('unions',report['unions'],flush=True)
    report['pair']=validate('pair',305,'ntsc',edge='pair',quick=True)
    assert signature('pair')==signature('multi-ntsc')[:305]
    print('pair',report['pair'],flush=True)
    report['revisit']=validate('revisit',305,'ntsc',edge='revisit',quick=True)
    assert signature('revisit')==signature('multi-ntsc')[:305]
    print('revisit',report['revisit'],flush=True)
    counter=read('revisit-disabled');rejs=[r for r in counter if r['event']=='costreject']
    assert [r['vb'] for r in rejs]==list(range(146,176,2))
    assert all(r['earlyline']==120 and r['costearly']==124 and not r['active'] and not r['busy'] and not r['ovpending'] for r in rejs)
    assert all(r['cacheok']==r['sourcesok']==r['special']==1 and not r['ovfault'] and not r['ovdrops'] for r in counter)
    assert not any(r['event'] in ('ovbegin','ovdone') and r['ovtick'] in range(146,176,2) for r in counter)
    assert signature('revisit-disabled')==signature('revisit')
    report['revisit-disabled']={'rejected_ticks':[r['vb'] for r in rejs],'publications':sum(r['event']=='pub' for r in counter),'native_signature_identical':True}
    for name,std in [('revisit-pal','pal'),('revisit-ascii8','ntsc')]:
        report[name]=validate(name,305,std,edge='revisit',quick=True)
        assert signature(name)==signature('revisit')
        print(name,report[name],flush=True)
    assert (p/'output/revisit-ascii8-bank.tsv').read_text()=='bank4\t1\n'
    assert (p/'output/revisit-ascii8.rom').read_bytes()[32768:33280]==mapping+bitmap
    report['full-disabled']=validate('full-disabled',321,'ntsc',quick=True,allow_full=False)
    assert signature('full-disabled')==signature('multi-ntsc')[:321]
    assert not report['full-disabled']['full_transactions']
    assert report['multi-ntsc']['full_transactions'] and report['multi-pal']['full_transactions'] and report['multi-ascii8']['full_transactions']
    report['cross']=validate('cross',305,'ntsc',edge='cross',quick=True)
    assert signature('cross')==signature('multi-ntsc')[:305]
    print('cross',report['cross'],flush=True)
    for name,std in [('cross-pal','pal'),('cross-ascii8','ntsc')]:
        report[name]=validate(name,305,std,edge='cross',quick=True)
        assert signature(name)==signature('cross')
        print(name,report[name],flush=True)
    assert (p/'output/cross-ascii8-bank.tsv').read_text()=='bank4\t1\n'
    assert (p/'output/cross-ascii8.rom').read_bytes()[32768:33280]==mapping+bitmap
    neg=read('cross-disabled');rejects=[r for r in neg if r['event']=='reject']
    assert [r['vb'] for r in rejects]==[146]
    assert all(r['cacheok']==r['sourcesok']==r['special']==1 and not r['ovfault'] and not r['ovdrops'] for r in neg)
    assert not any(r['event'] in ('ovstage','ovbegin','ovdone') and r['ovtick']==146 for r in neg)
    assert any(r['event']=='pub' and r['vb']==149 for r in neg)
    assert signature('cross-disabled')==signature('cross')
    report['cross-disabled']={'reject_tick':146,'recovered_at':149,'native_signature_identical':True}
    report['middle']=validate('middle',305,'ntsc',edge='middle',quick=True)
    assert signature('middle')==signature('multi-ntsc')[:305]
    print('middle',report['middle'],flush=True)
    for name,positive,tick in [('clean-disabled-pair','pair',96),('clean-disabled-middle','middle',272)]:
        rows=read(name)
        assert signature(name)==signature(positive)
        assert all(x['cacheok']==x['sourcesok']==x['special']==1 and not x['ovfault'] and not x['ovdrops'] and not x['rejects'] and not x['costrejects'] for x in rows)
        stage=next(x for x in rows if x['event']=='ovstage' and x['vb']==tick)
        assert stage['earlyline']==120 and stage['ovpage']!=stage['ovfront']
        assert any(x['event']=='prebegin' and x['ovtick']==tick for x in rows)
        assert any(x['event']=='ovdone' and x['vb']==tick+1 for x in rows)
        assert any(x['event']=='pub' and x['vb']==tick+1 for x in rows)
        assert sum(x['event']=='pub' for x in rows)==report[positive]['visual_publishes']
        captures=[f for f in (p/'output').glob(name+'-*.bin') if f.stem[len(name)+1:].isdigit()]
        assert captures
        for f in captures:
            assert f.read_bytes()==(p/'output'/(positive+f.name[len(name):])).read_bytes(),(name,f.name)
        report[name]={'tick':tick,'previous_earlyline':120,'deferred_phase':True,'native_signature_identical':True,'publications':sum(x['event']=='pub' for x in rows),'bit_identical_captures':len(captures)}
    covered=set(report['unions']['union_orders'])|set(report['middle']['union_orders'])
    assert all(f'{z}:{h}:{o}' in covered for z in ('upper','lower') for h in range(16,33) for o in ([0] if h==16 else [-1,1]))
    report['union_order_coverage']={'covered':66,'total':66}
    bounds=read('bad-bounds');rejects=[r for r in bounds if r['event']=='reject']
    assert [r['vb'] for r in rejects]==[112,114,116,200,208,224]
    gap=next(r for r in rejects if r['vb']==208)
    assert all(0<=x<=240 and (0<=y<=104 or 112<=y<=196) for x,y in newxy(gap))
    assert gap['earlyline']==120 and gap['premin']==120 and gap['premin']-8<gap['earlyline'] and not gap['active']
    assert all(r['cacheok']==r['sourcesok']==r['special']==1 and not r['ovfault'] and not r['ovdrops'] for r in bounds)
    assert not any(r['vb'] in {112,114,116,200,208,224} and r['event'] in ('ovstage','ovbegin','ovdone') for r in bounds)
    assert signature('bad-bounds')==signature('multi-ntsc')[:321]
    report['bad-bounds']={'rejected_ticks':[r['vb'] for r in rejects],'recovery':any(r['event']=='pub' and r['vb']==227 for r in bounds)}
    report['bad-bounds']['guarded_gap_rejection']={'tick':208,'earlyline':gap['earlyline'],'lower_top':gap['premin'],'raw_predeadline':gap['premin']-8}
    assert report['bad-bounds']['recovery']
    bad=read('bad-patch');violations=[r for r in bad if not r['cacheok']]
    assert violations and violations[0]['event']=='cache' and violations[0]['sourcesok']==violations[0]['special']==1
    report['bad-patch']={'first_failure_tick':violations[0]['vb'],'first_event':'cache'}
    badpre=read('bad-pre');faults=[r for r in badpre if r['event']=='prefault']
    assert len(faults)==1 and faults[0]['ovfault'] and not faults[0]['r1']&64
    report['bad-pre']={'first_fault_tick':faults[0]['vb'],'display_blanked':True}
    badsel=read('bad-status')
    badsel_rows=[r for r in badsel if not r['special']]
    assert badsel[-1]['event']=='end' and len(badsel_rows)==1
    r=badsel_rows[0]
    assert r['vb']==80 and r['r15']==1 and r['event'] in ('admit','cancel','plan','band') and not r['active']
    assert r['cacheok']==r['sourcesok']==1 and not r['ovfault']
    report['bad-status']={'first_failure_tick':r['vb'],'event':r['event'],'selector':r['r15'],'stopped_before_command':True}
    rom=(p/'output/multi-ascii8.rom').read_bytes()
    assert len(rom)==65536 and rom[32768:33280]==mapping+bitmap
    assert (p/'output/multi-ascii8-bank.tsv').read_text()=='bank4\t1\n'
    report['ascii8_bootstrap']={'verified_bytes':512,'bank':4}
    (p/'results.json').write_text(json.dumps(report,indent=2)+'\n')
    print('PASS: independent dynamic three-actor fences/plan/receipt/stream/pixel/raster, cadence and negative controls.')
