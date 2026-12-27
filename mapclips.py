exec(open("behavior.py").read().split("def put")[0])
from collections import defaultdict
from bisect import bisect_right
import re
offs=sorted((o,i) for i,(_,o,n) in enumerate(I))
rev=defaultdict(set); strings={}
for l in P.values():
 for x in l:
  i=offs[bisect_right(offs,(x,99999))-1][1]
  j=s.unpack_from("<I",D,x)[0]
  if j:rev[j].add(i)
  if j<len(I) and I[j][2]<150:
   v=data(j,I[j][2]).rstrip(bytes(1))
   if re.fullmatch(rb'[a-zA-Z0-9_]{3,}',v):strings[i]=v.decode()
for i,name in strings.items():
 if not re.fullmatch('a..._......',name):continue
 q={i}; seen=set()
 for depth in range(8):
  labels=[strings[x] for x in q if x in strings and not strings[x].startswith("a0")]
  if labels:print(name,depth,*labels);break
  seen.update(q);q={y for x in q for y in rev[x]}-seen
 else:print(name,'?')
