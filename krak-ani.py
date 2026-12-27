from pathlib import Path
import ctypes as c,struct,zlib
dll=c.CDLL(str(Path('oo2core_6_win64.dll').resolve()))
p=Path('c7400.anibnd.dcx')
h=bytearray(Path('../../chr/c7400.anibnd.dcx').read_bytes()[:76])
data=zlib.decompress(p.read_bytes()[76:])
out=c.create_string_buffer(len(data)*2)
f=dll.OodleLZ_Compress
f.argtypes=[c.c_int,c.c_void_p,c.c_longlong,c.c_void_p,c.c_int]+[c.c_void_p]*5
f.restype=c.c_longlong
size=f(8,data,len(data),out,6,None,None,None,None,None)
assert 0<size<len(data)
struct.pack_into('>II',h,28,len(data),size)
p.write_bytes(h+out.raw[:size]+bytes(-(76+size)%16))

