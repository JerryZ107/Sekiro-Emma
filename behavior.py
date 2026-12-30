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
import sys
revive=len(sys.argv)==3 and sys.argv[1]=='--revive'
if revive:
 # Only Emma's local graph receives this extra state. 3098 has no stock
 # transition. Its activation fires the same HKS event as ExecDebuffReaction.
 assert I[2477][2]==38 and I[2712][2]==76
 assert 102 not in [s.unpack_from('<I',D,I[i][1]+112)[0] for i in s.unpack('<38Q',states)]
 assert not {487,488}.intersection(s.unpack_from('<I',trans,j+48)[0] for j in range(0,len(trans),72))
 assert data(2303,16)==b'Fall_Activate()\0'
 assert data(3022,11)==b'a000_400000'
 assert data(2474,22)==b'SpecialPoisonReaction\0'
 assert s.unpack_from('<I',data(2473,280),172)==(20160,)
 def string(name):
  return put(I[2303][0],len(name)+1,name+b'\0')
 label=string(b'Attack3098')
 name=string(b'ReviveReaction_Script')
 fire=string(b'Fire("W_SpecialPoisonReaction")')
 # A neutral battle idle child bridges the transition without a damage event.
 clip=put(I[2705][0],1,data(2705,352),{7:[72,152]})
 script=patch(data(2181,224),{72:name,152:clip,160:fire,168:0})
 gen=put(I[2181][0],1,script,{7:[72,160],48:[152]})
 state=put(I[2515][0],1,patch(data(2515,128),{96:gen,104:label,112:102}),{48:[96],7:[104]})
 states.extend(s.pack('<Q',state))
 for j,event in enumerate((487,488)):
  row=trans[(68+j)*72:(69+j)*72]
  assert s.unpack_from('<ii',row,48)==(451+j,84)
  trans.extend(patch(row,{48:event,52:102}))
 # Dedicated follow-ups share the original animation, TAE and playback speed.
 fields=b[316364:321360].split(b'\0')
 assert fields[304:306]==[b'startTime',b'playbackSpeed']
 assert bytes.fromhex('81302080b45581312080b855') in b[321368:325880]
 def follow(source,anim,attack,target,node_id,first_event,rows):
  base_gen,_,old_state=s.unpack_from('<QQI',data(source,128),96)
  base=data(base_gen,280)
  assert s.unpack_from('<I',base,172)==(anim,)
  group,=s.unpack_from('<Q',base,152)
  assert I[group][2]==1
  original,=s.unpack('<Q',data(group,8))
  fast=data(original,352)
  assert data(s.unpack_from('<Q',fast,152)[0],12)==b'a000_%06d\0'%anim
  assert s.unpack_from('<4f',fast,172)==(0.,0.,0.,1.)
  s.pack_into('<f',fast,180,.5)
  clip=put(I[original][0],1,fast,{7:[72,152]})
  children=put(I[group][0],1,s.pack('<Q',clip),{60:[0]})
  label=b'Attack%d'%attack
  gen=put(I[base_gen][0],1,patch(base,{64:node_id,72:string(label+b'_CMSG'),152:children}),{7:[72],229:[152]})
  assert all(s.unpack_from('<I',data(i,128),112)[0]!=target for i, in s.iter_unpack('<Q',states))
  state=put(I[source][0],1,patch(data(source,128),{96:gen,104:string(label),112:target}),{48:[96],7:[104]})
  states.extend(s.pack('<Q',state))
  for j,idx in enumerate(rows):
   event=first_event+j
   key=s.unpack_from('<Q',D,I[25][1]+event*8)[0]
   assert data(key,I[key][2]-1)==(b'W_Attack%d',b'W_Event%d')[j]%attack
   assert all(s.unpack_from('<I',trans,k+48)[0]!=event for k in range(0,len(trans),72))
   row=trans[idx*72:(idx+1)*72]
   assert s.unpack_from('<i',row,52)==(old_state,)
   trans.extend(patch(row,{48:event,52:target}))
 follow(2489,3010,3097,101,0x1370026,485,(8,25))
 follow(2509,3062,3096,100,0x1370027,483,(56,57))
 put(I[2477][0],len(states)//8,states,{138:range(0,len(states),8)},2477)
 put(I[2712][0],len(trans)//72,trans,{155:range(32,len(trans),72)},2712)
else:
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
Path(sys.argv[2] if revive else 'test.hkx').write_bytes(section(b'TAG0',b[8:24]+section(b'DATA',D)+b[310304:326300]+section(b'INDX',items+pt)))
