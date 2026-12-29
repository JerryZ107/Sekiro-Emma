from timeline import *
import timeline
from bisect import bisect_left
import argparse
parser=argparse.ArgumentParser()
parser.add_argument('source',type=Path)
parser.add_argument('action',type=int)
parser.add_argument('kind',type=int)
parser.add_argument('frames',type=float,nargs=2)
parser.add_argument('params',type=int,nargs='+')
parser.add_argument('-o',type=Path,default=Path('breathfx/updated.tae'))
args=parser.parse_args()
b=timeline.b=bytearray(args.source.read_bytes())
n0,kind,params=args.action,args.kind,args.params
start,finish=args.frames
assert len(params) in (4,8)
fmt=f'{len(params)}i'
targets={n0}
def fp(frame):return s.unpack('<f',s.pack('<f',frame/30))[0]
lo,hi=fp(start),fp(finish)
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
  old=times[:]
  def add(x):
   for j,v in enumerate(times):
    if abs(x-v)<1e-5:return j
   times.insert(bisect_left(times,x),x)
   return times.index(x)
  a0=add(lo);z0=add(hi)
  lo,hi=times[a0],times[z0]
  put('f'*len(times),*times);align()
  def tp(a):return nt+4*times.index(old[(a-t)//4])
  ne=len(out);out.extend(bytes(24*(c+1)))
  for i in range(c):
   a,z,p=read('3Q',e+24*i)
   stop=read('Q',e+24*(i+1)+16)[0] if i+1<c else g
   fix(ne+24*i,'3Q',tp(a),tp(z),len(out))
   put('QQ',read('Q',p)[0],len(out)+16)
   out.extend(b[p+16:stop]);align()
  fix(ne+24*c,'3Q',nt+4*a0,nt+4*z0,len(out))
  put('QQ'+fmt,kind,len(out)+16,*params)
  ng=len(out);out.extend(bytes(32*(d+1)))
  for i in range(d):
   k,r,q,w=read('4Q',g+i*32)
   stop=read('Q',g+(i+1)*32+16)[0] if i+1<d else end
   fix(ng+32*i,'4Q',k,len(out)+r-q,len(out),w)
   pos=len(out)+r-q
   out.extend(b[q:stop])
   for j,m in enumerate(read('I'*k,r)):fix(pos+4*j,'I',ne+m-e)
  fix(ng+32*d,'4Q',1,len(out)+16,len(out),0)
  put('QQI',kind,0,ne+24*c);align()
  fix(o,'4Q4i',ne,ng,nt,nh,c+1,d+1,len(times),0)
 fix(nh+8,'QQ',nh+16,nh+48)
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
  gr.append((kind,[len(ev)]))
  ev.append((lo,hi,kind,s.pack('<'+fmt,*params).rstrip(bytes(1))))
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
args.o.write_bytes(out)
print('validated',n0,kind,lo,hi)
