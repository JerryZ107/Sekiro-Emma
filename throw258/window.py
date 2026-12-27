import sys, struct as s
from pathlib import Path
sys.path.insert(0,'.')
import timeline as t
src=Path('pauseonly/updated.tae').read_bytes()
b=t.b=bytearray(src)
_,(e,g,u,h,c,d,f,_)=t.anim(4100)
assert (c,d,f)==(44,27,60)
old=list(t.events(4100))
times=list(t.read('60f',u))
keys={36:122,38:86,39:79,40:78,43:5028}
assert all(int.from_bytes(bytes.fromhex(old[i][4])[:4],'little')==v for i,v in keys.items())
assert old[33][1:]==(304,2.3,2.4,'00000000fb000000')
assert [old[i][2] for i in keys]==[3.567,4.4,4.4,4.4,2.567]
# Reuse the vacated 3.5667 slot, keeping the original block size and sorted times.
new=sorted([v for j,v in enumerate(times) if j!=44]+[2.58])
s.pack_into('<60f',b,u,*new)
for i in range(c):
 for field in (0,8):
  off=e+i*24+field
  j=(t.read('Q',off)[0]-u)//4
  time=2.58 if i in keys and field==0 else times[j]
  s.pack_into('<Q',b,off,u+4*new.index(time))
assert b[:u]==src[:u] and b[e+c*24:]==src[e+c*24:]
for i in range(c):
 assert b[e+i*24+16:e+i*24+24]==src[e+i*24+16:e+i*24+24]
 for field in (0,8):
  off=e+i*24+field
  if i not in keys or field:
   assert t.read('f',t.read('Q',off)[0])==s.unpack_from('<f',src,s.unpack_from('<Q',src,off)[0])
expected=[(i,k,2.58 if i in keys else a,z,p) for i,k,a,z,p in old]
assert list(t.events(4100))==expected
print([expected[i] for i in (33,36,37,38,39,40,43)])
Path('throw258/updated.tae').write_bytes(b)
