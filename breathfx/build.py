import sys,subprocess
from pathlib import Path
sys.path.insert(0,str(Path.cwd()))
import timeline as t
out=Path('breathfx/updated.tae')
out.write_bytes(Path('thirds/updated.tae').read_bytes())
t.b=out.read_bytes()
e=t.anim(3040)[1][0]
p=t.read('Q',e+24*18+16)[0]
params=list(t.read('8i',p+16))
assert params[:3]==[4066,220,-1]
params[0]=300020
# One 30 Hz frame of headroom on the final pulse before clip exit.
for frame in [30,60,89]:
 subprocess.run([sys.executable,'-m','breathfx.add',str(out),'3040','96',str(frame),str(frame+5),*map(str,params)],check=True)
t.b=out.read_bytes()
fx=[(a,z,t.s.unpack('<ii',bytes.fromhex(p))) for i,k,a,z,p in t.events(3040) if k==96]
print(fx)
assert [x[2][0] for x in fx]==[4065,4066,300020,300020,300020]
e=t.anim(3040)[1][0]
windows=[tuple(t.read('f',ptr)[0] for ptr in t.read('2Q',e+24*i)) for i in (30,31,32)]
def f32(x): return t.s.unpack('<f',t.s.pack('<f',x))[0]
for fps in (30,60,120):
 assert all(any(a<=f32(i/fps)<z for i in range(3*fps)) for a,z in windows)

