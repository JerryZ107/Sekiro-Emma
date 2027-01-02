"""Retain two Havok blocks and insert a three-second pre-draw interval."""
from pathlib import Path
import sys
import struct as st
import numpy as np
from nativefinish.stance import parents, hold_pose, check_pose
from installer.steps3026 import items, decode_block, encode, rebuild

START, TRACKS = 4416, 166


def read(b, fps):
    idx = items(b)
    count, blocks, width, mask = st.unpack_from('<4I', b, 312)
    assert (blocks, width, mask, count) == (2, 256, 664, idx[183][2])
    assert idx[14][1] == START and len(idx) == 184
    assert abs(st.unpack_from('<f', b, 276)[0] - (count-1)/fps) < 1e-5
    offsets = st.unpack_from('<2I', b, 32+4384)
    sizes = st.unpack_from('<2I', b, 32+4400)
    groups = []
    for i, n in enumerate([256, count-255]):
        off = 32+START+offsets[i]
        scale = np.ones((n, TRACKS, 3))
        p, q, size = decode_block(b[off:off+sizes[i]], np.arange(n), n, TRACKS, scale)
        assert size == sizes[i], (size,sizes)
        groups.append((p[i:], q[i:], scale[i:]))
    root = np.frombuffer(b, '<f4', count*4, 32+idx[183][1]).reshape(-1,4)
    return *(np.concatenate(parts) for parts in zip(*groups)), root


def build(b, action, skeleton):
    p, q, scale, root = read(b, 60)
    at = {3060:54,3080:50}[action]
    # Match every original 30 Hz TAE frame. No additional root displacement.
    frames = np.arange((len(root)+1)//2+90)
    sample = (frames-np.clip(frames-at,0,90))*2
    pos, rot, travel = p[sample], q[sample], root[sample]
    links = parents(skeleton)
    hold = slice(at,at+91)
    hold_pose(pos[hold], rot[hold], q, at, action, links)
    assert np.array_equal(pos[frames<=at],p[sample[frames<=at]])
    assert np.array_equal(rot[frames>=at+90],q[sample[frames>=at+90]])
    a, sa = encode(pos[:256], rot[:256], TRACKS, scale[sample[:256]])
    z, sz = encode(pos[255:], rot[255:], TRACKS, scale[sample[255:]])
    out = rebuild(b, a+z, None, travel, START, 183)
    st.pack_into('<3f', out, 328, 8.5, 1/8.5, 1/30)
    st.pack_into('<2I', out, 32+4384, 0, len(a))
    st.pack_into('<2I', out, 32+4400, sa, sz)
    x,y,s,r = read(out,30)
    assert np.max(abs(s-scale[sample])) < .0001
    assert np.max(abs(x-pos)) < .0001
    assert np.min(abs(np.sum(y*rot,axis=2))) > .999997
    assert np.array_equal(r, travel) and np.array_equal(r[-1], root[-1])
    check_pose(x[hold],y[hold],links)
    print(action, len(r), 'frames, verified 90 extra frames at', at)
    return out


if __name__ == '__main__':
    Path(sys.argv[2]).write_bytes(build(Path(sys.argv[1]).read_bytes(), int(sys.argv[3]), Path(sys.argv[1]).with_name("skeleton.hkx").read_bytes()))
