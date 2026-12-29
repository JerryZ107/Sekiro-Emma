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
     m=d-knots.count(72)
     if m:curve=curve.insert_knot(72,m)
     right=list(curve.t).index(72)
     knots=[0]+[int(t-72) for t in curve.t[right:]]
     vals=curve.c[right-1:]
     n=len(vals)
     assert len(knots)==n+d+1 and knots[-1]==183
     data=b''.join(encode(v) for v in vals) if rot else vals.round().astype('<u2').tobytes()
     new=BSpline(knots,unpack(data),d)
     frames=np.arange(184)
     old=orig(frames+72)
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
# Readers that walk the splines sequentially pad each block to 16 bytes.
# The explicit Havok offsets and the sequential layout must agree.
item14=b.rindex(b'ITEM')+4+14*12
assert s.unpack_from('<II',b,item14+4)==(a-32,122880)
assert s.unpack_from('<II',b,4416)==(0,90752)
tail=b[a+90752:a+122880]
assert block(tail,False)==tail
second=(len(new)+15)&~15
packed=new.ljust(second,b'\0')+tail
b[a:a+122880]=packed.ljust(122880,b'\0')
s.pack_into('<I',b,item14+8,len(packed))
def put(o,fmt,*v):s.pack_into('<'+fmt,b,o+32,*v)
put(4384,'II',0,second)
put(4400,'I',len(new))
put(280,'3I',309,2,184)
put(296,'ff',183/60,60/183)
# DATA-relative hkaAnimation duration, immediately after animation type.
assert s.unpack_from('<I',b,32+240)[0]==3
assert abs(s.unpack_from('<f',b,32+244)[0]-380/60)<1e-6
put(244,'f',308/60)
put(129824+64,'f',308/60)
pos=32+129920
root=np.frombuffer(b,'<f4',381*4,pos).reshape(-1,4).copy()[72:]
# Keep trajectory in the local coordinate frame at the start of the new clip.
root-=root[0].copy()
x,z=root[:,0].copy(),root[:,2].copy()
yaw=s.unpack_from('<f',b,pos+72*16+12)[0]
root[:,0]=np.cos(yaw)*x-np.sin(yaw)*z
root[:,2]=np.sin(yaw)*x+np.cos(yaw)*z
assert np.allclose(x*x+z*z,root[:,0]**2+root[:,2]**2,atol=.00001)
b[pos:pos+381*16]=root.astype('<f4').tobytes()+bytes(72*16)
item=b.rindex(b'ITEM')+4+183*12
assert s.unpack_from('<II',b,item+4)==(129920,381)
s.pack_into('<I',b,item+8,309)
Path('instant.hkx').write_bytes(b)
