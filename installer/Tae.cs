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

    static byte[] PatchActions(byte[] current, XElement old, XElement next, bool undo, bool matchingOnly=false, string source=null) {
        var baseline = new Timeline(Data("c7400.tae.old"));
        var desired = new Timeline(Data("c7400.tae.new"));
        var live = new Timeline(current);
        var backups=new Dictionary<string,Timeline>();
        bool changed=false;
        foreach (var pair in desired.blocks) {
            long id=pair.Key;
            var original=baseline.blocks[id];
            if (id==3026) {
                byte[] retired;
                if (live.blocks.TryGetValue(id,out retired)) {
                    var hash=Hash(retired);
                    if (hash=="AFD62E882820BC6DC68AE497E410FDACE569EA39158877CA037DE3D4D1DF9D2D" ||
                        hash=="A2A791414A8FE65B8E6AFA6E39B8050966BF8FE3C77B7C2418BD436A6C6772F0") {
                        live.blocks[id]=original;
                        changed=true;
                    }
                }
                continue;
            }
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
                (id==20160 && Hash(block)=="C2F7EC69DA76D382131B40C0EF817A6C217479AB0C414C2C32FC29BBED302269") ||
                (id==20160 && Hash(block)=="88F018005292CD442B8522685ACB85991D412715F00CB2D608501C2565A2F64B") ||
                (id==20160 && Hash(block)=="B55AEE81D2D74C0F636FCE6CF6BDC6DE80ED1BFC9B61829D84C23A327C70ABC2") ||
                (id==20160 && Hash(block)=="CA765334F5B45624444417D5EED0B2D1F1D618BD2F17A24DEA78DBC6FF06FB0C") ||
                (id==20160 && Hash(block)=="E4CF9288EC13B58996A3C45AE767267EC428830598DE086F11769B26B167CAB9") ||
                (id==20160 && Hash(block)=="18310435D91817A6C02C8DEF1D4B280B07353A9B60DFADCA539380B31FD5EADD") ||
                (id==20160 && Hash(block)=="9397E85E41C2138EF2A681CB585B98054F27F8DE48D2BA7DA1EA04FFE525C1CF") ||
                (id==3061 && Hash(block)=="544B972FF80965D308CF902B3F7501A2EC69AC647F3012102F0E30FA5A4A5214") ||
                (id==3075 && Hash(block)=="26D5151B6EE630583210D814F42ECA7BFB06401490131F5E14844012396515A0") ||
                (id==3061 && Hash(block)=="B08522EC999B3D147BB39FFFF8E171FB77B14B0D2BB19815A667D78B95813FC6") ||
                (id==3075 && Hash(block)=="BAE0E79DF69012A50D245453D59BAC054CED34A38F8E90975FA163B3205BB3E1") ||
                (id==3040 && Hash(block)=="43F820A53EF6FC75FDF79D36E6B23B062DF47517944E5D417E20BE4C768F5295") ||
                (id==3040 && Hash(block)=="73283F18B98A24AA61811FCCA15D56D20C8DD21D5590312B2345B052D1EF29C1") ||
                (id==3040 && Hash(block)=="39ECB583B68FD8D19F62A319BDA59FD74E73844D3515E26E4CF7D71F89284FD7") ||
                (id==3060 && Hash(block)=="4123E144A5ACD9ADABD4913B06EF2CE71345139B8A1C7E7F661D80ADEDF31C98") ||
                (id==3080 && Hash(block)=="D48CF30894B59F5D484F2AF49010B91BC70BBF0041FB7E850AF14B7478578426");
            if (matchingOnly && !patched && !previousAction) continue;
            bool retained=prior!=null && Hash(block)==Field(prior,"hash");
            if (undo) {
                if (!patched && !previousAction && !block.SequenceEqual(original) && !retained)
                    throw new Exception("c7400.tae 动作冲突 " + id);
                var saved=prior==null ? null : Field(prior,"source");
                if (saved!=null) {
                    Timeline timeline;
                    if (!backups.TryGetValue(saved,out timeline)) {
                        timeline=new Timeline(Find(SoulsFormats.BND4.Read(Restore(saved)),"c7400.tae").Bytes);
                        backups.Add(saved,timeline);
                    }
                    original=timeline.blocks[id];
                }
            } else if (!patched || ours) {
                // A later mod can replace just one action while leaving our other actions intact.
                var action=new XElement("action",new XAttribute("id",id),new XAttribute("hash",Hash(pair.Value)));
                if (retained) action.SetAttributeValue("source",Field(prior,"source"));
                else if (!patched && !previousAction && !block.SequenceEqual(original))
                    action.SetAttributeValue("source",source);
                next.Add(action);
            }
            if (undo ? !block.SequenceEqual(original) : !patched) {
                live.blocks[id]=undo ? original : pair.Value;
                changed=true;
            }
        }
        return changed ? live.Write() : current;
    }
}
