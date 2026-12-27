from pathlib import Path
import timeline as t,sys,subprocess
t.b=bytearray(Path('chain/updated.tae').read_bytes())
o,(e,g,u,h,c,d,f,_)=t.anim(3040)
for i in range(f):
 t.s.pack_into('<f',t.b,u+i*4,2*t.read('f',u+i*4)[0])
out=Path('breath/updated.tae')
out.write_bytes(t.b)
def add(n,k,x,y,*args):
 subprocess.run([sys.executable,'breath/add.py',str(out),*map(str,(n,k,x,y,*args))],check=True)
# Same timing as the native posture restoration at 1.024s.
add(3040,401,60,61,106066,0,0,0)
for n,x in [(5201,18),(5202,15),(5203,15)]:
 add(n,67,x,x+5,5025,0,0,0)
t.b=out.read_bytes()
e,g,u,h,c,d,f,_=t.anim(3040)[1]
a,z,p=t.read('3Q',e)
assert t.read('i',p+16)[0]==300200
t.b=bytearray(t.b)
release=t.read('Q',e+24*(c-1))[0]
assert t.read('f',release)[0]==2.
for j in range(c):
 pos=e+24*j
 start,end,param=t.read('3Q',pos)
 if t.read('I',param)[0]==0 and t.read('I',param+16)[0] in (122,73,23,86,79,78):
  assert t.read('f',end)[0]>2
  t.s.pack_into('<Q',t.b,pos,release)
t.s.pack_into('<QQ',t.b,e+24*(c-1),a,z)
out.write_bytes(t.b)
assert list(t.events(3040))[0][2:4]==list(t.events(3040))[-1][2:4]
print(list(t.events(3040))[-1])
