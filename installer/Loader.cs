using System;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Xml.Linq;
using System.Collections.Generic;

partial class Setup {
    const string Proxy="dinput8.dll", Engine="dinput8_modengine.dll", Ini="modengine.ini";
    const string Other=@"Emma-data\previous.dll", Chain=@"Emma-data\chain.txt";
    static string loaderStatus;
    static bool LoaderPath(string path) {
        return path==Ini || path==Proxy || path==Engine || path==Other || path==Chain;
    }

    sealed class Settings {
        readonly Encoding encoding;
        readonly byte[] bom;
        readonly string nl;
        readonly List<string> lines;
        readonly List<string> endings;
        readonly Dictionary<string,int> keys=new Dictionary<string,int>(Paths);
        readonly Dictionary<string,int> sections=new Dictionary<string,int>(Paths);
        static readonly Regex setting=new Regex(@"^([ \t]*([\w]+)[ \t]*=[ \t]*)(""[^""\r\n]*""|[^"";#\r\n]*?)([ \t]*(?:[;#][^\r\n]*)?)$");
        public Settings(byte[] bytes) {
            using (var stream=new StreamReader(new MemoryStream(bytes),new UTF8Encoding(false,true),true)) {
                try { stream.ReadToEnd(); encoding=stream.CurrentEncoding; }
                catch (DecoderFallbackException) { encoding=Encoding.Default; }
            }
            var preamble=encoding.GetPreamble();
            bom=bytes.Take(preamble.Length).SequenceEqual(preamble) ? preamble : new byte[0];
            var text=encoding.GetString(bytes,bom.Length,bytes.Length-bom.Length);
            nl=text.Contains("\r\n") ? "\r\n" : "\n";
            lines=Regex.Split(text,@"\r\n|\n|\r").ToList();
            endings=Regex.Matches(text,@"\r\n|\n|\r").Cast<Match>().Select(m=>m.Value).ToList();
            endings.Add("");
            if (text.Contains('\0') || !Bytes().SequenceEqual(bytes)) throw new Exception("无法无损读取 modengine.ini");
            Index();
        }
        public byte[] Bytes() { return bom.Concat(encoding.GetBytes(String.Concat(lines.Select((line,i)=>line+endings[i])))).ToArray(); }
        static string Section(string key) { return Paths.Equals(key,"chainDInput8DLLPath") ? "misc" : "files"; }
        void Index() {
            keys.Clear();
            sections.Clear();
            string section="";
            for (int i=0;i<lines.Count;i++) {
                var header=Regex.Match(lines[i],@"^\s*\[([^\]]+)\]");
                if (header.Success) {
                    section=header.Groups[1].Value.Trim();
                    if (Paths.Equals(section,"misc") || Paths.Equals(section,"files")) {
                        if (sections.ContainsKey(section)) throw new Exception("modengine.ini 重复分区 "+section);
                        sections.Add(section,i);
                    }
                    continue;
                }
                if (!Regex.IsMatch(lines[i],@"(?i)^\s*(useModOverrideDirectory|modOverrideDirectory|loadUXMFiles|chainDInput8DLLPath)\b")) continue;
                var match=setting.Match(lines[i]);
                var key=match.Groups[2].Value;
                if (!match.Success || keys.ContainsKey(key) || (section!="" && !Paths.Equals(section,Section(key))))
                    throw new Exception("modengine.ini 配置重复或格式有误\n"+lines[i]);
                keys.Add(key,i);
            }
        }
        public string Get(string key) {
            return keys.ContainsKey(key) ? setting.Match(lines[keys[key]]).Groups[3].Value : null;
        }
        void Insert(int index,string line) {
            if (index==lines.Count) {
                endings[index-1]=nl;
                endings.Add("");
            } else endings.Insert(index,nl);
            lines.Insert(index,line);
        }
        public void Set(string key,string value) {
            if (keys.ContainsKey(key)) {
                int index=keys[key];
                var m=setting.Match(lines[index]);
                if (value==null) { lines.RemoveAt(index); endings.RemoveAt(index); }
                else lines[index]=m.Groups[1].Value+value+m.Groups[4].Value;
            } else if (value!=null) {
                string section=Section(key);
                if (!sections.ContainsKey(section)) {
                    int first=keys.Where(k=>Section(k.Key)==section).Select(k=>k.Value).DefaultIfEmpty(lines.Count).Min();
                    Insert(first,"["+section+"]");
                    Index();
                }
                Insert(sections[section]+1,key+"="+value);
            }
            Index();
        }
        public void Require(string key,string value,XElement changes) {
            string old=Get(key);
            if (old==value || (old!=null && old.Trim('"')==value)) return;
            if (key=="useModOverrideDirectory" || key=="loadUXMFiles") {
                if (old!=null && !new[]{"","0","1"}.Contains(old.Trim('"'))) throw new Exception("配置值无效 "+key);
            }
            var item=changes.Elements("key").SingleOrDefault(e=>(string)e.Attribute("name")==key);
            if (item!=null && (string)item.Attribute("after")!=old) { item.Remove(); item=null; }
            if (item==null) {
                item=new XElement("key",new XAttribute("name",key));
                if (old!=null) item.SetAttributeValue("before",old);
                changes.Add(item);
            }
            item.SetAttributeValue("after",value);
            Set(key,value);
        }
    }

