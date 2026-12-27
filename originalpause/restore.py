from pathlib import Path
import sys,struct as s
sys.path.insert(0,str(Path.cwd()))
import timeline as t
src=Path('retreat/updated.tae').read_bytes()
t.b=src
o,(e,g,u,h,c,d,f,_)=t.anim(3061)
old=list(t.events(3061))
assert (c,d)==(85,40) and old[76][1]==608
b=bytearray(src)
s.pack_into('<2i',b,o+32,c-1,d-1)
b[e:g]=bytes(g-e)
p=e+(c-1)*24
j=0
for i in range(c):
 if i==76:continue
 a,z,q=t.read('3Q',e+i*24)
 end=t.read('Q',e+(i+1)*24+16)[0] if i+1<c else g
 s.pack_into('<3Q',b,e+j*24,a,z,p)
 b[p:p+end-q]=src[q:end]
 s.pack_into('<Q',b,p+8,p+16)
 p+=end-q
 p+=-p%16
 j+=1
assert j==84 and p<=g
b[g:g+32*d]=bytes(32*d)
j=0
for i in range(d):
 k,r,q,w=t.read('4Q',g+32*i)
 refs=t.read('I'*k,r)
 if i==31:
  assert t.read('Q',q)[0]==608 and refs==(e+76*24,)
  continue
 s.pack_into('<4Q',b,g+j*32,k,r,q,w)
 for a,m in enumerate(refs):
  assert m!=e+76*24
  s.pack_into('<I',b,r+4*a,m-24*(m>e+76*24))
 j+=1
assert j==39
t.b=b
assert list(t.events(3061))==[ (i,*x[1:]) for i,x in enumerate(old[:76]+old[77:])]
for i in range(j):
 k,r,q,w=t.read('4Q',g+32*i)
 for m in t.read('I'*k,r):
  assert e<=m<e+84*24 and (m-e)%24==0
 assert (k,r,q,w)==s.unpack_from('<4Q',src,g+32*(i+(i>=31)))
 assert tuple(m+24*(m>=e+76*24) for m in t.read('I'*k,r))==s.unpack_from('<'+'I'*k,src,r)
assert len(b)==len(src)
Path('originalpause/updated.tae').write_bytes(b)
print('84 events preserved; 39 groups verified')

