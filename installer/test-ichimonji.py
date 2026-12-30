"""Read back the packaged Emma state machine and compare 3010 and 3062 entries."""
import struct
import sys
from pathlib import Path

graph = Path(sys.argv[1]).read_bytes()
start = graph.rindex(b'ITEM') + 4
end = graph.rindex(b'PTCH') - 4
items = list(struct.iter_unpack('<III', graph[start:end]))
def read(index, offset, fmt):
    return struct.unpack_from('<' + fmt, graph, 32 + items[index][1] + offset)

assert items[2477][2] == 41 and items[2712][2] == 82
states = {}
for index in read(2477, 0, '41Q'):
    gen, label, state = read(index, 96, 'QQI')
    assert state not in states
    states[state] = gen, read(label, 0, str(items[label][2])+'s')[0].rstrip(b'\0')
routes = [read(2712, i*72+48, 'ii') for i in range(items[2712][2])]
for state, name, events in [(66,b'Attack3062',[415,416]),(100,b'Attack3096',[483,484]),(11,b'Attack3010',[17,94]),(101,b'Attack3097',[485,486]),(102,b'Attack3098',[487,488])]:
    assert states[state][1] == name
    assert [e for e,t in routes if t == state] == events
    for event in events:
        assert [t for e,t in routes if e == event] == [state]

def clip(state, anim):
    gen = states[state][0]
    assert read(gen,172,'I') == (anim,)
    children, = read(gen,152,'Q')
    assert items[children][2] == 1
    index, = read(children,0,'Q')
    name, = read(index,152,'Q')
    assert read(name,0,'12s') == (b'a000_%06d\0'%anim,)
    return read(index,0,'352s')[0]

for anim, base, alternate in [(3010,11,101),(3062,66,100)]:
    normal, fast = clip(base, anim), clip(alternate, anim)
    assert struct.unpack_from('<ff',normal,180) == (0.,1.)
    assert fast == normal[:180] + struct.pack('<f',0.5) + normal[184:]
    print(f'Verified {anim} at 0s and {states[alternate][1].decode()} at 0.5s, both at 1x')
