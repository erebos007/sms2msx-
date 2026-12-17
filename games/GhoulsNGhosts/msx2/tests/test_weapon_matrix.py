"""Selector-only injection; compare original shot lists and live renderer data.
Does not qualify natural acquisition or weapon asset loading.
"""
from collections import Counter
from pathlib import Path
import sys
import hashlib
import tempfile
from test_charge_reference import Gear
from test_projectile_scanline import CAPTURE, entries, run_openmsx
from sprite_scanline import blocked_rows


def cells(raw):
    return [c for c in entries(raw,3,208) if 28 <= c[2] < 44]


def reference(rom, weapon, idle=8):
    with tempfile.TemporaryDirectory() as work:
        g = Gear(work, rom)
        try:
            g.step(360); g.button('press'); g.step(); g.button('release'); g.step(280)
            for i in range(150):
                a = g.read()
                if a[0x302] and a[0x31] == 0:
                    break
                g.step()
            else:
                raise AssertionError('game not reached')
            g.step(idle)
            g.tool('write_memory', area=g.ram, offset='0041', bytes=f'{weapon:02x}')
            result = {}
            for i in range(80):
                if i % 18 == 0:
                    g.button('press')
                if i % 18 == 3:
                    g.button('release')
                g.step(); a = g.read()
                assert a[0x41] == weapon
                result[i+1] = cells(a[0x200:0x2c0])
            return result
        finally:
            g.close()


def capture(rom, weapon):
    with tempfile.TemporaryDirectory() as name:
        w = Path(name)
        script = w/'shots.tcl'
        s = CAPTURE.replace('if {$tick%18==8}', f'if {{$tick==8}} {{debug write memory 0xc041 {weapon}}}\n if {{$tick%18==8}}')
        s = s.replace('puts $f [list $tick', 'puts $f [list [b 0xc041] $tick')
        script.write_text(s.replace('open trace', f'open {{{w}/trace}}'))
        run_openmsx(w, rom, script, 'ASCII8')
        return (w/'trace').read_text()


def audit(data, ref, weapon):
    stats = Counter()
    ids = set()
    errors = []
    for line in data.splitlines():
        selected,tick,charge,pose,cached,dx,dy,*rawdata = line.split()
        tick, dx, dy = int(tick), int(dx), int(dy)
        if tick < 9:
            continue
        assert int(selected) == weapon
        raw,src,ink,sat,sct,pat = map(bytes.fromhex,rawdata)
        attrs = list(entries(sat,4,216))
        shots = cells(raw)
        if tick-8 in ref:
            stats['reference_samples'] += 1
            if shots != ref[tick-8]:
                stats['reference_mismatch'] += 1
                errors.append((tick,'logic',shots,ref[tick-8]))
        used = set()
        for y,x,k in shots:
            ids.add(k)
            stats['cells'] += 1
            off = (k&254)*8
            mask = src[off:off+16]
            inks = bytes(v&15 for v in ink[off:off+16])
            matches = []
            for j,(sy,sx,p,_) in enumerate(attrs):
                if sy != (y+dy)%256:
                    continue
                for half in (0,1):
                    if (j,half) in used or (sx+8*half)%256 != (x+dx)%256:
                        continue
                    offset = p*8+half*16
                    colour = sct[j*16:j*16+16]
                    if pat[offset:offset+16] == mask and all(not m or c == v for m,c,v in zip(mask,colour,inks)):
                        matches.append((j,half,colour))
            if not matches:
                stats['missing'] += 1
                errors.append((tick,'renderer',y,x,k))
                continue
            j,half,colour = matches[0]
            used.add((j,half))
            stats['matched'] += 1
            stats['blocked_rows'] += len(blocked_rows(attrs,j,mask,colour))
        stats['publications'] += 1
    assert stats['reference_samples'] >= 20 and stats['cells'] > 0, (weapon,stats)
    return stats,sorted(ids),errors


if __name__ == '__main__':
    sms,cart,out = map(lambda x:Path(x).resolve(),sys.argv[1:4])
    assert hashlib.sha256(sms.read_bytes()).hexdigest() == '19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb'
    weapons = list(map(int,sys.argv[4:])) or list(range(6))
    failed = False
    for w in weapons:
        ref = reference(sms,w)
        data = capture(cart,w)
        (out/f'weapon-{w}.txt').write_text(data)
        (out/f'weapon-{w}-sms.txt').write_text('\n'.join(f'{k} {v}' for k,v in ref.items())+'\n')
        stats,ids,errors = audit(data,ref,w)
        print(w,dict(stats),'patterns',ids,'first errors',errors[:4],flush=True)
        if w == 1:
            # Diagnostic alignment for the GNG08C startup phase, not a game patch.
            aligned = reference(sms,w,idle=20)
            (out/'weapon-1-aligned-sms.txt').write_text('\n'.join(f'{k} {v}' for k,v in aligned.items())+'\n')
            a_stats,_,a_errors = audit(data,aligned,w)
            order_only = sum(e[1]=='logic' and sorted(e[2])==sorted(e[3]) for e in a_errors)
            print('weapon 1 phase-aligned:',dict(a_stats),'order-only',order_only,'of',len(a_errors),flush=True)
            errors = a_errors
        failed |= bool(errors)
    if failed:
        raise SystemExit(1)
