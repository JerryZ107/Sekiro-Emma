from pathlib import Path
import timeline as t
src=Path("breathfx/updated.tae").read_bytes()
t.b=bytearray(src)
e=t.anim(3040)[1][0]
ev=list(t.events(3040))
assert ev[0][1]==401 and ev[0][4].startswith("a8940400")
assert ev[32][1:4]==(96,2.967,3.133)
t.b[e:e+16]=src[e+32*24:e+32*24+16]
assert t.b[:e]==src[:e] and t.b[e+16:]==src[e+16:]
active=[(a,z,int.from_bytes(bytes.fromhex(p[:8]),'little')) for _,k,a,z,p in t.events(3040) if k==401 and a<3]
assert active==[(2.967,3.133,300200)]
print(active)
Path("nativefinish/updated.tae").write_bytes(t.b)
