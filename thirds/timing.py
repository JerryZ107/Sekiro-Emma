import timeline as t
from pathlib import Path
src=Path('sheath3060/updated.tae').read_bytes()
t.b=bytearray(src)
e,g,u,h,c,d,f,_=t.anim(3040)[1]
# Keep the native event data but move both one-shot effects beyond the clip.
times=t.read('f'*f,u)
assert times[-2]>3 and times[-1]>times[-2]
for i,effect in [(0,300200),(29,106066)]:
 a,b,p=t.read('QQQ',e+24*i)
 assert t.read('I',p)[0]==401 and t.read('I',p+16)[0]==effect
 t.s.pack_into('<QQ',t.b,e+24*i,u+4*(f-2),u+4*(f-1))
assert all(a>3 for _,k,a,z,p in t.events(3040) if k==401)
assert all(x==y or any(e+24*i<=j<e+24*i+16 for i in (0,29)) for j,(x,y) in enumerate(zip(src,t.b)))
Path('thirds/updated.tae').write_bytes(t.b)
