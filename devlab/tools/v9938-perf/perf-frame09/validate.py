"""Frame-level conservation, independent pixel oracle, VBlank-only flip and clock checks."""
from pathlib import Path
import collections,json,statistics,hashlib
p=Path(__file__).parent
schedule=json.loads((p/'schedules.json').read_text())['guarded']
quota=json.loads((p/'quota.json').read_text())
names=[f'{m}_b{b}_h{h}_w{w}' for m in ('oldest','latest') for b in (1,4) for h in (8,16,32) for w in (64,256)]
def ms(a,b):return (float(b[1])-float(a[1]))*1000
report={}
for name in names:
    mode,bands,height,work=name.split('_'); bands=int(bands[1:]);height=int(height[1:])
    rows=[r.split('\t') for r in (p/'output'/f'{name}.tsv').read_text().splitlines()]
    by=collections.defaultdict(list)
    for r in rows:by[r[0]].append(r)
    assert rows[-1][0]=='done' and not by['fault'] and not by['timeout'],name
    assert len(by['init'])==len(by['arm'])==1 and len(by['frame'])==121 and len(by['line'])==144,name
    assert [int(r[2]) for r in by['frame']]==list(range(1,122))
    q=0; observed=0; epoch=False; tick=0; idx=None;prev=None;gaps=[];errors=[]
    current=None; lastgen=0; published=0; last_front=0
    started=flipped=sub=comp=skips=0; last_frame=None; ready=False; band_sub=band_comp=0; ages=[]; flip_offsets=[]; render_times=[]; begin=None
    for r in rows:
        event=r[0]; f,t,i,qi,fa,nl,r19,r23,r15=map(int,r[2:11])
        front,back,snap,last,flag,building,pending,band,display,logic,nstart,nflip,nskip,polls,active,nsub,ncomp,r2,ce=map(int,r[11:30])
        assert r15==0 and fa==0 and r23==0 and r2==(0x1f+32*front),(name,r)
        assert logic==f*3%256,(name,r)
        if event in ('frame','start','submit','cmd','ready','flip','done'):
            assert all(x=='1' for x in r[30:]),(name,event,r)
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
            assert list(map(int,r[30:]))==[b,b^85,(b+37)%256,t%16,(t+4)%16,(t+8)%16],(name,r)
            if prev is not None:
                gap=ms(prev,r);gaps.append(gap)
                dt=(schedule['times'][i]-schedule['times'][idx])%schedule['period_lines']
                errors.append(abs(gap-dt*0.063697))
            prev=r;idx=i
        elif event=='start':
            assert current is None and not ready and back!=front and front==last_front and building==1 and pending==bands and band==active==flag==0,(name,r)
            assert snap>lastgen and snap<=f and last==snap and (snap==lastgen+1 if mode=='oldest' else snap==f),(name,r)
            skips+=snap-lastgen-1;lastgen=snap;current=snap;started+=1;band_sub=band_comp=0;begin=r
            assert (nstart,nskip)==(started,skips)
        elif event=='submit':
            sub+=1;band_sub+=1
            assert snap==current and back!=front and front==last_front and building==active==1 and not flag and band==band_sub and pending==bands-band_sub,(name,r)
            assert band_sub==band_comp+1 and sub==comp+1 and nsub==sub
        elif event=='cmd':
            comp+=1;band_comp+=1
            assert snap==current and band_comp==band_sub and ncomp==comp==sub and ce==active==0 and pending==bands-band_sub,(name,r)
        elif event=='ready':
            assert snap==current and band_comp==band_sub==bands and pending==active==building==ce==0 and flag==1,(name,r)
            ready=True;render_times.append(ms(begin,r))
        elif event=='flip':
            assert ready and current==display==snap and display>published and front==back and front!=last_front and pending==active==ce==flag==building==0,(name,r)
            assert last_frame is not None and int(last_frame[2])==f and 0<=ms(last_frame,r)<0.2,(name,r)
            flip_offsets.append(ms(last_frame,r));ages.append(f-display)
            last_front=front;published=display;flipped+=1;current=None;ready=False
            assert nflip==flipped
        assert t==tick,(name,r)
    assert started==nstart and flipped==nflip and skips==nskip and sub==nsub and comp==ncomp
    assert started==flipped+(current is not None) and sub-comp in (0,1)
    assert min(gaps)>15 and max(errors)<0.4,(name,min(gaps),max(errors))
    elapsed=ms(by['frame'][0],by['frame'][-1])
    report[name]=dict(mode=mode,bands=bands,height=height,work=int(work[1:]),logical_updates=120,audio_ticks=tick,elapsed_ms=round(elapsed,6),published=flipped,started=started,skipped_at_admission=skips,submitted=sub,completed=comp,unpublished_at_boundary=started-flipped,not_displayed_generations=120-flipped,final_display_generation=published,final_age_vblanks=120-published,mean_publish_age_vblanks=round(statistics.mean(ages),6),max_publish_age_vblanks=max(ages),effective_presentations_per_s=round(1000*flipped/elapsed,6),max_flip_offset_ms=round(max(flip_offsets),6),max_render_ms=round(max(render_times),6),polls=polls,max_audio_error_ms=round(max(errors),6),rom_sha256=hashlib.sha256((p/'output'/f'{name}.rom').read_bytes()).hexdigest())
# Negative controls: exact same fixture, intentional early-ready and wrong destination.
negative={}
for name in ('bad_ready','bad_front'):
    rows=[r.split('\t') for r in (p/'output'/f'{name}.tsv').read_text().splitlines()]
    assert rows[-1][0]=='done'
    failures=[r for r in rows if (r[0] in ('frame','start','submit','cmd','ready','flip','done') and any(x!='1' for x in r[30:])) or (r[0]=='submit' and r[11]==r[12]) or (r[0]=='flip' and (r[16]!='0' or r[17]!='0' or r[25]!='0' or r[29]!='0'))]
    assert failures,name
    negative[name]={'first_failure_event':failures[0][0],'first_failure_frame':int(failures[0][2]),'violations':len(failures)}
(p/'results.json').write_text(json.dumps({'cases':report,'negative_controls':negative},indent=2)+'\n')
for n,r in report.items():
    print(n,r['published'],r['mean_publish_age_vblanks'],r['max_publish_age_vblanks'],r['final_age_vblanks'],r['skipped_at_admission'],r['max_audio_error_ms'])
print('negative',negative)
print('PASS: 24 nominal scenarios; 2 negative controls detected.')
