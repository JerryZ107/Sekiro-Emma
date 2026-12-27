import struct,re,xml.etree.ElementTree as et
def rows(name,n):
 off=0;fields={}
 for f in et.parse('D:/game/mod/fromsoftware-rs/tools/param-generator/params/sekiro/'+name+'.xml').findall('.//Field'):
  a=f.get('Def'); k=a.split()[0]; b=re.search(r':(\d+)',a); l=re.search(r'\[(\d+)\]',a)
  size=int(b[1]) if b else int(re.search(r'\d+',k)[0])*(int(l[1]) if l else 1)
  if not b:off=(off+7)//8*8
  if k in ('s32','f32','u16') and not b:fields[a.split()[1]]=(off//8,dict(s32='i',f32='f',u16='H')[k])
  off+=size
 print(off,n*8)
 return {i:{a:struct.unpack_from('<'+k,r,x)[0] for a,(x,k) in fields.items()} for i,r in struct.iter_unpack('<i%ds'%n,open(str(n)+'.bin','rb').read())}
sp=rows('SpEffect',1088);v=rows('SpEffectVfx',184)
for i,x in sp.items():
 if i in (300200,150301,150311,106065) or (x['changeHpRate']<0 and x['vfxId']>0 and i>10000 and i<11000):print(i,*[x[k] for k in ['changeHpRate','effectEndurance','motionInterval','vfxId','vfxId1']],list(v.get(x['vfxId'],{}).items())[:4])

