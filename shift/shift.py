from pathlib import Path
import sys
sys.path.insert(0,str(Path.cwd()))
import timeline as t
t.b=Path('hold/updated.tae').read_bytes()
orig=list(t.events(3061))
t.b=bytearray(Path('quick/updated.tae').read_bytes())
e,g,u,h,c,d,f,_=t.anim(3061)[1]
times=t.read(str(f)+'f',u)
assert orig[58][1:4]==(131,1.133,1.233)
t.s.pack_into('<Q',t.b,e+58*24,u+4*next(i for i,x in enumerate(times) if abs(x-.6)<1e-6))
n=0
for i,k,a,z,p in t.events(3061):
 _,_,oa,oz,_=orig[i]
 if k in (128,131,112,792,96,1,67):
  delta=32/60 if oa>.6 else 0
  assert abs(a-oa+delta)<.001 and abs(z-oz+delta)<.001,(i,a,z)
  n+=int(delta>0)
print(n,'shifted events verified')
Path('shift/updated.tae').write_bytes(t.b)
