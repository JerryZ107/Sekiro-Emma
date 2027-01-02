"""Build the 3026 variant from two local single-block Havok animations."""
from pathlib import Path
import struct as st
import sys

import numpy as np
from scipy.interpolate import BSpline

TURN, WALK, BLEND, READY = 27, 30, 7, 18
EXTRA = TURN + WALK + BLEND - READY
TRACKS = 163
DATA = 32
START = 4352


def items(b):
    pos = b.rindex(b'ITEM') + 4
    size = (st.unpack_from('>I', b, pos - 8)[0] & 0x3fffffff) - 8
    return list(st.iter_unpack('<III', b[pos:pos+size]))


def unit(q):
    return q / np.linalg.norm(q, axis=-1, keepdims=True)


def unpack_rotation(data):
    v = int.from_bytes(data, 'little')
    abc = [(((v >> i) & 4095) - 2047) * np.sqrt(2) / 4094 for i in (0, 12, 24)]
    w = np.sqrt(max(0, 1 - np.dot(abc, abc)))
    abc.insert((v >> 36) & 3, -w if v & (1 << 38) else w)
    return abc


def pack_rotation(q):
    k = int(np.argmax(abs(q)))
    v = (k << 36) | (int(q[k] < 0) << 38)
    for i, x in enumerate(np.delete(q, k)):
        v |= max(0, min(4094, round(x * 4094 / np.sqrt(2) + 2047))) << (12*i)
    return v.to_bytes(5, 'little')


def motion(b, frames):
    index = items(b)
    assert len(index) == 181 and index[14][1] == START
    count, blocks, _, masks = st.unpack_from('<4I', b, DATA+280)
    assert (blocks, masks) == (1, TRACKS*4) and count == index[180][2]
    assert abs(st.unpack_from('<f', b, DATA+244)[0] - (count-1)/30) < 1e-5
    assert abs(st.unpack_from('<f', b, DATA+index[10][1]+64)[0] - (count-1)/30) < 1e-5
    raw = b[DATA+START:DATA+START+index[14][2]]
    xyz, rot, size = decode_block(raw, frames, count, TRACKS)
    assert size == st.unpack_from('<I', b, DATA+4336)[0]
    root = np.frombuffer(b, '<f4', count*4, DATA+index[180][1]).reshape(-1, 4)
    return xyz, rot, root


def decode_block(raw, frames, count, tracks, scale=None):
    p = tracks*4
    xyz = np.zeros((len(frames), tracks, 3))
    rot = np.zeros((len(frames), tracks, 4))
    rot[:, :, 3] = 1
    for j in range(tracks):
        fmt, tf, rf, sf = raw[4*j:4*j+4]
        assert fmt == 69 and (not sf or scale is not None)
        for flag, is_rot, dest in ((tf, False, xyz), (rf, True, rot), (sf, False, scale)):
            if not flag:
                continue
            n = 1
            if flag >> 4:
                n, degree = st.unpack_from('<HB', raw, p)
                n += 1
                p += 3
                knots = list(raw[p:p+n+degree+1])
                p += len(knots)
                assert knots[-1] == count-1 and knots[0] == 0
            if is_rot:
                keys = np.array([unpack_rotation(raw[i:i+5]) for i in range(p,p+5*n,5)])
                p += n*5
                rot[:, j] = unit(BSpline(knots, keys, degree)(frames)) if n > 1 else keys
            else:
                p += -p % 4
                bounds = {}
                for axis in range(3):
                    if flag & (16 << axis):
                        bounds[axis] = st.unpack_from('<2f', raw, p)
                        p += 8
                    elif flag & (1 << axis):
                        dest[:, j, axis] = st.unpack_from('<f', raw, p)[0]
                        p += 4
                if bounds:
                    data = np.frombuffer(raw, '<u2', n*len(bounds), p).reshape(n, -1)
                    p += data.size*2
                    values = BSpline(knots, data, degree)(frames)/65535
                    for col, (axis, (lo, hi)) in enumerate(bounds.items()):
                        dest[:, j, axis] = lo+(hi-lo)*values[:, col]
            p += -p % 4
    return xyz, rot, p


