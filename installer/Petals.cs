using System;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading.Tasks;
using SoulsFormats;

public static class Petals {
    public const string Name="f000300953.fxr";
    const int Chunk=262144;
    [DllImport("msvcrt.dll",CallingConvention=CallingConvention.Cdecl)]
    static extern int memcmp(byte[] a,byte[] b,UIntPtr count);

    [DllImport("oo2core_6_win64.dll",CallingConvention=CallingConvention.Cdecl)]
    static extern long OodleLZ_Compress(int codec,byte[] input,long size,[Out] byte[] output,int level,
        IntPtr options,IntPtr dictionary,IntPtr lrm,IntPtr scratch,long scratchSize);

    // Sekiro streams the effects archive in independently decodable blocks.
    static byte[] Encode(byte[] raw,int level) {
        var blocks=new byte[(raw.Length+Chunk-1)/Chunk][];
        Parallel.For(0,blocks.Length,new ParallelOptions {MaxDegreeOfParallelism=4},i=>{
            int size=Math.Min(Chunk,raw.Length-i*Chunk);
            var part=new byte[size];
            Buffer.BlockCopy(raw,i*Chunk,part,0,size);
            var block=new byte[Chunk*2+4096];
            long n=OodleLZ_Compress(8,part,size,block,level,IntPtr.Zero,IntPtr.Zero,IntPtr.Zero,IntPtr.Zero,0);
            if(n<=0 || n>block.Length || (block[0]&128)==0) throw new InvalidDataException("KRAK 分块压缩失败");
            Array.Resize(ref block,(int)n);
            blocks[i]=block;
        });
        int length=blocks.Sum(x=>x.Length);
        var result=new byte[checked((76+length+15)&~15)];
        string header="44435800000110000000001800000024000000440000004C444353000000000000000000444350004B52414B0000002006000000000000000000000000000000000101004443410000000008";
        for(int i=0;i<76;i++) result[i]=Convert.ToByte(header.Substring(2*i,2),16);
        for(int i=0;i<4;i++) {
            result[31-i]=(byte)(raw.Length>>(8*i));
            result[35-i]=(byte)(length>>(8*i));
        }
        int at=76;
        foreach(var block in blocks){Buffer.BlockCopy(block,0,result,at,block.Length);at+=block.Length;}
        return result;
    }

    public static byte[] Update(byte[] input,byte[] effect,bool remove,byte[] prior=null,string installedHash=null,int level=6) {
        var pkg=BND4.Read(input);
        var entry=pkg.Files.SingleOrDefault(f=>String.Equals(Path.GetFileName(f.Name),Name,StringComparison.OrdinalIgnoreCase));
        bool matches=entry!=null && entry.Bytes.SequenceEqual(effect);
        if(remove) {
            if(entry==null) return input;
            if(!matches) {
                using(var sha=System.Security.Cryptography.SHA256.Create())
                    if(BitConverter.ToString(sha.ComputeHash(entry.Bytes)).Replace("-","")!=installedHash)
                        throw new InvalidDataException("卸载冲突 "+Name);
            }
            if(prior==null) pkg.Files.Remove(entry);
            else entry.Bytes=prior;
        } else if(entry!=null) {
            if(matches) return input;
            entry.Bytes=effect;
        } else {
            var donor=pkg.Files.Single(f=>Path.GetFileName(f.Name)=="f000300053.fxr");
            int id=pkg.Files.Where(f=>f.Name.EndsWith(".fxr",StringComparison.OrdinalIgnoreCase)).Max(f=>f.ID)+1;
            while(id<100000 && pkg.Files.Any(f=>f.ID==id)) id++;
            if(id>=100000) throw new InvalidDataException("公共特效包条目编号冲突");
            int at=pkg.Files.FindLastIndex(f=>f.Name.EndsWith(".fxr",StringComparison.OrdinalIgnoreCase))+1;
            pkg.Files.Insert(at,new BinderFile(donor.Flags,id,donor.Name.Replace("f000300053.fxr",Name),effect));
        }
        var output=Encode(pkg.Write(DCX.Type.None),level);
        var read=BND4.Read(output);
        if(read.Files.Count!=pkg.Files.Count) throw new InvalidDataException("公共特效包数量异常");
        for(int i=0;i<pkg.Files.Count;i++){
            var a=pkg.Files[i];var b=read.Files[i];
            if(a.ID!=b.ID || a.Name!=b.Name || a.Flags!=b.Flags || a.Bytes.Length!=b.Bytes.Length ||
                memcmp(a.Bytes,b.Bytes,(UIntPtr)a.Bytes.Length)!=0)
                throw new InvalidDataException("特效回读异常 "+a.Name);
        }
        return output;
    }
}