    static bool IsEngine(byte[] data) {
        if (data==null) return false;
        if (Hash(data)=="6EEEDBDAF656495922268D458E106ED9E646C350FBC57724A42CEBC0C3385505") return true;
        if (!NativeDll(data)) return false;
        return new[]{Encoding.ASCII,Encoding.Unicode}.Any(enc=>{
            string text=enc.GetString(data);
            return text.Contains("modengine.ini") && text.Contains("useModOverrideDirectory") && text.Contains("chainDInput8DLLPath");
        });
    }
    static bool NativeDll(byte[] data) {
        if (data.Length<256 || data[0]!='M' || data[1]!='Z') return false;
        int pe=BitConverter.ToInt32(data,60);
        return pe>=64 && pe<=data.Length-264 && BitConverter.ToInt32(data,pe)==0x4550 &&
            BitConverter.ToUInt16(data,pe+4)==0x8664 && (BitConverter.ToUInt16(data,pe+22)&0x2000)!=0 &&
            BitConverter.ToUInt16(data,pe+24)==0x20b && BitConverter.ToInt32(data,pe+248)==0;
    }

    static bool IsSpirit(byte[] proxy) {
        if (proxy==null || !NativeDll(proxy)) return false;
        var text=Encoding.ASCII.GetString(proxy);
        return text.Contains("battle_instinct.cfg") && (File.Exists("BI-Setup.exe") || text.Contains("dinput8_modengine.dll"));
    }

