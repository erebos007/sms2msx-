"""Independent page cache, band order, SAT/bitmap publication and audio verification."""
from pathlib import Path
import collections,json,statistics,hashlib
p=Path(__file__).parent
schedule=json.loads((p/'schedules.json').read_text())['guarded']
quota=json.loads((p/'quota.json').read_text())
scene=json.loads((p/'scene.json').read_text())
names=[f'{profile}_{mode}_h{h}_w{w}' for profile in ('sparse','mixed','dense') for mode in ('full','dirty') for h in (16,32) for w in (64,256)]+['external']
def ms(a,b):return (float(b[1])-float(a[1]))*1000
report={}
for name in names:
    profile,mode=('sparse','dirty') if name=='external' else name.split('_')[:2]
    rows=[r.split('\t') for r in (p/'output'/f'{name}.tsv').read_text().splitlines()]
    by=collections.defaultdict(list)
    for r in rows:by[r[0]].append(r)
    assert rows[-1][0]=='done' and not by['fault'] and not by['timeout'],name
    assert len(by['init'])==len(by['arm'])==1 and len(by['frame'])==121 and len(by['line'])==144,name
    assert [int(r[2]) for r in by['frame']]==list(range(1,122))
    q=0; observed=0; epoch=False; tick=0; idx=None;prev=None;gaps=[];errors=[]
    current=None;lastgen=0;published=0;last_front=0
    started=flipped=sub=comp=skips=hits=0;last_frame=None;ready=False;sprite=False;visited=0
    ages=[];flip_offsets=[];render_times=[];begin=None;tags=[[None]*4 for _ in range(2)];inflight=None
    for r in rows:
        event=r[0]; f,t,i,qi,fa,nl,r19,r23,r15=map(int,r[2:11])
        front,back,snap,last,flag,building,pending,band,display,logic,nstart,nflip,nskip,polls,active,nsub,ncomp,r2,ce,nhits,identity,r5=map(int,r[11:33])
        assert r15==0 and fa==0 and r23==0 and r2==(0x1f+32*front) and r5==7+8*front,(name,r)
        assert logic==f*3%256,(name,r)
        if event in ('frame','start','submit','cmd','ready','flip','done','sprite','hit','external'):
            assert all(x=='1' for x in r[33:]),(name,event,r)
        if event=='frame':
            last_frame=r
            if epoch:
                assert observed==quota[q],(name,r,observed,q)
                q=(q+1)%262;observed=0
        elif event=='arm':
            assert not epoch and i==qi==nl==0 and t==tick
            epoch=True
        elif event=='line':
            assert epoch and i==(0 if idx is None else (idx+1)%313),(name,r)
            tick+=1; observed+=1
            assert t==tick and nl==schedule['lines'][i] and r19==nl,(name,r)
            b=t%256
            assert list(map(int,r[33:]))==[b,b^85,(b+37)%256,t%16,(t+4)%16,(t+8)%16],(name,r)
            if prev is not None:
                gap=ms(prev,r);gaps.append(gap)
                dt=(schedule['times'][i]-schedule['times'][idx])%schedule['period_lines']
                errors.append(abs(gap-dt*0.063697))
            prev=r;idx=i
        elif event=='start':
            assert current is None and not ready and back!=front and front==last_front and building==1 and pending==4 and band==active==flag==0,(name,r)
            assert snap>lastgen and snap==f and last==snap,(name,r)
            skips+=snap-lastgen-1;lastgen=snap;current=snap;started+=1;visited=0;begin=r;sprite=False
            assert (nstart,nskip)==(started,skips)
        elif event=='external':
            assert name=='external' and current==snap and visited==0 and active==0 and back!=front
            tags[back][0]=None
        elif event in ('submit','hit'):
            visited+=1
            assert snap==current and back!=front and front==last_front and building==1 and not flag and band==visited and pending==4-visited and inflight is None,(name,r)
            want=scene[profile][snap][band-1]
            assert identity==want,(name,r)
            if event=='hit':
                hits+=1
                assert mode=='dirty' and tags[back][band-1]==want and active==0 and nhits==hits,(name,r)
            else:
                sub+=1
                assert (mode=='full' or tags[back][band-1]!=want) and active==1 and nsub==sub and sub==comp+1,(name,r)
                inflight=(back,band-1,want)
        elif event=='cmd':
            comp+=1
            assert snap==current and ncomp==comp==sub and ce==active==0 and inflight==(back,band-1,identity),(name,r)
            tags[back][band-1]=identity;inflight=None
        elif event=='sprite':
            assert current==snap and visited==4 and pending==active==ce==0 and not sprite and back!=front,(name,r)
            sprite=True
        elif event=='ready':
            assert snap==current and visited==4 and sprite and inflight is None and pending==active==building==ce==0 and flag==1,(name,r)
            assert tags[back]==scene[profile][snap],(name,r)
            ready=True;render_times.append(ms(begin,r))
        elif event=='flip':
            assert ready and current==display==snap and display>published and front==back and front!=last_front and pending==active==ce==flag==building==0,(name,r)
            assert last_frame is not None and int(last_frame[2])==f and 0<=ms(last_frame,r)<0.2,(name,r)
            flip_offsets.append(ms(last_frame,r));ages.append(f-display)
            last_front=front;published=display;flipped+=1;current=None;ready=False
            assert nflip==flipped
        assert t==tick,(name,r)
    assert started==nstart and flipped==nflip and skips==nskip and sub==nsub and comp==ncomp and hits==nhits
    assert started==flipped+(current is not None) and sub-comp in (0,1)
    assert min(gaps)>15 and max(errors)<0.4,(name,min(gaps),max(errors))
    assert len(by['external'])==(name=='external')
    elapsed=ms(by['frame'][0],by['frame'][-1])
    report[name]=dict(profile=profile,mode=mode,logical_updates=120,audio_ticks=tick,elapsed_ms=round(elapsed,6),published=flipped,started=started,skipped_at_admission=skips,submitted=sub,completed=comp,cache_hits=hits,cache_hit_ratio=round(hits/(hits+sub),6),unpublished_at_boundary=started-flipped,final_display_generation=published,final_age_vblanks=120-published,mean_publish_age_vblanks=round(statistics.mean(ages),6),max_publish_age_vblanks=max(ages),effective_presentations_per_s=round(1000*flipped/elapsed,6),max_flip_offset_ms=round(max(flip_offsets),6),max_render_ms=round(max(render_times),6),polls=polls,max_audio_error_ms=round(max(errors),6),rom_sha256=hashlib.sha256((p/'output'/f'{name}.rom').read_bytes()).hexdigest())
negative={}
for name in ('bad_shared','bad_sat','bad_invalidate'):
    rows=[r.split('\t') for r in (p/'output'/f'{name}.tsv').read_text().splitlines()]
    assert rows[-1][0]=='done'
    failures=[r for r in rows if r[0] in ('frame','start','submit','cmd','ready','flip','done','sprite','hit','external') and any(x!='1' for x in r[33:])]
    assert failures,name
    assert failures[0][0]=={'bad_shared':'hit','bad_sat':'flip','bad_invalidate':'hit'}[name],(name,failures[0])
    if name=='bad_invalidate':
        inject=next(r for r in rows if r[0]=='external')
        assert inject[33:]==['1','1'],(name,inject)
    negative[name]={'first_failure_event':failures[0][0],'first_failure_frame':int(failures[0][2]),'violations':len(failures)}
(p/'results.json').write_text(json.dumps({'cases':report,'negative_controls':negative},indent=2)+'\n')
for n,r in report.items(): print(n,r['published'],r['completed'],r['cache_hits'],r['effective_presentations_per_s'],r['max_publish_age_vblanks'],r['max_audio_error_ms'])
print('negative',negative)
print('PASS: 25 nominal scenarios and 3 negative controls detected.')
