exec(open('inspecthk.py').read().split('for i in (2477')[0])
def fields(i):
 t,o,n=I[i];a=o+32;end=min([x+32 for _,x,_ in I if x>o]+[310000]);print(i,hex(t),a,n,end-a,[(j,s.unpack_from('<I',b,a+j)[0]) for j in range(0,end-a-3,4) if s.unpack_from('<I',b,a+j)[0]])
for i in (2515,2783,3133,3134,3135):fields(i)
for i,(t,o,n) in enumerate(I):
 if t==0x10000000+0x00:continue
 if s.pack('<I',3479) in b[o+32:o+130] and t>0x10000000:fields(i)
print([s.unpack_from('<ii',b,160720+72*i+48) for i in range(76)][-14:])
print(b'Attack3098_onUpdate' in open('../../action/script/c9997.hks','rb').read())
