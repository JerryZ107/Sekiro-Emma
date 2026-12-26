import struct as s
from pathlib import Path
b=bytearray(Path('emma.tae').read_bytes())
def read(fmt,o):return s.unpack_from('<'+fmt,b,o)
def anim(n):
 o=dict(read('QQ',272+i*16) for i in range(186))[n]
 return o,read('4Q4i',o)
def events(n):
 o,(e,g,t,h,c,d,f,_)=anim(n)
 for i in range(c):
  a,z,p=read('3Q',e+i*24)
  yield i,read('I',p)[0],round(read('f',a)[0],3),round(read('f',z)[0],3),b[p+16:p+24].hex()
if __name__=='__main__':
 for n in (5202,5203,3080,3061):
  print(n,' '.join(str(i[1]) for i in events(n)))
 for row in events(5202):print(*row)
