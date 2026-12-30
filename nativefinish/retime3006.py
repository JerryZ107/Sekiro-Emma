"""Compress 3006 and 3066's opening 39 frames to 26. Keep the recovery at 30 fps."""
from pathlib import Path
import struct
import sys

import numpy as np

from installer.steps3026 import encode, items, motion, rebuild

OLD, NEW = 39, 26
SHIFT = OLD - NEW


def clip(source, action=3006):
    count = items(source)[180][2]
    assert count == 97
    frames = np.arange(count - SHIFT)
    sample = np.where(frames < NEW, frames * OLD / NEW, frames + SHIFT)
    pos, rot, root = motion(source, sample)
    travel = np.column_stack([np.interp(sample, np.arange(count), axis) for axis in root.T])
    raw, size = encode(pos, rot)
    result = rebuild(source, raw, size, travel)
    p, q, r = motion(result, frames)
    assert np.max(abs(p-pos)) < .00005
    assert np.min(abs(np.sum(q*rot, axis=2))) > .999998
    assert np.allclose(r, travel, atol=1e-6, rtol=0)
    assert np.array_equal(r[NEW:], root[OLD:])
    print(f'{action}: {pos.shape[1]} tracks, {count} -> {len(r)} samples, recovery starts at {NEW}/30 s')
    return result


def resize_clock(t, at, delta):
    """Move the event array and following blocks by aligned bytes, fixing TAE references."""
    if not delta:
        return
    assert delta % 16 == 0
    def shift(pos, fmt='Q'):
        value, = t.read(fmt, pos)
        if value >= at:
            struct.pack_into('<'+fmt, t.b, pos, value+delta)

    count, table = t.read('iQ', 84)
    for i in range(count):
        d, = t.read('Q', table+16*i+8)
        e,g,_,h,n,m,_,_ = t.read('4Q4i', d)
        if h < at and e < at:
            continue
        for pos in (d,d+8,d+16,d+24,h+8,h+16):
            shift(pos)
        for j in range(n):
            row = e+24*j
            ptr, = t.read('Q', row+16)
            for pos in (row,row+8,row+16,ptr+8):
                shift(pos)
        for j in range(m):
            group = g+32*j
            size,refs = t.read('2Q', group)
            shift(group+8)
            shift(group+16)
            for pos in range(refs,refs+size*4,4):
                shift(pos,'I')
    if delta > 0:
        t.b[at:at] = bytes(delta)
    else:
        del t.b[at+delta:at]
    struct.pack_into('<I', t.b, 12, len(t.b))


def timeline(t, action):
    descriptor, (events, _, times, _, count, _, n, _) = t.anim(action)
    assert (count, n) == (45, {3006:47, 3066:48}[action])

    def frame(offset):
        v = t.read('f', offset)[0] * 30
        assert abs(v-round(v)) < .0001
        return round(v)

    def retime(f):
        return f * NEW / OLD if f < OLD else f - SHIFT

    # Timestamps are shared. Repoint each endpoint separately so 410 and
    # the sound starting at frame 31 can follow different timing rules.
    refs = {}
    effects = []
    for i in range(count):
        offset = events + 24*i
        a, b, data = t.read('3Q', offset)
        start, end = frame(a), frame(b)
        kind, = t.read('I', data)
        if kind in (96, 112, 792) and start < OLD:
            effect, dummy = t.read('ii', data+16)
            effects.append((kind, effect, dummy, start, end))
            mid = (start + end) / 2
            delta = mid * NEW / OLD - mid
            x, y = start + delta, end + delta
            print(f'{action} FFX {effect}/{dummy}: center {mid/30:.6f} -> {(x+y)/60:.6f}, [{x/30:.6f}, {y/30:.6f}]')
        else:
            x, y = retime(start), retime(end)
        assert 0 <= x < y
        refs[offset], refs[offset+8] = x, y
    assert sorted(effects) == {
        3006: [(96,410,8,31,61), (112,0,400,21,24)],
        3066: [(96,410,8,28,58), (112,0,420,11,14), (112,0,420,24,27),
               (792,11,400,34,37), (792,31,400,32,37), (792,31,420,33,40)]
    }[action]
    clock = sorted(set(refs.values()))
    delta = times + (len(clock)+3)//4*16 - events
    assert delta >= 0
    resize_clock(t, events, delta)
    struct.pack_into('<I', t.b, descriptor+40, len(clock))
    struct.pack_into(f'<{len(clock)}f', t.b, times, *(v/30 for v in clock))
    for field, value in refs.items():
        field += delta
        struct.pack_into('<Q', t.b, field, times + 4*clock.index(value))
        assert abs(t.read('f', t.read('Q', field)[0])[0] - value/30) < 1e-6
    hit, = [(a,b) for _,k,a,b,_ in t.events(action) if k == 1]
    assert hit == ({3006:.711, 3066:.733}[action], .8)


if __name__ == '__main__':
    src, dst = map(Path, sys.argv[1:3])
    dst.write_bytes(clip(src.read_bytes(), int(sys.argv[3])))
