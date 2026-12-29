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
    static byte[] Encode(byte[] raw) {
        var blocks=new byte[(raw.Length+Chunk-1)/Chunk][];
        Parallel.For(0,blocks.Length,new ParallelOptions {MaxDegreeOfParallelism=4},i=>{
            int size=Math.Min(Chunk,raw.Length-i*Chunk);
            var part=new byte[size];
            Buffer.BlockCopy(raw,i*Chunk,part,0,size);
            var block=new byte[Chunk*2+4096];
            long n=OodleLZ_Compress(8,part,size,block,6,IntPtr.Zero,IntPtr.Zero,IntPtr.Zero,IntPtr.Zero,0);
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

    public static byte[] Update(byte[] input,byte[] effect,bool remove) {
        var pkg=BND4.Read(input);
        var entry=pkg.Files.SingleOrDefault(f=>String.Equals(Path.GetFileName(f.Name),Name,StringComparison.OrdinalIgnoreCase));
        bool matches=entry!=null && entry.Bytes.SequenceEqual(effect);
        if(entry!=null && !matches) {
            // Upgrade only known releases, including the old position markers.
            using(var sha=System.Security.Cryptography.SHA256.Create()) {
                string hash=BitConverter.ToString(sha.ComputeHash(entry.Bytes)).Replace("-","");
                if(hash!="3E28338B5717E20A33CD894248104F5123F934918BD8FF35EBE2FB69F6F17745" &&
                   hash!="BACCDBF68B3CF57324C90785BD066D773209A6CD2EFADD264D9E6B6F0D178DA8" &&
                   hash!="4AEF90FDB7252B563970CDEFF68324AFE44433E3FFF2229A81C72F52C2489237" &&
                   hash!="E8893D5C42D0E92869EECFB1AE8583D73EFD03CE969C9438FD88F0C30C460609" &&
                   hash!="CF3F17E65A1444F9BE750B42962C94889B51BF43EFF3D3968591D4515F18F02B" &&
                   hash!="C4715545E3AF35659F7BC478A971B6B39B191F1E25BC920B5DA238093B051B9C" &&
                   hash!="ABB1EC9A46CDC707CF583D2DAAD207D08119DBE201B398CCC81FFBAFF008D648" &&
                   hash!="1B061767D8DF9F07EB066C5B647C823501427D46AFD083AD677416622BEE1776" &&
                   hash!="D0A3039324C3AC1CE06C53DB6377420D87368FDB871A5A486D8685A794C2FFF5" &&
                   hash!="42D976B8AC946C87C141F8D7D81C249F4E33DDE078AB356D0545E6425C8E535B" &&
                   hash!="C4C78513E781F916B6494F94871A7ED0327F1DFB2DE63B7B36098C6BCCAD06F7" &&
                   hash!="90DEEB79AD46393BD27F3CC36C8DE9AE68BFBA5D7F7435812ADED71B7AF99231")
                    throw new InvalidDataException("公共特效编号 300953 已被其他修改使用");
            }
        }
        if(remove) {
            if(entry==null) return input;
            pkg.Files.Remove(entry);
        } else if(entry!=null) {
            if(matches) return input;
            entry.Bytes=effect;
        } else {
            var donor=pkg.Files.Single(f=>Path.GetFileName(f.Name)=="f000300053.fxr");
            int id=pkg.Files.Where(f=>f.Name.EndsWith(".fxr",StringComparison.OrdinalIgnoreCase)).Max(f=>f.ID)+1;
            if(id>=100000 || pkg.Files.Any(f=>f.ID==id)) throw new InvalidDataException("公共特效包条目编号冲突");
            int at=pkg.Files.FindLastIndex(f=>f.Name.EndsWith(".fxr",StringComparison.OrdinalIgnoreCase))+1;
            pkg.Files.Insert(at,new BinderFile(donor.Flags,id,donor.Name.Replace("f000300053.fxr",Name),effect));
        }
        var output=Encode(pkg.Write(DCX.Type.None));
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
