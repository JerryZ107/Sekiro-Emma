from pathlib import Path
import timeline as t
src=Path("breathfx/updated.tae").read_bytes()
t.b=bytearray(src)
ev=list(t.events(3040))
assert ev[0][1]==401 and ev[0][4].startswith("a8940400")
assert ev[32][1:4]==(96,2.967,3.133)
# Keep both native recovery events outside the 3s clip. The DLL pays all stages.
assert ev[0][2:4]==(5.464,5.816)
assert not any(k==401 and a<3 for _,k,a,z,p in ev)
assert [(a,z) for _,k,a,z,p in ev if k==96 and p.startswith("f4930400")]==[(1.,1.167),(2.,2.167),(2.967,3.133)]
# Open combo input as soon as the sheath starts. Reuse time zero, never
# rewrite a shared timestamp (the same times also control unrelated events).
for action, flags in [(3060,{23}), (3080,{23,73,122})]:
    events,_,times,_,_,_,_,_=t.anim(action)[1]
    assert t.read('f',times)==(0.,)
    changed=[]
    for i,kind,start,end,payload in list(t.events(action)):
        flag=int.from_bytes(bytes.fromhex(payload)[:4],'little')
        if kind==0 and flag in flags and start<2:
            assert start==(1.667 if action==3060 else 1.533) and end>=2
            t.s.pack_into('<Q',t.b,events+24*i,times)
            changed.append(flag)
    assert sorted(changed)==sorted(flags)
Path("nativefinish/updated.tae").write_bytes(t.b)
