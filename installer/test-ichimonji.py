"""Read back the packaged Emma state machine and compare both 3010 entries."""
import struct
import sys
from pathlib import Path

graph = Path(sys.argv[1]).read_bytes()
start = graph.rindex(b'ITEM') + 4
end = graph.rindex(b'PTCH') - 4
items = list(struct.iter_unpack('<III', graph[start:end]))
def read(index, offset, fmt):
    return struct.unpack_from('<' + fmt, graph, 32 + items[index][1] + offset)

assert items[2477][2] == 40 and items[2712][2] == 80
states = {}
for index in read(2477, 0, '40Q'):
    gen, label, state = read(index, 96, 'QQI')
    assert state not in states
    states[state] = gen, read(label, 0, str(items[label][2])+'s')[0].rstrip(b'\0')
routes = [read(2712, i*72+48, 'ii') for i in range(items[2712][2])]
for state, name, events in [(11,b'Attack3010',[17,94]),(101,b'Attack3097',[485,486]),(102,b'Attack3098',[487,488])]:
    assert states[state][1] == name
    assert [e for e,t in routes if t == state] == events
    for event in events:
        assert [t for e,t in routes if e == event] == [state]

def clip(state):
    gen = states[state][0]
    assert read(gen,172,'I') == (3010,)
    children, = read(gen,152,'Q')
    assert items[children][2] == 1
    index, = read(children,0,'Q')
    name, = read(index,152,'Q')
    assert read(name,0,'12s') == (b'a000_003010\0',)
    return read(index,0,'352s')[0]

normal, fast = clip(11), clip(101)
assert struct.unpack_from('<ff',normal,180) == (0.,1.)
assert fast == normal[:180] + struct.pack('<f',0.5) + normal[184:]
print('Verified 3010 at 0s, 3097 at 0.5s, both at 1x, with separate 3098 reaction')
