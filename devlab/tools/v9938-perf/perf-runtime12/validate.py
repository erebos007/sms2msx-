"""Independent rectangle coverage, ordered composition, cache routing and sprite/clock checks."""
from pathlib import Path
import collections,json,statistics,hashlib
p=Path(__file__).parent
schedule=json.loads((p/'schedules.json').read_text())['guarded']
quota=json.loads((p/'quota.json').read_text())
scene=json.loads((p/'scene.json').read_text())
names=[f'{profile}_{mode}_w{w}' for profile in ('sparse','overlap','dense') for mode in ('full','dirty','adapt9','model','footprint') for w in (64,256)]+['clustered']
def ms(a,b):return (float(b[1])-float(a[1]))*1000
def recipe(profile,g,cell,full):
    x,y,w,h=(0,0,256,212) if full else ((cell-1)%4*64,(cell-1)//4*53,64,53)
    result=[(x,y,w,h,17)]
    for ox,oy,ow,oh,c in scene[profile][g]:
        xs=max(x,ox);xe=min(x+w,ox+ow);ys=max(y,oy);ye=min(y+h,oy+oh)
        if xe>xs and ye>ys:result.append((xs,ys,xe-xs,ye-ys,17*c))
    return tuple(result)
report={}
for name in names:
    profile,mode=('overlap','dirty') if name=='clustered' else name.split('_')[:2]
    rows=[r.split('\t') for r in (p/'output'/f'{name}.tsv').read_text().splitlines()]
    by=collections.defaultdict(list)
    for r in rows:by[r[0]].append(r)
    assert rows[-1][0]=='done' and not by['fault'] and not by['timeout'],name
    assert len(by['init'])==len(by['arm'])==1 and len(by['frame'])==61 and len(by['line'])==72,name
    assert [int(r[2]) for r in by['frame']]==list(range(1,62))
    q=0; observed=0; epoch=False; tick=0; idx=None;prev=None;gaps=[];errors=[]
    current=None;lastgen=0;published=0;last_front=0
    started=flipped=sub=comp=skips=hits=fullframes=0;last_frame=None;ready=False;sprite=False;visited=0
    ages=[];flip_offsets=[];render_times=[];begin=None;tags=[[None]*16 for _ in range(2)];inflight=False
    ops=None; cursor=0; total_pixels=0; prep_times=[]; prep=None; admitted=0; page_snap=[None,None]
    for r in rows:
        event=r[0]; f,t,i,qi,fa,nl,r19,r23,r15=map(int,r[2:11])
        front,back,snap,last,flag,building,pending,band,display,logic,nstart,nflip,nskip,polls,active,nsub,ncomp,r2,ce,nhits,identity,r5,remain,overflow,fullflag,misses,costdirty,costfull=map(int,r[11:39])
        assert r15==0 and fa==0 and r23==0 and r2==(0x1f+32*front) and r5==7+8*front,(name,r)
        assert logic==f*3%256,(name,r)
        if event in ('frame','start','submit','cmd','ready','flip','done','sprite','hit','cell'):
            assert all(x=='1' for x in (r[39:42] if event=='cmd' else r[39:])),(name,event,r)
        if event=='frame':
            last_frame=r
            if epoch:
                assert observed==quota[q],(name,r,observed,q)
                q=(q+1)%262;observed=0
        elif event=='arm':
            assert not epoch and i==qi==nl==0 and t==tick;epoch=True
        elif event=='line':
            assert epoch and i==(0 if idx is None else (idx+1)%313),(name,r)
            tick+=1; observed+=1
            assert t==tick and nl==schedule['lines'][i] and r19==nl,(name,r)
            b=t%256
            assert list(map(int,r[39:]))==[b,b^85,(b+37)%256,t%16,(t+4)%16,(t+8)%16],(name,r)
            if prev is not None:
                gap=ms(prev,r);gaps.append(gap)
                dt=(schedule['times'][i]-schedule['times'][idx])%schedule['period_lines']
                errors.append(abs(gap-dt*0.063697))
            prev=r;idx=i
        elif event=='prepbegin':
            assert current is None and not ready and back!=front and front==last_front and building==active==flag==remain==0,(name,r)
            assert snap>lastgen and 0<=f-snap<=1 and last==snap,(name,r)
            skips+=snap-lastgen-1;lastgen=snap;current=snap;admitted+=1;visited=0;begin=r;prep=r;sprite=False
        elif event=='prepend':
            assert prep is not None and current==snap,(name,r)
            prep_times.append(ms(prep,r));prep=None
        elif event=='start':
            full=mode=='full' or bool(fullflag)
            ncell=1 if full else 16
            assert current==snap and prep is None and not ready and back!=front and front==last_front and building==1 and pending==ncell and band==active==flag==remain==0,(name,r)
            if mode.startswith('adapt') or mode=='model':
                dirty=[recipe(profile,snap,b,False) for b in range(1,17) if tags[back][b-1]!=recipe(profile,snap,b,False)]
                n=len(dirty)
                assert misses==n,(name,r,n)
                if mode=='model':
                    overhead=17 if name.endswith('256') else 6
                    cost=lambda rec:sum((op[2]*op[3]+63)//64+overhead for op in rec)
                    d=sum(map(cost,dirty));fullcost=cost(recipe(profile,snap,1,True))
                    assert (costdirty,costfull,fullflag)==(d,fullcost,d>=fullcost),(name,r,d,fullcost)
                else: assert fullflag==(n>=int(mode[5:])),(name,r,n)
            if mode=='footprint':
                old=page_snap[back]
                candidates=set(range(1,17))
                if old is not None:
                    candidates=set()
                    for obj0,obj1 in zip(scene[profile][old],scene[profile][snap]):
                        if obj0==obj1:continue
                        for ox,oy,ow,oh,c in (obj0,obj1):
                            for b in range(1,17):
                                x=(b-1)%4*64;y=(b-1)//4*53
                                if max(x,ox)<min(x+64,ox+ow) and max(y,oy)<min(y+53,oy+oh):candidates.add(b)
                assert misses==len(candidates) and fullflag==(len(candidates)>=8),(name,r,candidates)
            fullframes+=full;started+=1
            assert (nstart,nskip)==(started,skips)
        elif event in ('cell','hit'):
            visited+=1
            assert snap==current and back!=front and front==last_front and building==1 and not flag and band==visited and pending==ncell-visited and not inflight and ops is None,(name,r)
            want=recipe(profile,snap,band,full)
            if event=='hit':
                hits+=1
                assert not full and tags[back][band-1]==want and active==0 and nhits==hits and remain==0,(name,r)
            else:
                assert (full or mode=='footprint' or tags[back][band-1]!=want) and active==0 and remain==len(want),(name,r)
                if mode=='footprint' and not full:assert band in candidates
                ops=want;cursor=0
        elif event=='submit':
            sub+=1
            assert ops is not None and not inflight and snap==current and active==1 and nsub==sub and sub==comp+1 and remain==len(ops)-cursor,(name,r)
            inflight=True
        elif event=='cmd':
            comp+=1
            assert inflight and snap==current and ncomp==comp==sub and ce==active==0 and tuple(map(int,r[42:]))==ops[cursor],(name,r,ops,cursor)
            total_pixels+=ops[cursor][2]*ops[cursor][3]
            cursor+=1;inflight=False
            assert remain==len(ops)-cursor
            if not remain:
                if full:tags[back]=[recipe(profile,snap,b,False) for b in range(1,17)]
                else:tags[back][band-1]=ops
                ops=None
        elif event=='sprite':
            assert current==snap and visited==ncell and pending==active==ce==remain==0 and ops is None and not sprite and back!=front,(name,r)
            sprite=True
        elif event=='ready':
            assert snap==current and visited==ncell and sprite and not inflight and pending==active==building==ce==remain==0 and flag==1,(name,r)
            assert tags[back]==[recipe(profile,snap,b,False) for b in range(1,17)]
            page_snap[back]=snap;ready=True;render_times.append(ms(begin,r))
        elif event=='flip':
            assert ready and current==display==snap and display>published and front==back and front!=last_front and pending==active==ce==flag==building==0,(name,r)
            assert last_frame is not None and int(last_frame[2])==f and 0<=ms(last_frame,r)<0.2,(name,r)
            flip_offsets.append(ms(last_frame,r));ages.append(f-display)
            last_front=front;published=display;flipped+=1;current=None;ready=False
            assert nflip==flipped
        assert t==tick,(name,r)
    assert started==nstart and flipped==nflip and skips==nskip and sub==nsub and comp==ncomp and hits==nhits
    assert admitted==flipped+(current is not None) and started<=admitted<=started+1 and sub-comp in (0,1)
    assert min(gaps)>15 and max(errors)<0.4,(name,min(gaps),max(errors))
    assert overflow>0 if name=='clustered' else overflow==0,(name,overflow)
    elapsed=ms(by['frame'][0],by['frame'][-1])
    report[name]=dict(profile=profile,mode=mode,logical_updates=60,audio_ticks=tick,elapsed_ms=round(elapsed,6),published=flipped,started=started,full_admissions=fullframes,skipped_at_admission=skips,submitted=sub,completed=comp,cache_hits=hits,completed_pixels=total_pixels,final_display_generation=published,max_publish_age_vblanks=max(ages),effective_presentations_per_s=round(1000*flipped/elapsed,6),max_flip_offset_ms=round(max(flip_offsets),6),max_render_ms=round(max(render_times),6),mean_prep_ms=round(statistics.mean(prep_times),6),max_prep_ms=round(max(prep_times),6),polls=polls,max_audio_error_ms=round(max(errors),6),sprite_overflow_vblanks=overflow,rom_sha256=hashlib.sha256((p/'output'/f'{name}.rom').read_bytes()).hexdigest())
negative={}
for name in ('bad_shared','bad_erase','bad_footprint'):
    rows=[r.split('\t') for r in (p/'output'/f'{name}.tsv').read_text().splitlines()]
    assert rows[-1][0]=='done'
    failures=[r for r in rows if r[0] in ('frame','start','submit','cmd','ready','flip','done','sprite','hit','cell') and any(x!='1' for x in (r[39:42] if r[0]=='cmd' else r[39:]))]
    assert failures,name
    negative[name]={'first_failure_event':failures[0][0],'first_failure_frame':int(failures[0][2]),'violations':len(failures)}
(p/'results.json').write_text(json.dumps({'cases':report,'negative_controls':negative},indent=2)+'\n')
for n,r in report.items(): print(n,r['published'],r['completed'],r['cache_hits'],r['full_admissions'],r['effective_presentations_per_s'],r['sprite_overflow_vblanks'],r['mean_prep_ms'])
print('negative',negative)
print('PASS: 31 nominal scenarios and 3 negative controls detected.')
