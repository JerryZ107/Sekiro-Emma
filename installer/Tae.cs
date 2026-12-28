using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using System.Xml.Linq;

partial class Setup {
    // Sekiro TAE 0x1000D. Keep raw event parameters, including unknown types.
    // Each normalized block begins with its 48-byte descriptor. All its pointers
    // are relative to this buffer, so moving an unrelated action is not an edit.
    sealed class Timeline {
        readonly byte[] prefix;
        readonly Dictionary<long,int> descriptors = new Dictionary<long,int>();
        readonly List<long> order = new List<long>();
        public readonly Dictionary<long,byte[]> blocks = new Dictionary<long,byte[]>();

        static int Offset(byte[] b,int pos) {
            return checked((int)BitConverter.ToInt64(b,pos));
        }
        static void Put(byte[] b,int pos,int value) {
            BitConverter.GetBytes(value).CopyTo(b,pos);
        }
        static void Move(byte[] block,int field,int origin,int target,int width=8) {
            int value = width==4 ? BitConverter.ToInt32(block,field) : Offset(block,field);
            if (value==0) return;
            int relative = value-origin;
            if (relative<0 || relative>block.Length-48) throw new InvalidDataException("TAE 跨动作引用");
            Put(block,field,checked(target+relative));
        }
        static void Relocate(byte[] block,int origin,int target) {
            int events = BitConverter.ToInt32(block,32);
            int groups = BitConverter.ToInt32(block,36);
            int e = Offset(block,0)-origin+48;
            int g = Offset(block,8)-origin+48;
            if (events<0 || groups<0 || events>block.Length/24 || groups>block.Length/32)
                throw new InvalidDataException("TAE 事件数量异常");
            for (int i=0;i<32;i+=8) Move(block,i,origin,target);
            Move(block,56,origin,target);
            Move(block,64,origin,target);
            for (int i=0;i<events;i++,e+=24) {
                int data = Offset(block,e+16)-origin+48;
                for (int j=0;j<24;j+=8) Move(block,e+j,origin,target);
                Move(block,data+8,origin,target);
            }
            for (int i=0;i<groups;i++,g+=32) {
                int count = Offset(block,g);
                int refs = Offset(block,g+8)-origin+48;
                Move(block,g+8,origin,target);
                Move(block,g+16,origin,target);
                if (count<0 || count>block.Length/4) throw new InvalidDataException("TAE 分组异常");
                for (int j=0;j<count;j++) Move(block,refs+4*j,origin,target,4);
            }
        }
        public Timeline(byte[] data) {
            if (data.Length<128 || BitConverter.ToInt32(data,0)!=0x20454154 ||
                BitConverter.ToInt32(data,8)!=0x1000d || BitConverter.ToInt32(data,12)!=data.Length)
                throw new InvalidDataException("c7400.tae 格式或长度异常");
            int count = BitConverter.ToInt32(data,84);
            int table = Offset(data,88);
            if (count<=0 || count>data.Length/16 || table<128 || table>data.Length-count*16)
                throw new InvalidDataException("TAE 动作索引异常");
            for (int i=0;i<count;i++) {
                long id = BitConverter.ToInt64(data,table+i*16);
                order.Add(id);
                descriptors.Add(id,Offset(data,table+i*16+8));
            }
            int first = Offset(data,descriptors[order[0]]+24);
            prefix = data.Take(first).ToArray();
            for (int i=0;i<count;i++) {
                int descriptor = descriptors[order[i]];
                int start = Offset(data,descriptor+24);
                int end = i+1<count ? Offset(data,descriptors[order[i+1]]+24) : data.Length;
                if (descriptor<0 || descriptor>first-48 || start<0 || end>data.Length || end-start<48)
                    throw new InvalidDataException("TAE 动作布局异常 " + order[i]);
                byte[] block = new byte[48+end-start];
                Buffer.BlockCopy(data,descriptor,block,0,48);
                Buffer.BlockCopy(data,start,block,48,end-start);
                Relocate(block,start,48);
                blocks.Add(order[i],block);
            }
        }
        public byte[] Write() {
            var output = new byte[prefix.Length+blocks.Values.Sum(b=>b.Length-48)];
            prefix.CopyTo(output,0);
            Put(output,12,output.Length);
            int start=prefix.Length;
            foreach (long id in order) {
                var block=(byte[])blocks[id].Clone();
                Relocate(block,48,start);
                Buffer.BlockCopy(block,0,output,descriptors[id],48);
                Buffer.BlockCopy(block,48,output,start,block.Length-48);
                start+=block.Length-48;
            }
            var check=new Timeline(output);
            foreach (long id in order)
                if (!blocks[id].SequenceEqual(check.blocks[id])) throw new Exception("TAE 回读失败 " + id);
            return output;
        }
    }

    static byte[] PatchActions(byte[] current, XElement old, XElement next, bool undo, bool matchingOnly=false) {
        var baseline = new Timeline(Data("c7400.tae.old"));
        var desired = new Timeline(Data("c7400.tae.new"));
        var live = new Timeline(current);
        bool changed=false;
        foreach (var pair in desired.blocks) {
            long id=pair.Key;
            var original=baseline.blocks[id];
            if (original.SequenceEqual(pair.Value)) continue;
            var prior=old==null ? null : old.Elements("action").SingleOrDefault(a=>(long)a.Attribute("id")==id);
            bool ours=old!=null && (!old.Elements("action").Any() || prior!=null);
            if (undo && !ours) continue;
            byte[] block;
            if (!live.blocks.TryGetValue(id,out block)) {
                if (matchingOnly) continue;
                throw new Exception("c7400.tae 缺少动作 " + id);
            }
            bool patched=block.SequenceEqual(pair.Value);
            bool previousAction =
                (id==3040 && Hash(block)=="39ECB583B68FD8D19F62A319BDA59FD74E73844D3515E26E4CF7D71F89284FD7") ||
                (id==3060 && Hash(block)=="4123E144A5ACD9ADABD4913B06EF2CE71345139B8A1C7E7F661D80ADEDF31C98") ||
                (id==3080 && Hash(block)=="D48CF30894B59F5D484F2AF49010B91BC70BBF0041FB7E850AF14B7478578426");
            if (matchingOnly && !patched && !previousAction) continue;
            if (!patched && !previousAction && !block.SequenceEqual(original) && (prior==null || Hash(block)!=(string)prior.Attribute("hash")))
                throw new Exception("c7400.tae 动作冲突 " + id);
            if (!undo && (!patched || ours))
                next.Add(new XElement("action",new XAttribute("id",id),new XAttribute("hash",Hash(pair.Value))));
            if (undo ? !block.SequenceEqual(original) : !patched) {
                live.blocks[id]=undo ? original : pair.Value;
                changed=true;
            }
        }
        return changed ? live.Write() : current;
    }
}