def encode(pos, rot, tracks=TRACKS, scale=None):
    count = len(pos)
    prefix = st.pack('<HB', count-1, 1) + bytes([0, *range(count), count-1])
    out = bytearray(tracks*4)
    for j in range(tracks):
        def vector(v, default):
            dynamic = np.ptp(v, axis=0) > 1e-7
            tf = sum((16 if dynamic[k] else int(v[0,k] != default)) << k for k in range(3))
            if dynamic.any():
                out.extend(prefix)
                out.extend(bytes(-len(out)%4))
            cols = []
            for k in range(3):
                if dynamic[k]:
                    lo, hi = v[:,k].min(), v[:,k].max()
                    out.extend(st.pack('<ff', lo, hi))
                    cols.append(np.rint((v[:,k]-lo)*65535/(hi-lo)))
                elif tf & (1 << k):
                    out.extend(st.pack('<f', v[0,k]))
            if cols:
                out.extend(np.stack(cols, axis=1).astype('<u2').tobytes())
            out.extend(bytes(-len(out)%4))
            return tf
        tf = vector(pos[:, j], 0)
        q = rot[:, j].copy()
        # Consecutive quaternion controls must stay in the same hemisphere.
        sign = np.where(np.sum(q[:-1]*q[1:], axis=1)<0, -1, 1)
        q[1:] *= np.cumprod(sign)[:,None]
        if np.ptp(q, axis=0).max() > 1e-6:
            rf = 240
            out.extend(prefix)
            out.extend(b''.join(pack_rotation(r) for r in q))
        elif abs(q[0,3]) > 1-1e-10:
            rf = 0
        else:
            rf = 15
            out.extend(pack_rotation(q[0]))
        out.extend(bytes(-len(out)%4))
        sf = vector(scale[:,j], 1) if scale is not None else 0
        out[j*4:j*4+4] = bytes([69,tf,rf,sf])
    size = len(out)
    out.extend(bytes(-size%16))
    return out, size

def splice(attack, walk, rotation=False):
    def bridge(a,b,n):
        t = np.arange(1,n)[:,None,None]/n
        t = t*t*(3-2*t)
        if rotation:
            b = np.where(np.sum(a*b,axis=1,keepdims=True)<0,-b,b)
        v = (1-t)*a+t*b
        return unit(v) if rotation else v
    return np.concatenate((attack[:READY+1],bridge(attack[READY],walk[0],TURN-READY),
                           walk,bridge(walk[-1],attack[READY],BLEND),attack[READY:]))


def rebuild(source, raw, size, root, start=START, root_index=180):
    # DATA arrays are 16-byte aligned. Shift all later ITEM and PTCH references,
    # including the two objects preceding the motion array in the item index.
    index = items(source)
    old = index[14][2]
    delta = len(raw)-old
    old_count = index[root_index][2]
    total = delta + (len(root)-old_count)*16
    out = bytearray(source)
    o = DATA+index[root_index][1]
    out[o:o+old_count*16] = root.astype('<f4').tobytes()
    out[DATA+start:DATA+start+old] = raw
    def fix(offset,fmt,value):
        st.pack_into(fmt,out,offset,value)
    for off in (0,24):
        fix(off,'>I',st.unpack_from('>I',source,off)[0]+total)
    assert len(out) == int.from_bytes(out[:4],'big')
    assert (int.from_bytes(out[24:28],'big') & 0x3fffffff)+28 == out.rindex(b'TCRF')
    fix(DATA+280,'<I',len(root))
    if size is not None: fix(DATA+4336,'<I',size)
    for offset in [244,index[10][1]+delta+64]:
        fix(DATA+offset,'<f',(len(root)-1)/30)
    base = out.rindex(b'ITEM')+4
    for i,(_,offset,count) in enumerate(index):
        if offset>=start+old:
            fix(base+i*12+4,'<I',offset+delta)
    fix(base+14*12+8,'<I',len(raw))
    fix(base+root_index*12+8,'<I',len(root))
    p = out.rindex(b'PTCH')+4
    while p<len(out):
        _,n = st.unpack_from('<II',out,p)
        p += 8
        for _ in range(n):
            val = st.unpack_from('<I',out,p)[0]
            if val>=start+old:
                fix(p,'<I',val+delta)
            p += 4
    assert p == len(out)
    return out


