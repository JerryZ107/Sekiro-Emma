from timeline import *
import timeline
from bisect import bisect_left
b=timeline.b=bytearray(Path('aligned.tae').read_bytes())
targets={3061}
ids=[read('Q',272+i*16)[0] for i in range(186)]
original=bytes(b)
out=bytearray(b[:anim(ids[0])[1][3]])
def put(fmt,*x):out.extend(s.pack('<'+fmt,*x))
def fix(o,fmt,*x):s.pack_into('<'+fmt,out,o,*x)
def align():out.extend(bytes(-len(out)%16))
for idx,n in enumerate(ids):
 o,(e,g,t,h,c,d,f,_)=anim(n)
 end=anim(ids[idx+1])[1][3] if idx+1<len(ids) else len(b)
 delta=len(out)-h
 assert end>h and delta%16==0
 nh=len(out)
 if n not in targets:
  out.extend(b[h:end])
  fix(o,'4Q',*[x+delta if x else 0 for x in (e,g,t,h)])
  for i in range(c):
   a,z,p=read('3Q',e+i*24)
   fix(e+delta+i*24,'3Q',a+delta,z+delta,p+delta)
   fix(p+delta+8,'Q',p+delta+16)
  for i in range(d):
   k,r,q,w=read('4Q',g+i*32)
   fix(g+delta+i*32+8,'QQ',r+delta,q+delta)
   for j,m in enumerate(read('I'*k,r)):fix(r+delta+4*j,'I',m+delta)
 else:
  out.extend(b[h:t])
  nt=len(out)
  times=list(read('f'*f,t))
  assert times[0]==0 and times==sorted(times)
  start,endtime=[next(i for i,x in enumerate(times) if abs(x-v)<1e-5) for v in (0.6,1.2)]
  put('f'*len(times),*times);align()
  def tp(a):return nt+a-t
  ne=len(out);out.extend(bytes(24*(c+1)))
  for i in range(c):
   a,z,p=read('3Q',e+24*i)
   stop=read('Q',e+24*(i+1)+16)[0] if i+1<c else g
   fix(ne+24*i,'3Q',tp(a),tp(z),len(out))
   put('QQ',read('Q',p)[0],len(out)+16)
   out.extend(b[p+16:stop]);align()
  fix(ne+24*c,'3Q',nt+start*4,nt+endtime*4,len(out))
  put('QQ4i',608,len(out)+16,0x3f800306,0x3f800174,0,0)
  ng=len(out);out.extend(bytes(32*(d+1)))
  for i in range(d):
   k,r,q,w=read('4Q',g+i*32)
   stop=read('Q',g+(i+1)*32+16)[0] if i+1<d else end
   fix(ng+32*i,'4Q',k,len(out)+r-q,len(out),w)
   pos=len(out)+r-q
   out.extend(b[q:stop])
   for j,m in enumerate(read('I'*k,r)):fix(pos+4*j,'I',ne+m-e)
  fix(ng+32*d,'4Q',1,len(out)+16,len(out),0)
  put('QQI',608,0,ne+24*c);align()
  fix(o,'4Q4i',ne,ng,nt,nh,c+1,d+1,f,0)
 fix(nh+8,'QQ',nh+16,nh+48)
 if n==3040:
  for j,value in enumerate(read('f'*f,t)):
   fix(t+delta+4*j,'f',value/4.166666507720947)
fix(12,'I',len(out))
def snapshot(data,n):
 timeline.b=data
 o,(e,g,t,h,c,d,f,_)=anim(n)
 ev=[];gr=[]
 for j in range(c):
  a,z,p=read('3Q',e+j*24)
  stop=read('Q',e+24*(j+1)+16)[0] if j+1<c else g
  assert read('Q',p+8)[0]==p+16
  ev.append((read('f',a)[0],read('f',z)[0],read('Q',p)[0],data[p+16:stop].rstrip(bytes(1))))
 for j in range(d):
  k,r,q,w=read('4Q',g+32*j)
  gr.append((read('Q',q)[0],[(m-e)//24 for m in read('I'*k,r)]))
 return ev,gr
for n in ids:
 ev,gr=snapshot(original,n)
 if n in targets:
  gr.append((608,[len(ev)]))
  ev.append((read('f',anim(n)[1][2]+4*start)[0],read('f',anim(n)[1][2]+4*endtime)[0],608,s.pack('<4i',0x3f800306,0x3f800174,0,0).rstrip(bytes(1))))
 if n==3040:
  scale=lambda x:s.unpack('<f',s.pack('<f',x/4.166666507720947))[0]
  ev=[(scale(a),scale(z),k,p) for a,z,k,p in ev]
 assert snapshot(out,n)==(ev,gr),n
 o,(e,g,t,h,c,d,f,_)=anim(n)
 assert g%16==0 and e%16==0 and t%16==0 and h%16==0
 for j in range(c):
  a,z,p=read('3Q',e+24*j)
  assert p%16==0 if j else p==e+24*c
  assert t<=a<t+f*4 and t<=z<t+f*4
 for j in range(d):
  k,r,q,w=read('4Q',g+32*j)
  assert r%16==q%16==0
  assert all(e<=m<e+24*c and (m-e)%24==0 for m in read('I'*k,r))
Path('v5/updated.tae').write_bytes(out)
print('Verified 186 timelines, one marker + retimed 3040')

