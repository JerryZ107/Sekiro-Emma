import timeline as t,struct as s
from pathlib import Path
d=Path('breath3')
b=bytearray(Path('breath/breath.hkx').read_bytes())
one=Path('v5/short.hkx').read_bytes()
assert [i for i in range(0,len(b),4) if b[i:i+4]!=one[i:i+4]]==[276,328,332,336,51808]
for i in [276,328,332,336,51808]:
 v=s.unpack_from('<f',b,i)[0]
 s.pack_into('<f',b,i,v/1.5 if i==332 else v*1.5)
assert s.unpack_from('<f',b,276)[0]==s.unpack_from('<f',b,51808)[0]==3
assert abs(s.unpack_from('<f',b,336)[0]*125-3)<1e-6
(d/'breath.hkx').write_bytes(b)
t.b=bytearray(Path('drawcut/updated.tae').read_bytes())
e,g,u,h,c,_,f,_=t.anim(3040)[1]
assert c==30
for i in range(f):
 p=u+4*i
 v=t.read('f',p)[0]
 # Keep the recovery cue and its accompanying events together.
 s.pack_into('<f',t.b,p,v*1.5 if v<1.0239 else v+1)
events=list(t.events(3040))
assert events[0][2:4]==events[-1][2:4]==(2.024,2.072)
assert all(x[2:4]==(0,3.128) for x in events[4:7])
assert all(x[2]==3 for x in events[7:10])
assert all(x[2]<=x[3] for x in events)
(d/'updated.tae').write_bytes(t.b)