    static string ModDirectory(Settings config,XElement settings=null) {
        var dir=(config.Get("modOverrideDirectory") ?? "").Trim('"').Replace('/','\\').TrimEnd('\\');
        if (dir.StartsWith(@"\")) dir=dir.Substring(1);
        while (dir.StartsWith(@".\")) dir=dir.Substring(2);
        if (dir=="") { dir="mods"; if (settings!=null) config.Require("modOverrideDirectory","\"\\mods\"",settings); }
        Safe(dir);
        if (Regex.IsMatch(dir,@"(?i)^(Emma|BI)-(data|backups)(\\|$)")) throw new Exception("保留目录 "+dir);
        return dir;
    }

    static string Mods() {
        var raw=Observe(Ini);
        var config=new Settings(raw ?? Data(Ini));
        var previous=Record(Ini);
        var settings=state.Element("settings");
        if (settings==null) { settings=new XElement("settings"); state.Add(settings); }
        if (previous!=null && observed[Ini]!=(string)previous.Attribute("after")) previous.SetAttributeValue("external",true);
        var dir=ModDirectory(config,settings);
        config.Require("useModOverrideDirectory","1",settings);
        config.Require("loadUXMFiles","0",settings);
        var proxy=Observe(Proxy);
        var engine=Observe(Engine);
        var chain=(config.Get("chainDInput8DLLPath") ?? "").Trim('"').Replace('/','\\').TrimStart('\\');
        if (Paths.Equals(chain,Proxy) || Paths.Equals(chain,Engine)) throw new Exception("Mod Engine 循环链载 "+chain);
        bool direct=IsEngine(proxy);
        bool bi=IsSpirit(proxy);
        if (direct && engine!=null && IsEngine(engine) && observed[Proxy]!=observed[Engine])
            throw new Exception("加载器冲突：发现两份不同的 Mod Engine");
        if (File.Exists(Chain) && (Record(Chain)==null || Hash(Read(Chain))!=(string)Record(Chain).Attribute("after")))
            throw new Exception("链载记录冲突 "+Chain);
        if (bi) {
            loaderStatus="魄术链载";
            if (engine==null) Plan(Engine,Data("engine"),Record(Engine));
            else if (!IsEngine(engine)) throw new Exception("加载器冲突 "+Engine);
            if (Paths.Equals(chain,Dll)) config.Require("chainDInput8DLLPath","\"\"",settings);
        } else {
            loaderStatus="独立 Mod Engine";
            var links=new List<string>();
            if (Record(Other)!=null && direct) {
                var other=Record(Other);
                var original=Read(Other) ?? Restore((string)Record(Proxy).Attribute("before"));
                if (Hash(original)!=(string)other.Attribute("after")) throw new Exception("链载 DLL 冲突 "+Other);
                Component(Other,original);
                links.Add(Other);
            }
            if (proxy!=null && !direct) {
                if (Record(Proxy)!=null || !NativeDll(proxy) || File.Exists("BI-install.json")) throw new Exception("无法识别已有 dinput8.dll，请检查加载器");
                Component(Other,proxy);
                links.Add(Other);
            }
            if (!direct) Plan(Proxy,IsEngine(engine) ? engine : Data("engine"),Record(Proxy));
            if (chain!="" && !Paths.Equals(chain,Dll)) {
                Safe(chain);
                if (Paths.Equals(chain,Other) || chain.Contains("..") || !chain.EndsWith(".dll",StringComparison.OrdinalIgnoreCase) || !File.Exists(chain))
                    throw new Exception("链载目标无效 "+chain);
                var foreign=Observe(chain);
                if (!NativeDll(foreign) || IsEngine(foreign)) throw new Exception("不支持的链载目标 "+chain);
                if (proxy==null || observed[chain]!=observed[Proxy]) links.Add(chain);
            }
            if (Paths.Equals(chain,Dll) && Record(Chain)!=null) {
                if (!File.Exists(Chain)) throw new Exception("原有链载记录缺失 "+Chain);
                foreach (var path in Encoding.Unicode.GetString(Read(Chain)).Split('\n')) {
                    Safe(path);
                    if (path==Other) continue;
                    if (!File.Exists(path)) throw new Exception("链载目标缺失 "+path);
                    links.Add(path);
                }
            }
            if (links.Count>0) Component(Chain,Encoding.Unicode.GetBytes(String.Join("\n",links)));
            config.Require("chainDInput8DLLPath","\"\\dinput8_Emma.dll\"",settings);
        }
        var bytes=config.Bytes();
        if (Hash(bytes)!=observed[Ini]) Plan(Ini,bytes,previous);
        if (startup && edits.Count>0) throw new Exception("加载器或配置已变化，请退出游戏并重新安装《" + ModName + "》。");
        return dir;
    }

    static bool UndoLoader(string path,XElement record) {
        if (!LoaderPath(path)) return false;
        var current=Observe(path);
        if (current==null) return true;
        // A later BI installation owns the proxy and its engine configuration.
        if (path==Proxy && IsSpirit(current)) return true;
        if (path==Ini && Record(Proxy)!=null && IsSpirit(Read(Proxy))) {
            var shared=new Settings(current);
            if (Paths.Equals((shared.Get("chainDInput8DLLPath") ?? "").Trim('"').TrimStart('\\'),Dll)) {
                shared.Set("chainDInput8DLLPath","\"\"");
                edits.Add(path,shared.Bytes());
            }
            return true;
        }
        bool exact=observed[path]==(string)record.Attribute("after") && record.Attribute("external")==null;
        if (exact) edits.Add(path,Restore((string)record.Attribute("before")));
        else if (path==Ini) {
            var config=new Settings(current);
            foreach (var key in state.Element("settings").Elements("key")) {
                var name=(string)key.Attribute("name");
                if (config.Get(name)==(string)key.Attribute("after")) config.Set(name,(string)key.Attribute("before"));
            }
            var next=config.Bytes();
            if (!next.SequenceEqual(current)) edits.Add(path,next);
        } else throw new Exception("加载器已被其他程序修改，请检查 "+path);
        return true;
    }
}
