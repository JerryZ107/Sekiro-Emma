import sys
sys.path.insert(0,".")
from timeline import *
import timeline
from bisect import bisect_left
import sys
b=timeline.b=bytearray(Path('throw258/updated.tae').read_bytes())
targets={3060,3080}
expected={}
def fp(v):return s.unpack('<f',s.pack('<f',v))[0]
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
  se,sg,st,sh,sc,sd,sf,_=anim(n)[1]
  ev=[];gr=[];index={};payloads=[]
  for i in range(sc):
   a,z,p=read('3Q',se+24*i)
   a,z=read('f',a)[0],read('f',z)[0]
   if n==3080 and i in (72,73,74):
    assert abs(a-50/30)<1e-5 and read("I",p+16)[0] in (122,73,23)
    a=fp(46/30)
   stop=read('Q',se+24*(i+1)+16)[0] if i+1<sc else sg
   payloads.append(b[p+16:stop])
   index[i]=len(ev)
   ev.append((a,z,read('Q',p)[0],b[p+16:stop].rstrip(bytes(1))))
  for i in range(sd):
   k,r,q,w=read('4Q',sg+32*i)
   assert not w and r==q+16
   refs=[index[j] for m in read('I'*k,r) if (j:=(m-se)//24) in index]
   gr.append((read('Q',q)[0],refs))
  if n==3060:
   for code in [23]:
    gr.append((0,[len(ev)]))
    ev.append((fp(50/30),fp(66/30),0,s.pack('<4i',code,0,-1,6).rstrip(bytes(1))))
  expected[n]=(ev,gr)
  times=sorted({v for row in ev for v in row[:2]})
  nt=len(out);put('f'*len(times),*times);align()
  ne=len(out);out.extend(bytes(24*len(ev)))
  for i,(a,z,kind,params) in enumerate(ev):
   fix(ne+24*i,'3Q',nt+4*times.index(a),nt+4*times.index(z),len(out))
   put('QQ',kind,len(out)+16)
   out.extend(payloads[i] if i<len(payloads) else params.ljust(16,bytes(1)));align()
  ng=len(out);out.extend(bytes(32*len(gr)))
  for i,(kind,refs) in enumerate(gr):
   fix(ng+32*i,'4Q',len(refs),len(out)+16,len(out),0)
   put('QQ',kind,0)
   for j in refs:put('I',ne+24*j)
   align()
  fix(o,'4Q4i',ne,ng,nt,nh,len(ev),len(gr),len(times),0)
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
  base,groups=ev,gr
  ev,gr=expected[n]
  if n==3060:assert ev[:-1]==base and gr[:-1]==groups
  else:
   assert groups==gr and len(ev)==len(base)
   assert [i for i,x in enumerate(ev) if x!=base[i]]==[72,73,74]
   assert all(x[1:]==y[1:] for x,y in zip(ev,base))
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
timeline.b=out
hits=[a for _,k,a,z,p in events(3075) if k==1]
branches=[a for _,k,a,z,p in events(3075) if k==67 and p.startswith('a113')]
assert hits==[.2,.7,1.067,1.9] and sorted(branches)==[.967,1.8]
print('186 entries verified',hits,branches)
Path('drawcut/updated.tae').write_bytes(out)

