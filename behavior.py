import struct as s
from pathlib import Path
b=Path('beh.bin').read_bytes()
assert b[310308:310312]==b'TYPE' and b[326304:326308]==b'INDX'
I=list(s.iter_unpack('<III',b[326316:372564]))
D=bytearray(b[32:310304])
P={}
j=372572
while j<len(b):
 t,n=s.unpack_from('<II',b,j);P[t]=list(s.unpack_from('<%di'%n,b,j+8));j+=8+n*4
assert j==len(b)
def data(i,n):return D[I[i][1]:I[i][1]+n]
def put(t,n,x,refs={},idx=None):
 D.extend(bytes(-len(D)%16))
 if idx==None:idx=len(I);I.append(None)
 I[idx]=(t,len(D),n)
 for k,positions in refs.items():P[k].extend(len(D)+p for p in positions)
 D.extend(x)
 return idx
def patch(x,changes):
 for k,v in changes.items():s.pack_into('<I',x,k,v)
 return x
states=data(2477,304);trans=data(2712,5472)
for i,k,stride in [(2477,138,8),(2712,155,72)]:
 _,o,n=I[i]; P[k]=[p for p in P[k] if not o<=p<o+n*stride]
for side in range(2):
 a=3098+side
 name=('Attack%d'%a).encode()
 label=put(I[2784][0],11,name+b'\0')
 genname=put(I[3133][0],16,name+b'_CMSG\0')
 clip=put(I[3134][0],1,data(3372+3*side,352),{7:[72,152]})
 children=put(I[3132][0],1,s.pack('<Q',clip),{60:[0]})
 gen=put(I[2783][0],1,patch(data(2783,280),{64:0x1370026+side,72:genname,152:children,172:8500+side}),{7:[72],229:[152]})
 state=put(I[2515][0],1,patch(data(2515,128),{96:gen,104:label,112:102+side}),{48:[96],7:[104]})
 states.extend(s.pack('<Q',state))
 trans.extend(patch(trans[68*72:69*72],{48:487+side*2,52:102+side}))
put(I[2477][0],40,states,{138:range(0,320,8)},2477)
put(I[2712][0],78,trans,{155:range(32,len(trans),72)},2712)
def section(tag,x):
 return s.pack('>I',len(x)+8+(0 if tag in (b'TAG0',b'INDX') else 1<<30))+tag+x
items=section(b'ITEM',b''.join(s.pack('<III',*r) for r in I))
pt=section(b'PTCH',b''.join(s.pack('<II%dI'%len(v),k,len(v),*sorted(v)) for k,v in P.items()))
Path('test.hkx').write_bytes(section(b'TAG0',b[8:24]+section(b'DATA',D)+b[310304:326300]+section(b'INDX',items+pt)))
