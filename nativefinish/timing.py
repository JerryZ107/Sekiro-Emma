from pathlib import Path
import subprocess, sys, tempfile
import timeline as t
from nativefinish import retime3006
# Start before the three extra 300020 cues were appended.
src=Path("thirds/updated.tae").read_bytes()
t.b=bytearray(src)
ev=list(t.events(3040))
assert ev[0][1]==401 and ev[0][4].startswith("a8940400")
# Keep both native recovery events outside the 3s clip. The DLL pays all stages.
assert ev[0][2:4]==(5.464,5.816)
assert not any(k==401 and a<3 for _,k,a,z,p in ev)
assert [(t.s.unpack('<ii',bytes.fromhex(p))[0],a,z) for _,k,a,z,p in ev if k==96]==[
    (4065,.168,2.136),(4066,2.056,2.216)]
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
# Shift both final combo windows; leave the fourth hit in place.
gates={(0,122),(0,73),(0,23),(67,5025)}
def gate(row):
    return row[1],int.from_bytes(bytes.fromhex(row[4])[:4],'little')
def replace_time(action,old,point):
    events,_,times,_,count,_,size,_=t.anim(action)[1]
    clock=list(t.read(f'{size}f',times))
    clock[[round(v,3) for v in clock].index(old)]=point
    ordered=sorted(clock)
    assert len(set(clock))==size
    # Preserve every other timestamp reference when the earlier time changes order.
    remap={times+4*i:times+4*ordered.index(v) for i,v in enumerate(clock)}
    for i in range(count):
        for field in (events+24*i,events+24*i+8):
            t.s.pack_into('<Q',t.b,field,remap[t.read('Q',field)[0]])
    t.s.pack_into(f'<{size}f',t.b,times,*ordered)
def move_final(action,old,point,end):
    before=list(t.events(action))
    assert sorted(gate(row) for row in before if row[2:4]==(old,end))==sorted(gates)
    replace_time(action,old,point)
    assert list(t.events(action))==[
        (i,k,point if a==old and z==end else a,z,p) for i,k,a,z,p in before]
move_final(3061,3.,2.719,3.1)
move_final(3075,1.8,1.519,1.9)

def route_after_second(action,old,second_end,third_hit):
    before=list(t.events(action))
    hits=[r for r in before if r[1]==1]
    assert len(hits)==4 and hits[1][3]==second_end and hits[2][2]==third_hit
    inputs=[r for r in before if r[2:4]==(old,third_hit) and gate(r) in gates]
    assert sorted(map(gate,inputs))==sorted(gates)
    events=t.anim(action)[1][0]
    # Reuse the exact end of hit 2, including its sub-millisecond fraction.
    start,=t.read('Q',events+24*hits[1][0]+8)
    for row in inputs:
        t.s.pack_into('<Q',t.b,events+24*row[0],start)
    assert list(t.events(action))==[
        (r[0],r[1],second_end,r[3],r[4]) if r in inputs else r for r in before]

route_after_second(3061,2.167,1.967,2.267)
route_after_second(3075,.967,.767,1.067)

# Reserve the full 5.7 s reaction before permitting AI transitions.
# Only flag 78 owns 5.033. The earlier times are shared with other events.
def delay_reaction_inputs():
    before=list(t.events(20160))
    starts={73:.033,122:.033,23:5.,86:5.,79:5.,78:5.033}
    inputs=[row for row in before if row[1]==0 and gate(row)[1] in starts]
    assert len(inputs)==len(starts)
    assert {gate(r)[1]:r[2:4] for r in inputs}=={k:(v,5.933) for k,v in starts.items()}
    events=t.anim(20160)[1][0]
    move,=[r for r in inputs if gate(r)==(0,78)]
    replace_time(20160,5.033,5.7)
    start=t.read('Q',events+24*move[0])[0]
    for row in inputs:
        t.s.pack_into('<Q',t.b,events+24*row[0],start)
    assert list(t.events(20160))==[
        (r[0],r[1],5.7,r[3],r[4]) if r in inputs else r for r in before]

delay_reaction_inputs()

# JumpTable 8 is the dodge window. Keep shared time references intact.
def dodge(row):
    return gate(row)==(0,8)

for action in (5202,5203,3061):
    before=list(t.events(action))
    window,=[row for row in before if dodge(row)]
    assert window[2:4]==(0.,.7)
    replace_time(action,.7,.35)
    assert list(t.events(action))==[
        (i,k,a,.35 if i==window[0] else z,p) for i,k,a,z,p in before]

assert not any(map(dodge,t.events(5201)))
with tempfile.TemporaryDirectory() as folder:
    temp=Path(folder)/'steps.tae'
    temp.write_bytes(t.b)
    subprocess.run([sys.executable,'-m','breathfx.add',str(temp),'5201','0',
                    '0','10.5','8','0','-1','6','-o',str(temp)],check=True)
    # Fixed ground dummy 203 provides actor translation and yaw. Height and
    # the horizontal midpoint of 204/205 are supplied by the FXR.
    # Event 96 flags: follow and restrict to this dummy.
    subprocess.run([sys.executable,'-m','breathfx.add',str(temp),'20160','96',
                    '5','95','300953','203','-1','65792','0','0','0','0',
                    '-o',str(temp)],check=True)
    t.b=temp.read_bytes()
assert [(a,z,t.s.unpack('<ii',bytes.fromhex(p))) for _,k,a,z,p in t.events(20160)
        if k==96]==[(.167,3.333,(600810,830)),(.167,3.167,(300953,203))]
petal_event,=[i for i,k,_,_,p in t.events(20160) if k==96 and t.s.unpack('<ii',bytes.fromhex(p))[0]==300953]
data,=t.read('Q',t.anim(20160)[1][0]+24*petal_event+16)
assert t.read('iii4B',data+16)==(300953,203,-1,0,1,1,0)
for action in (5201,5202,5203,3061):
    assert [r[2:4] for r in t.events(action) if dodge(r)]==[(0.,.35)]
assert list(t.events(3040))==ev
# The DLL uses unrounded animation thresholds.
for index,points in [(11,(.168,2.136)),(18,(2.056,2.216))]:
    refs=t.read('2Q',t.anim(3040)[1][0]+24*index)
    assert all(abs(t.read('f',ref)[0]-point)<1e-6 for ref,point in zip(refs,points))
t.b = bytearray(t.b)
for action in (3006, 3066):
    retime3006.timeline(t, action)
# 3027 pursuit: only widen the active range of the native root motion event.
index, = [i for i,k,_,_,_ in t.events(3027) if k == 760]
event, = t.read('Q', t.anim(3027)[1][0] + 24*index + 16)
params = event + 16
assert t.read('i5f', params) == (1, 5., 4., 9., 0., 1.5)
t.s.pack_into('<2f', t.b, params + 8, .5, 12.)
# Stretch only the anticipation. Flags and native hitboxes follow the clip.
for action, at in [(3060,54),(3080,50)]:
    before=list(t.events(action))
    _,_,times,_,_,_,n,_=t.anim(action)[1]
    for off in range(times,times+4*n,4):
        value,=t.read('f',off)
        if value>at/30+1e-5:
            t.s.pack_into('<f',t.b,off,value+3)
    for old,new in zip(before,t.events(action)):
        assert new[2:4]==tuple(round(v+3,3) if v>at/30+.001 else v for v in old[2:4])
    assert any(gate(r)==(0,23) and r[3]>at/30+3 for r in t.events(action))
Path("nativefinish/updated.tae").write_bytes(t.b)
