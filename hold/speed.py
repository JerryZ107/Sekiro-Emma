import struct as s
from pathlib import Path
b=bytearray(Path('../quick/dance.hkx').read_bytes())
import numpy as np
from scipy.interpolate import BSpline
def decode(x):
 v=int.from_bytes(x,'little')
 q=[(((v>>i)&4095)-2047)*2**.5/4094 for i in (0,12,24)]
 q.insert((v>>36)&3,(-1 if v>>38&1 else 1)*max(0,1-sum(t*t for t in q))**.5)
 return q
def encode(q):
 q=q/np.linalg.norm(q)
 k=int(np.argmax(abs(q)))
 v=(k<<36)|(int(q[k]<0)<<38)
 for i,u in enumerate(np.delete(q,k)):v|=round(u*4094/2**.5+2047)<<(12*i)
 return v.to_bytes(5,'little')
def block(raw,cut):
 out=bytearray(raw[:664]);i=664
 for j in range(166):
  q,*flags=raw[j*4:j*4+4];assert q==69
  for k,f in enumerate(flags):
   rot=k==1
   if f>>4:
    n,d=s.unpack_from('<HB',raw,i);n+=1;i+=3
    assert d in (1,2,3),(j,k,i,n,d)
    knots=list(raw[i:i+n+d+1]);i+=n+d+1
    assert knots==sorted(knots) and knots[0]==knots[1]==0 and knots[-1]==knots[-2]
    bounds=b''
    if not rot:
     i+=-i%4
     size=(f>>4).bit_count()*8+(f&7).bit_count()*4
     bounds=raw[i:i+size];i+=size
    stride=5 if rot else (f>>4).bit_count()*2
    data=raw[i:i+n*stride];i+=n*stride
    if cut:
     def unpack(data):
      return np.array([decode(data[l:l+5]) for l in range(0,len(data),5)]) if rot else np.frombuffer(data,'<u2').reshape(-1,stride//2)
     orig=BSpline(knots,unpack(data),d)
     curve=orig
     for u in (36,72):
      m=d-knots.count(u)
      if m:curve=curve.insert_knot(u,m)
     left=list(curve.t).index(36)
     right=list(curve.t).index(72)
     knots=list(map(int,curve.t[:left+d]))+[40]*d+list(map(int,curve.t[right:]))
     vals=np.vstack([curve.c[:left], np.linspace(curve.c[left-1],curve.c[right-1],d+1)[1:-1],np.repeat(curve.c[right-1:right],d,axis=0),curve.c[right-1:]])
     n=len(vals)
     assert len(knots)==n+d+1 and knots[-1]==255
     data=b''.join(encode(v) for v in vals) if rot else vals.round().astype('<u2').tobytes()
     new=BSpline(knots,unpack(data),d)
     frames=np.r_[0:37,40:256]
     old=orig(np.where(frames<=36,frames,np.maximum(frames,72)))
     actual=new(frames)
     if rot:
      old/=np.linalg.norm(old,axis=1)[:,None]
      actual/=np.linalg.norm(actual,axis=1)[:,None]
     diff=np.max(abs(old-actual))
     assert diff<(.025 if rot else 1),(j,k,d,diff)
    out.extend(s.pack('<HB',n-1,d)+bytes(knots))
    if not rot:out.extend(bytes(-len(out)%4)+bounds)
    out.extend(data)
   elif f:
    size=5 if rot else f.bit_count()*4
    out.extend(raw[i:i+size]);i+=size
   i+=-i%4;out.extend(bytes(-len(out)%4))
 print(i,len(raw),len(out))
 assert i==len(raw)
 return out
a=4448
raw=b[a:a+90740]
assert block(raw,False)==raw
new=block(raw,True)
assert block(new,False)==new


assert len(new)<len(raw)
b[a:a+len(raw)]=new+bytes(len(raw)-len(new))
def put(o,fmt,*v):s.pack_into('<'+fmt,b,o+32,*v)
put(4400,'I',len(new))
pos=32+129920
root=np.frombuffer(b,'<f4',381*4,pos).reshape(-1,4)
old=root.copy()
root[36:41]=np.linspace(old[36],old[72],5)
root[41:72]=old[72]
assert np.array_equal(root[72:],old[72:]) and np.all(root[40:73]==old[72])
Path('hold.hkx').write_bytes(b)
import sys,os
sys.path.insert(0,str(Path.cwd().parent))
os.chdir('..')
import timeline as t
t.b=bytearray(Path('retreat/updated.tae').read_bytes())
e,g,tab,h,c,_,count,_=t.anim(3061)[1]
old=list(t.events(3061))
assert old[76][1]==608
o=t.read('Q',e+24*76+16)[0]
s.pack_into('<ff',t.b,o+16,1,1)
events=list(t.events(3061))
assert all(x==y or (x[0]==76 and x[:4]==y[:4]) for x,y in zip(events,old))
assert [x[2] for x in events if x[1]==1]==[1.4,1.9,2.267,3.1]
print([x for x in events if x[1] in (1,67,608)])
Path('hold/updated.tae').write_bytes(t.b)
