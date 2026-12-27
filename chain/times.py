from pathlib import Path
src=Path('aligned.py').read_text()
src=src.replace('targets={5202,5203,3061,3080}', '''import sys
b=timeline.b=bytearray(Path(sys.argv[1]).read_bytes())
n0,k,start,finish,*params=map(int,sys.argv[2:])
targets={n0}
def fp(frame):return s.unpack('<f',s.pack('<f',frame/30))[0]
lo,hi=fp(start),fp(finish)''')
src=src[:src.index('  ins=')]+'''  old=times[:]
  def add(x):
   for j,v in enumerate(times):
    if abs(x-v)<1e-5:return j
   times.insert(bisect_left(times,x),x)
   return times.index(x)
  a0=add(lo);z0=add(hi)
  lo,hi=times[a0],times[z0]
  put('f'*len(times),*times);align()
  def tp(a):return nt+4*times.index(old[(a-t)//4])
'''+src[src.index('  ne='):]
src=src.replace("nt,nt+4*ins","nt+4*a0,nt+4*z0").replace("0,len(out)+16,8,0,-1,6","kind,len(out)+16,*params").replace("put('QQI',0,","put('QQI',kind,").replace('f+1,0','len(times),0').replace('n0,k,','n0,kind,')
src=src[:src.index('  gr.append((0,')]+'''  gr.append((kind,[len(ev)]))
  ev.append((lo,hi,kind,s.pack('<4i',*params).rstrip(bytes(1))))
'''+src[src.index(' assert snapshot(out'):]
src=src[:src.index("Path('aligned.tae')")]+"""Path('chain/updated.tae').write_bytes(out)
print('validated',n0,kind,lo,hi)"""
Path('chain/add.py').write_text(src)
import subprocess,sys
base='v5/updated.tae'
def append(n,k,x,y,*args):
 global base
 subprocess.run([sys.executable,'chain/add.py',base,*map(str,(n,k,x,y,*args))],check=True)
 base='chain/updated.tae'
for n in [5202,5203,3027]:
 a,z=(0,14) if n==3027 else (6,23)
 append(n,608,a,z,0x40400000,0x40400000,0,0)
for n,x,z in [(3061,90,93),(3080,50,62)]:
 for flag in (122,73,23):append(n,0,x,z,flag,0,-1,6)
 append(n,67,x,z,5025,0,0,0)
