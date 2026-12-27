import struct as s
b=open('beh.bin','rb').read()
I=list(s.iter_unpack('<III',b[b.index(b'ITEM',326304)+4:372564]))
def show(i):
 t,o,n=I[i];a=o+32;end=min([x+32 for _,x,_ in I if x>o]+[310000]);print(i,hex(t),a,n,end-a, s.unpack_from('<'+str(min(24,(end-a)//4))+'I',b,a))
for i in (2477,2513,2514,2515,2782,2783,2784,2785,2786,3478,3479,3480):show(i)
for i,(t,o,n) in enumerate(I):
 if t==0x20000094 and n>30: show(i)
