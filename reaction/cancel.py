import timeline as t
from pathlib import Path
t.b=bytearray(Path('breath/updated.tae').read_bytes())
e,g,u,h,c,d,f,_=t.anim(3040)[1]
assert t.read('f',u)[0]==0
changed=0
for i,kind,start,end,param in t.events(3040):
 if kind==0 and int.from_bytes(bytes.fromhex(param)[:4],'little') in (122,73,23,86,79,78):
  assert start==2 and end>2
  t.s.pack_into('<Q',t.b,e+i*24,u)
  changed+=1
assert changed==6
assert list(t.events(3040))[0][2:4]==list(t.events(3040))[-1][2:4]==(1.024,1.072)
Path('reaction/updated.tae').write_bytes(t.b)