def build(source, walk):
    def names(b):
        return [b[DATA+o:DATA+o+n] for _,o,n in items(b)[15:178]]
    assert names(source)==names(walk)
    a, q, r = motion(source,np.arange(95))
    time = np.linspace(0,80,WALK+1)
    w, u, v = motion(walk,time)
    assert r.shape==(95,4) and v.shape==(81,4)
    pos, rot = splice(a,w), splice(q,u,True)
    steps = np.stack([np.interp(time,np.arange(81),c) for c in v.T],axis=1)
    steps -= steps[0].copy()
    assert -.99 < steps[-1,2] < -.95 and np.all(np.diff(steps[:,2])<=.001)
    # Finish the entire stock lunge. Walk locally forward, plant both feet for
    # the delayed cut, then retain stock recovery relative to the new position.
    root = np.concatenate((r[:TURN+1], r[TURN]+steps[1:],
                           np.tile(r[TURN]+steps[-1],(EXTRA-WALK,1)),
                           r[TURN+1:]+steps[-1]))
    assert len(root)==len(pos)==141
    raw, size = encode(pos,rot)
    result = rebuild(source,raw,size,root)
    p2,q2,r2 = motion(result,np.arange(len(root)))
    assert r2[:TURN+1].tobytes()==r[:TURN+1].tobytes()
    assert np.allclose(r2,root,atol=1e-6)
    assert np.max(abs(p2-pos)) < .00005
    assert np.min(abs(np.sum(q2*rot,axis=2))) > .999998
    for j in (1,4,14,36):
        assert np.max(abs(p2[TURN:TURN+WALK+1,j]-w[:,j])) < .00005
    assert np.min(abs(np.sum(q2[READY+EXTRA:]*q[READY:],axis=2))) > .999998
    print('3026: 163 tracks, 141 frames, original turn 0-27, forward cycle 27-57, cut 69-73')
    return result



def events(block):
    e,g,t,h,n,m,_,_ = st.unpack_from('<4Q4i',block)
    assert h == 48 and t == 128
    rows = []
    for j in range(n):
        a,z,p = st.unpack_from('<3Q',block,e+j*24)
        end = st.unpack_from('<Q',block,e+(j+1)*24+16)[0] if j+1<n else g
        frame = lambda off: round(st.unpack_from('<f',block,off)[0]*30)
        rows.append((frame(a),frame(z),st.unpack_from('<Q',block,p)[0],block[p+16:end]))
    groups = []
    for j in range(m):
        count,refs,kind,_ = st.unpack_from('<4Q',block,g+j*32)
        groups.append((st.unpack_from('<Q',block,kind)[0],
                       [(ref-e)//24 for ref in st.unpack_from(f'<{count}I',block,refs)]))
    return rows,groups


def timeline(attack, walk):
    rows,groups = events(attack)
    feet,_ = events(walk)
    # Keep takeoff/landing cues on the orbit. Move the blade, trail, attack
    # and recovery together. Extend continuous tracking across the walk.
    rows = [(a+(EXTRA if a>=READY else 0),
             z+(EXTRA if (a>=READY or z>20) and z!=300 else 0),k,p)
            for a,z,k,p in rows]
    def foot(frame):
        return TURN + round(frame*WALK/80)
    for j,group in [(2,14),(9,15),(3,16),(4,16),(7,17),(8,17)]:
        a,z,k,p = feet[j]
        assert k in (112,128,131) and rows[groups[group][1][0]][2]==k
        groups[group][1].append(len(rows))
        rows.append((foot(a),foot(z),k,p))
    for _,refs in groups:
        refs.sort(key=lambda j:rows[j][0])
    times = sorted({f for a,z,_,_ in rows for f in (a,z)})
    out = bytearray(attack[:128])
    def align():
        out.extend(bytes(-len(out)%16))
    for f in times:
        out.extend(st.pack('<f',f/30))
    align()
    e = len(out)
    out.extend(bytes(len(rows)*24))
    for j,(a,z,k,payload) in enumerate(rows):
        assert a<z
        st.pack_into('<3Q',out,e+j*24,128+4*times.index(a),128+4*times.index(z),len(out))
        out.extend(st.pack('<QQ',k,len(out)+16)+payload)
        align()
    g = len(out)
    out.extend(bytes(len(groups)*32))
    for j,(kind,refs) in enumerate(groups):
        st.pack_into('<4Q',out,g+j*32,len(refs),len(out)+16,len(out),0)
        out.extend(st.pack('<QQ',kind,0))
        for ref in refs:
            out.extend(st.pack('<I',e+24*ref))
        align()
    st.pack_into('<4Q4i',out,0,e,g,128,48,len(rows),len(groups),len(times),0)
    check,links = events(out)
    assert check==rows and links==groups
    assert [(a,z,st.unpack_from('<i',p,8)[0]) for a,z,k,p in check if k==1]==[(69,73,680)]
    assert sorted(i for _,refs in links for i in refs)==list(range(len(rows)))
    return out


if __name__=='__main__':
    folder = Path(sys.argv[1])
    for ext,fn in [('hkx',build),('tae',timeline)]:
        inputs = [(folder/f'{n}.{ext}').read_bytes() for n in (3068,405000)]
        (folder/f'3026.{ext}').write_bytes(fn(*inputs))

