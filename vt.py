from examine import *
rd=(D/'.rdata.bin').read_bytes()
da=(D/'.data.bin').read_bytes()
def vt(n):
 t=da.index(b'.?AV'+n+b'@NS_SPRJ@@')-16+0x3af9000
 for m in re.finditer(re.escape(u(t)),rd):
  i=m.start()-12
  if rd[i:i+4]==u(1) and rd[i+20:i+24]==u(i+0x2929000):
   j=rd.find(s.pack('<Q',0x142929000+i))+8
   print(hex(j+0x2929000),[hex(x-0x140000000) for x in s.unpack_from('<18Q',rd,j)])
if __name__=='__main__':vt(b'SprjChrTimeActModule')
