from pathlib import Path
import struct as s,re,capstone
D=Path('D:/game/mod/sekiro_dump')
b=(D/'.text.bin').read_bytes()
def u(n):return s.pack('<I',n)
def dis(r,l=140):
 for i in capstone.Cs(capstone.CS_ARCH_X86,capstone.CS_MODE_64).disasm(b[r-4096:r-4096+l],r):print('%x'%i.address,i.mnemonic,i.op_str)
def refs(k):
 return [m.start()+4096 for m in re.finditer(re.escape(u(k)),b)]
if __name__=='__main__':
 print(b[0x9c5fe0-4096:0x9c5ff0-4096].hex())
 wlist=refs(607);print([hex(v) for v in refs(608) if any(abs(w-v)<800 for w in wlist)][:40])

