"""GNG13D: offline best-case page selection (not a predictor or runtime).
Usage: test_page_policy.py BASE_ROM CAPTURE_PREFIX OUTPUT
Generate exact page choices minimizing shifts then edge upload bytes, with
front reuse allowed only if its bitmap already equals the requested bitmap.
"""
from collections import Counter
from pathlib import Path
import os
import sys
from test_dirty_residency import run, read_page


def policy(requests, initial, npage):
    pgs=list(range(4-npage,4))
    state=((initial[0],)*npage,pgs.index(2))
    states={state:(0,0)}
    history=[]
    for i,(origin,bitmap) in enumerate(requests):
        previous=initial if i==0 else requests[i-1]
        new={};parents={}
        for state,cost in states.items():
            origins,front=state
            for target in range(npage):
                if target==front and previous!=(origin,bitmap):
                    continue
                delta=abs(origins[target]-origin)
                updated=list(origins);updated[target]=origin
                nextstate=(tuple(updated),target)
                candidate=(cost[0]+bool(delta),cost[1]+min(24576,delta*96))
                if nextstate not in new or candidate<new[nextstate]:
                    new[nextstate]=candidate;parents[nextstate]=state
        states=new;history.append(parents)
    state=min(states,key=states.get);cost=states[state];path=[]
    for parents in reversed(history):
        path.append(pgs[state[1]]);state=parents[state]
    path.reverse()
    print(npage,'ideal changes/edge bytes',cost,'pages',dict(Counter(path)),
          'same front',sum(a==b for a,b in zip([2]+path,path)))
    return cost,path


def main(rom,capture,out):
    assert 'NPAGE' not in os.environ and 'PAGE_POLICY' not in os.environ and 'FRONT_REUSE' not in os.environ
    jobs,_=run(rom,capture)
    requests=[(j[3],j[5]) for j in jobs]
    initial=(requests[0][0],read_page(rom,requests[0][0]))
    assert len(requests)==169
    print('equal to preceding visible bitmap:',sum(a==b for a,b in zip([initial]+requests,requests)))
    out.mkdir(parents=True,exist_ok=True)
    for n,expected in ((2,(37,66048)),(3,(34,82944))):
        cost,path=policy(requests,initial,n)
        assert cost==expected,(n,cost)
        (out/f'ideal{n}.txt').write_text('\n'.join(map(str,path))+'\n')


if __name__=='__main__':
    main(Path(sys.argv[1]).read_bytes(),Path(sys.argv[2]),Path(sys.argv[3]))
