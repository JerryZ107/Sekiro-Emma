from pathlib import Path
import ctypes as c,struct
dll=c.CDLL(str(Path('oo2core_6_win64.dll').resolve()))
def unpack(p):
 b=Path(p).read_bytes()
 n,m=struct.unpack_from('>II',b,28)
 out=c.create_string_buffer(n)
 assert dll.OodleLZ_Decompress(b[76:],m,out,n,1,0,0,None,0,None,None,None,0,3)==n
 print(p,len(b),b[:76].hex(),out.raw[:64].hex())
 return out.raw
if __name__=='__main__':
 for ext in ['anibnd','behbnd']:
  p='c7400.'+ext+'.dcx'
  a=unpack('../../chr/'+p);b=unpack(p)
  print([(i,x,y) for i,(x,y) in enumerate(zip(a[:600],b[:600])) if x!=y][:30])
