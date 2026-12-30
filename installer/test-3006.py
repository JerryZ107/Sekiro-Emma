"""Compare two full c7400 timelines before and after a 3006 or 3066 edit."""
from pathlib import Path
import struct
import sys


def unpack(data, action):
    count, table = struct.unpack_from('<iQ', data, 84)
    index = dict(struct.iter_unpack('<QQ', data[table:table+count*16]))
    d = index[action]
    events, _, times, _, n, _, _, _ = struct.unpack_from('<4Q4i', data, d)
    rows = []
    for i in range(n):
        a, b, p = struct.unpack_from('<3Q', data, events+24*i)
        kind, = struct.unpack_from('<I', data, p)
        x, = struct.unpack_from('<f', data, a)
        y, = struct.unpack_from('<f', data, b)
        rows.append((kind, p-events, x, y))
    # Only the timestamp count, values and endpoint references may differ.
    return (data[:d+40], data[d+44:times], data[events+24*n:]), rows


def scale(t):
    return t - min(t, 1.3)/3


def verify(before, after, action=3006):
    original, old = unpack(before, action)
    updated, new = unpack(after, action)
    assert len(old) == len(new) == 45
    if action == 3006:
        assert original == updated
    else:
        # Undo relocation, then compare all bytes except the edited times and references.
        sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
        import timeline as t
        from nativefinish.retime3006 import resize_clock
        t.b = bytearray(after)
        e = t.anim(action)[1][0]
        resize_clock(t, e, len(before)-len(after))
        assert original == unpack(t.b, action)[0]
    for (k,p,x,y), (kind,q,u,v) in zip(old, new):
        assert (k,p) == (kind,q)
        if k in (96,112,792) and x < 1.3:
            assert abs((u+v)/2 - (x+y)/3) < 1e-6
            assert abs((v-u) - (y-x)) < 1e-6
        else:
            assert abs(u-scale(x)) < 1e-6 and abs(v-scale(y)) < 1e-6
        if k in (1,96,112,792):
            print(f'{action} type {k}: {x:.6f}-{y:.6f} -> {u:.6f}-{v:.6f}')
    print('Verified 45 events, unchanged payloads and all other actions')


if __name__ == '__main__':
    verify(*(Path(p).read_bytes() for p in sys.argv[1:3]), int(sys.argv[3]) if len(sys.argv)>3 else 3006)
