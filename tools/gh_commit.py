#!/usr/bin/env python3
"""gh_commit.py : prepare et verifie un commit multi-fichiers pour le depot SMS2MSX.

Trois usages :
  1. payload : produit des lots JSON prets pour l'outil `push_files` d'un connecteur GitHub (MCP) ;
  2. api     : cree le commit directement via l'API REST (variable GITHUB_TOKEN), binaires compris ;
  3. check   : compare les SHA git locaux (blob) avec ceux du depot (pas de reseau : lit un JSON {chemin: sha}).

Exemples :
  python3 tools/gh_commit.py payload --repo erebos007/sms2msx- --branch work/ninja-gaiden \
      -m "v6 : couleurs fixes de Ryu" -f build/x.py=games/NinjaGaiden/tools/x.py -f docs/NOTE.md
  python3 tools/gh_commit.py api --repo erebos007/sms2msx- --branch work/ninja-gaiden -m "..." -f a=b
  python3 tools/gh_commit.py check --expected lots/commit_1.sha.json --remote sha_depot.json

-f LOCAL[=CHEMIN_DEPOT] : sans `=`, le chemin depot est le chemin local relatif.
--list FICHIER : un `LOCAL[=CHEMIN_DEPOT]` par ligne (lignes vides et `#` ignorees).
Regles : refuse les fichiers dont le nom suggere un secret (.env, cle, jeton), les ROM/binaires en mode
payload (texte UTF-8 uniquement) et les lots depassant --max-bytes (defaut 60000 octets de contenu).
"""
import argparse, base64, hashlib, json, os, re, sys, urllib.request

SECRET = re.compile(r'(^|/)(\.env|id_rsa|.*\.pem|.*\.key|.*token.*|.*secret.*|.*password.*)$', re.I)

def blob_sha(data: bytes) -> str:
    return hashlib.sha1(b'blob %d\0' % len(data) + data).hexdigest()

def parse_specs(specs, list_file):
    items = list(specs or [])
    if list_file:
        items += [l.strip() for l in open(list_file, encoding='utf-8') if l.strip() and not l.startswith('#')]
    out = []
    for s in items:
        local, _, dest = s.partition('=')
        dest = (dest or os.path.relpath(local)).replace(os.sep, '/')
        if SECRET.search(dest) or SECRET.search(local):
            sys.exit(f'refuse : nom de fichier sensible ({local})')
        if not os.path.isfile(local):
            sys.exit(f'introuvable : {local}')
        out.append((local, dest))
    if not out:
        sys.exit('aucun fichier')
    dups = {d for _, d in out if [x for _, x in out].count(d) > 1}
    if dups:
        sys.exit(f'chemins depot en double : {sorted(dups)}')
    return out

def cmd_payload(a):
    files = parse_specs(a.f, a.list)
    lots, cur, size = [], [], 0
    for local, dest in files:
        raw = open(local, 'rb').read()
        try:
            text = raw.decode('utf-8')
        except UnicodeDecodeError:
            sys.exit(f'{local} : binaire, utiliser le mode api')
        if len(raw) > a.max_bytes:
            sys.exit(f'{local} : {len(raw)} octets > --max-bytes ; utiliser le mode api')
        if cur and size + len(raw) > a.max_bytes:
            lots.append(cur); cur, size = [], 0
        cur.append({'path': dest, 'content': text, 'sha': blob_sha(raw)}); size += len(raw)
    lots.append(cur)
    os.makedirs(a.out, exist_ok=True)
    owner, repo = a.repo.split('/', 1)
    for i, lot in enumerate(lots, 1):
        msg = a.m + (f' ({i}/{len(lots)})' if len(lots) > 1 else '')
        payload = {'owner': owner, 'repo': repo, 'branch': a.branch, 'message': msg,
                   'files': [{'path': f['path'], 'content': f['content']} for f in lot]}
        p = os.path.join(a.out, f'commit_{i}.json')
        json.dump(payload, open(p, 'w', encoding='utf-8'), ensure_ascii=False)
        json.dump({f['path']: f['sha'] for f in lot}, open(os.path.join(a.out, f'commit_{i}.sha.json'), 'w'), indent=1)
        print(p, [f['path'] for f in lot])

def api(method, url, token, body=None):
    req = urllib.request.Request(url, method=method, data=json.dumps(body).encode() if body is not None else None,
                                 headers={'Authorization': f'Bearer {token}', 'Accept': 'application/vnd.github+json'})
    with urllib.request.urlopen(req) as r:
        return json.load(r)

def cmd_api(a):
    token = os.environ.get('GITHUB_TOKEN') or sys.exit('GITHUB_TOKEN absent')
    files = parse_specs(a.f, a.list)
    base = f'https://api.github.com/repos/{a.repo}'
    ref = api('GET', f'{base}/git/ref/heads/{a.branch}', token)
    parent = ref['object']['sha']
    tree_base = api('GET', f'{base}/git/commits/{parent}', token)['tree']['sha']
    entries = []
    for local, dest in files:
        raw = open(local, 'rb').read()
        b = api('POST', f'{base}/git/blobs', token, {'content': base64.b64encode(raw).decode(), 'encoding': 'base64'})
        assert b['sha'] == blob_sha(raw)
        entries.append({'path': dest, 'mode': '100644', 'type': 'blob', 'sha': b['sha']})
    tree = api('POST', f'{base}/git/trees', token, {'base_tree': tree_base, 'tree': entries})
    commit = api('POST', f'{base}/git/commits', token, {'message': a.m, 'tree': tree['sha'], 'parents': [parent]})
    api('PATCH', f'{base}/git/refs/heads/{a.branch}', token, {'sha': commit['sha']})
    print('commit', commit['sha'])

def cmd_check(a):
    exp = json.load(open(a.expected)); rem = json.load(open(a.remote)); bad = 0
    for path, sha in exp.items():
        ok = rem.get(path) == sha
        bad += not ok
        print(('OK  ' if ok else 'ECART'), path, sha[:10], '' if ok else f'depot={str(rem.get(path))[:10]}')
    sys.exit(1 if bad else 0)

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest='cmd', required=True)
    for name, fn in (('payload', cmd_payload), ('api', cmd_api)):
        p = sp.add_parser(name); p.set_defaults(fn=fn)
        p.add_argument('--repo', required=True, help='proprietaire/depot'); p.add_argument('--branch', required=True)
        p.add_argument('-m', required=True, help='message de commit'); p.add_argument('-f', action='append')
        p.add_argument('--list'); p.add_argument('--out', default='lots'); p.add_argument('--max-bytes', type=int, default=60000)
    c = sp.add_parser('check'); c.set_defaults(fn=cmd_check)
    c.add_argument('--expected', required=True); c.add_argument('--remote', required=True)
    a = ap.parse_args(); a.fn(a)

if __name__ == '__main__':
    main()
