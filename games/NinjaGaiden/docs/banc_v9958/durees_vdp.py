import collections
L=[l.split() for l in open('log.txt') if not l.startswith('shot')]
L=[(int(a),float(b)) for a,b in L]
D=collections.defaultdict(list)
for (a,t),(b,u) in zip(L,L[1:]):D[a,b].append((u-t)*1000)
for k,v in D.items():
  if k[0]<21 and k[1]<21:print(k,['%.2f'%x for x in v])
