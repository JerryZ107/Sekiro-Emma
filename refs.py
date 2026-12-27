exec(open('fields.py').read().split('for i in (2515')[0])
for i,(t,o,n) in enumerate(I):
 if t==0x100000e8 and s.unpack_from('<I',b,o+204)[0] in (8500,8501,3102,5202):fields(i)
 if b[o+32:o+43] in (b'a000_008500',b'a000_008501'):print(i,b[o+32:o+60])
fields(3132)
print(len(I),b[309270:309310],b[326300:326330])
j=372572
while j<len(b)-8:
 t,n=s.unpack_from('<II',b,j); l=s.unpack_from('<%di'%n,b,j+8)
 for idx in [2477,2712,2515,2783,3132,3134]:
  start=I[idx][1];end=min(x for _,x,_ in I if x>start)
  a=[x-start for x in l if start<=x<end]
  if a:print(t,idx,len(a),a[:4])
 j+=8+n*4
