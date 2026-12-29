from pathlib import Path
from io import BytesIO
def children(b):
 f=BytesIO(b);f.seek(22)
 def num(n=4):return int.from_bytes(f.read(n),'little')
 def string():f.read(num(8))
 def func():
  start=f.tell()
  string();f.read(8)
  f.read(num()*4)
  for _ in range(num()):string();f.read(8)
  for _ in range(num()):string()
  for _ in range(num()):
   k=num(1)
   if k==4:string()
   elif k==3:f.read(8)
   else:assert k==0
  subs=[func() for _ in range(num())]
  f.read(num()*4)
  return start,f.tell(),subs
 _,end,subs=func();assert end==len(b)
 return subs
b=Path('740000_battle.lua').read_bytes()
p=Path('route60/ai.luac').read_bytes()
assert b[:22]==p[:22]
i,j,_=children(b)[37]
u,v,_=children(p)[0]
assert int.from_bytes(b[i+8:i+12],'little')==1442 and b[i:i+8]==p[u:u+8]==bytes(8)
a,z,_=children(b)[36]
assert z==i and int.from_bytes(b[a+8:a+12],'little')==1272
x,y,[(m,n,_)]=children(p)[1]
assert p[m:m+8]==bytes(8)
aa,az,_=children(b)[1]
ax,ay,[(am,an,_)]=children(p)[2]
assert int.from_bytes(b[aa+8:aa+12],'little')==91 and p[am:am+8]==bytes(8)
out=b[:aa]+p[ax:am]+b[aa:az]+p[an:ay]+b[az:a]+p[x:m]+b[a:z]+p[n:y]+p[u:v]+b[j:]
# Wrap the original Kengeki09 so its optional breath respects the same gate.
start,end,_=children(out)[49]
assert int.from_bytes(out[start+8:start+12],'little')==1964
u,v,[(m,n,_)]=children(p)[5]
out=out[:start]+p[u:m]+out[start:end]+p[n:v]+out[end:]
start,end,_=children(out)[68]
assert int.from_bytes(out[start+8:start+12],'little')==2182
u,v,_=children(p)[3]
out=bytearray(out[:start]+p[u:v]+out[end:])
# REGISTER_GOAL_NO_UPDATE(goal, false) enables the battle update callback.
k=len(out)-219*4+6*4
assert out[k:k+8].hex()=='0280000259800100'
out[k+1]=0
assert len(children(out))==70
Path('route60/ai.lua').write_bytes(out)
logic=Path('740000_logic.lua').read_bytes()
assert logic[:22]==p[:22]
start,end,_=children(logic)[1]
u,v,[(a,z,_)]=children(p)[4]
assert int.from_bytes(logic[start+8:start+12],'little')==43
patched=logic[:start]+p[u:a]+logic[start:end]+p[z:v]+logic[end:]
assert len(children(patched))==2
Path('route60/logic.lua').write_bytes(patched)
