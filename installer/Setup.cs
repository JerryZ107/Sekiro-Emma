using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using System.Windows.Forms;
using System.Xml.Linq;
using SoulsFormats;

[assembly: AssemblyTitle(Setup.ModName + " 安装器")]
[assembly: AssemblyProduct(Setup.ModName)]
[assembly: AssemblyFileVersion("1.2.35.0")]
[assembly: AssemblyInformationalVersion("1.2.35")]
partial class Setup {
    internal const string ModName = "杀死一只知更鸟";
    const string Dll = "dinput8_Emma.dll";
    const string Runtime = @"Emma-data\Emma.exe";
    const string Journal = @"Emma-data\install.xml";
    static readonly string[] MapAi = { @"script\m11_01_00_00.luabnd.dcx", @"script\m11_02_00_00.luabnd.dcx" };
    static string AiKind(string path) {
        if (path.EndsWith(@"\"+Ai,StringComparison.OrdinalIgnoreCase)) return "ai";
        foreach (var map in MapAi)
            if (path.EndsWith(@"\"+map,StringComparison.OrdinalIgnoreCase)) return Path.GetFileName(map);
        return null;
    }
    const string Ai = @"script\aicommon.luabnd.dcx";
    const string Ani = @"chr\c7400.anibnd.dcx";
    const string Beh = @"chr\c7400.behbnd.dcx";
    const string Sfx = @"sfx\sfxbnd_commoneffects.ffxbnd.dcx";
    static bool IsPetals(string path) { return path.EndsWith(@"\"+Sfx,StringComparison.OrdinalIgnoreCase); }
    static readonly string[] Graphs = { "c9997.hkx" };
    static bool IsBehavior(string path) { return path.EndsWith(@"\"+Beh,StringComparison.OrdinalIgnoreCase); }
    static readonly string[] Scripts = { "740000_battle.lua", "740000_logic.lua" };
    static readonly string[] Motions = { "c7400.tae", "a000_003006.hkx", "a000_003066.hkx", "a000_003026.hkx", "a000_003068.hkx", "a000_003040.hkx", "a000_003075.hkx" };
    static readonly string Self = Assembly.GetExecutingAssembly().Location;
    static readonly StringComparer Paths = StringComparer.OrdinalIgnoreCase;
    static readonly Dictionary<string,string> observed = new Dictionary<string,string>(Paths);
    static readonly Dictionary<string,byte[]> edits = new Dictionary<string,byte[]>(Paths);
    static XElement state;
    static bool startup, silent, uninstall;
    static string game, version;
    static int bundles;

    static byte[] Data(string name) {
        using (var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream(name)) {
            if (stream == null) throw new InvalidDataException(name);
            using (var reader = new BinaryReader(stream)) return reader.ReadBytes((int)stream.Length);
        }
    }

    [STAThread]
    static int Main(string[] args) {
        AppDomain.CurrentDomain.AssemblyResolve += (sender, e) =>
            new AssemblyName(e.Name).Name == "SoulsFormats" ? Assembly.Load(Data("SoulsFormats.dll")) : null;
        try {
            startup = args.Length == 1 && args[0] == "startup";
            silent = !startup && args.Length > 0;
            if (startup) game = Directory.GetParent(Path.GetDirectoryName(Self)).FullName;
            else if (silent) {
                if (args.Length < 2 || !new[]{"install","check","uninstall","recover","scan","disable","forget"}.Contains(args[0]) ||
                    (args.Length > 2 && new[]{"scan","check","recover"}.Contains(args[0])))
                    throw new ArgumentException("Emma-Setup.exe install|check|scan|uninstall|disable|forget|recover <游戏目录> [Mod目录…]");
                game = Path.GetFullPath(args[1]);
                uninstall = args[0] == "uninstall" || args[0]=="forget" || args[0]=="disable";
                targets=args.Skip(2).Distinct(Paths).ToArray();
            } else {
                Application.EnableVisualStyles();
                Application.SetCompatibleTextRenderingDefault(false);
                Application.Run(new InstallerWindow(Self));
                return 0;
            }
            Directory.SetCurrentDirectory(game);
            game = Environment.CurrentDirectory;
            if (!File.Exists("sekiro.exe")) throw new Exception("未找到 sekiro.exe");
            using (var mutex = new System.Threading.Mutex(false,@"Local\SekiroEmmaSetup")) {
                try {
                    if (!mutex.WaitOne(0)) throw new Exception("已有《" + ModName + "》安装任务正在运行");
                } catch (System.Threading.AbandonedMutexException) { }
                try {
                    operation=args[0];
                    if (Read(Pending)!=null) {
                        if (operation=="check" || operation=="scan" || startup) throw new Exception("检测到未完成的写入，请退出游戏后重新检测并确认恢复。");
                        CheckGame();
                        Recover();
                        if (operation=="recover") {
                            WriteMessage(Console.OpenStandardOutput(),"已撤销上次中断的写入");
                            return 0;
                        }
                    }
                    if (operation!="recover") Run(operation=="check");
                } finally { mutex.ReleaseMutex(); }
            }
            return inactive ? 13 : 0;
        } catch (Exception ex) {
            if (silent) WriteMessage(Console.OpenStandardError(),ex.Message);
            else MessageBox.Show(ex.Message + "\n\n请退出游戏后运行 Emma-Setup.exe 检查。","《" + ModName + "》安装失败",MessageBoxButtons.OK,MessageBoxIcon.Error);
            return 1;
        }
    }

    static void WriteMessage(Stream output, string message) {
        var bytes = System.Text.Encoding.UTF8.GetBytes(message + Environment.NewLine);
        output.Write(bytes,0,bytes.Length);
    }

    static string Hash(byte[] data) {
        if (data == null) return "-";
        using (var sha = new SHA256Cng()) return BitConverter.ToString(sha.ComputeHash(data)).Replace("-","");
    }

    static void Safe(string path) {
        if (String.IsNullOrEmpty(path) || Path.IsPathRooted(path) || path.Contains(":"))
            throw new Exception("路径无效 " + path);
        var dir = game;
        foreach (var part in path.Split('\\','/')) {
            if (part.Length == 0 || part.Trim() != part || part.EndsWith(".") || part.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0)
                throw new Exception("路径无效 " + path);
            dir = Path.Combine(dir,part);
            if ((File.Exists(dir) || Directory.Exists(dir)) && (File.GetAttributes(dir) & FileAttributes.ReparsePoint) != 0)
                throw new Exception("请检查重定向路径 " + dir);
        }
    }

    static byte[] Read(string path) {
        Safe(path);
        if (Directory.Exists(path)) throw new IOException("目标是目录 " + path);
        return File.Exists(path) ? File.ReadAllBytes(path) : null;
    }

    static byte[] Observe(string path) {
        var data = Read(path);
        string hash=Hash(data), first;
        if (observed.TryGetValue(path,out first) && first!=hash) throw new IOException("文件已变化 "+path);
        observed[path]=hash;
        return data;
    }

    static XElement Record(string path) {
        return state.Elements("file").SingleOrDefault(e => Paths.Equals((string)e.Attribute("path"),path));
    }

    static string Backup(string hash) {
        if (!Regex.IsMatch(hash,"^[A-F0-9]{64}$")) throw new Exception("备份索引异常");
        return @"Emma-backups\" + hash;
    }

    static byte[] Restore(string hash) {
        if (hash == "-") return null;
        var bytes = Read(Backup(hash));
        if (bytes == null || Hash(bytes) != hash) throw new Exception("备份缺失或损坏 " + hash);
        return bytes;
    }

    static void Plan(string path, byte[] next, XElement record) {
        if (observed[path] == Hash(next)) return;
        edits.Add(path,next);
        if (record == null) {
            record = new XElement("file", new XAttribute("path",path), new XAttribute("before",observed[path]));
            state.Add(record);
        }
        record.SetAttributeValue("after",Hash(next));
    }

    static void Component(string path, byte[] next) {
        Observe(path);
        var record = Record(path);
        if (observed[path] == Hash(next)) return;
        if (startup) throw new Exception("组件已变化，请退出游戏后重新安装 " + path);
        if (record!=null && observed[path]!="-" && observed[path]!=Field(record,"after")) {
            record.Remove();
            record=null;
        }
        Plan(path,next,record);
    }

    static BinderFile Find(BND4 package, string name) {
        var matches = package.Files.Where(f => Paths.Equals(Path.GetFileName(f.Name),name)).ToArray();
        if (matches.Length > 1) throw new Exception("资源包内存在重复条目 " + name);
        return matches.SingleOrDefault();
    }

    static byte[] Pack(BND4 package) {
        // Yabber reads KRAK but writes these bundles as Sekiro DFLT, like the mod build.
        var compression = package.Compression == DCX.Type.SekiroKRAK ? DCX.Type.SekiroDFLT : package.Compression;
        var bytes = package.Write(compression);
        var check = BND4.Read(bytes);
        if (compression != check.Compression || package.Files.Count != check.Files.Count)
            throw new Exception("资源包结构校验失败");
        for (int i=0; i<package.Files.Count; ++i) {
            var a = package.Files[i];
            var b = check.Files[i];
            if (a.ID != b.ID || a.Name != b.Name || a.Flags != b.Flags || !a.Bytes.SequenceEqual(b.Bytes))
                throw new Exception("回读校验失败 " + a.Name);
        }
        return bytes;
    }

    static bool PreviousClip(string name,byte[] data) {
        if (name=="c9997.hkx") return Hash(data)=="22112D777D3AEAFF27DE0DB05FD1EBC6A22CC8A78593739A12C24B4E90A5DC03";
        if (name=="a000_003026.hkx") return Hash(data)=="CEBFB41C320208A0F7236FADEBD62B9B65734D86E06F84AC6AC4CEC646D0AF64" ||
            Hash(data)=="42EB3D0DE59A3EF7C77ACFAC3D121807C74C739309B0B4FE2E0DF991AED7ED21";
        return name=="a000_003075.hkx" && (Hash(data)=="4C7EBE094F5DB3049B38BF3C796E7E85DA969D52F36DFB69C4B0B8CC6128DB5F" ||
            Hash(data)=="4EC2CBDD1C17F45657CC50EE2EF44493551A1138A6F7FFED9605F4285484DBE1");
    }

    static bool PreviousBattle(string name,byte[] data) {
        if (name==Scripts[1]) return Hash(data)=="E284E077567BB66083FA0F28229414DAF680987558C52652F43D54C0C652AA8F" ||
            Hash(data)=="CB59EC2CED20BD0E918BBB974ED1BCBADEE69FA127BA803989F384BAA3218882" ||
            Hash(data)=="0B45959371629267738C2E0176D05D9CAA6B1EBB06D5F7E1A51D6097D520AD39" ||
            Hash(data)=="B67915342B7141BE8EDAA179321896CAAFACBC0E1146668C217BCD179EDAF3CD";
        if (name!=Scripts[0]) return false;
        var digest=Hash(data);
        return digest=="F106A0226FB5533341534EA4523A5FC7285CA250CCBB24B3173C9099E5C9B44F" ||
            digest=="BAEE579ED988C161D5B2794A03C11C0D50E61AC646D90E1CE1C1973A3E1C2FC0" ||
            digest=="80B0BCC64D6948AEB938B7BF986CE71D7707075819137522D29ADC3B09AAC592" ||
            digest=="2A64E9C73CF3E95C0DA8348BF887FA8F7D10B570AF96BD2D6CD8EEE195522F87" ||
            digest=="011C5AAB71582217FE17E13B9B37B1866DCC644030FB7FEB641DDACCF67AC72D" ||
            digest=="2F962222DBCBD53B6BE61C1475E611D082EFED4C2011B74092C25AFAE51DB0A9" ||
            digest=="4C61D783391AB35608991CD9595BC8610D3873A38A240E7A108B1C5EC116E527" ||
            digest=="C32DEBA71949F8B9247943584BB2F2159A68D1DAEA075223DB2F6FCC564323B6" ||
            digest=="2FBD005275ADE644B09D183388B2C352BAC4368E5B0E961A3B65E8FCAEDD04EB" ||
            digest=="52AE9CAC237F14D8ED8DAD6F7499BC7F8AA83983849A9C27E14867F710D45570" ||
            digest=="DB944C27E76EF349D3C774DC09D95F5C89D68ACB4E93B68BA9890F4AE69B2F15" ||
            digest=="8F81EA6538333FFC752FA0455425ED8AA1E05F3235681E529CD72F8B18E0297B" ||
            digest=="03FF5EDFEE1B4F4BC952D5D894571A4746B2E9A93C4E87298EB801E1BD699FEE" ||
            digest=="3F0F179B60E69CBA7C51AD53EB1CE0CD2FD7BB403C8C06E6E141D4E128238A4A" ||
            digest=="438E627A1201C6E964DC44946E7582AA8B9E6E3EE9B7435573D33652E0433A28";
    }

    static void MergePetals(string path) {
        var input=Observe(path);
        var seen=state.Elements("seen").SingleOrDefault(e=>Paths.Equals((string)e.Attribute("path"),path));
        if(seen!=null && input!=null && observed[path]==(string)seen.Attribute("hash") &&
            version==(string)seen.Attribute("version")) return;
        if(seen!=null) seen.Remove();
        var record=Record(path);
        bool repair=input==null && record!=null && Field(record,"before")!="-";
        if (repair) input=Restore(Field(record,"before"));
        byte[] output=input==null ? Data("petals.base") : Petals.Update(input,Data(Petals.Name+".new"),false);
        if(output!=input || repair) {
            if(!repair && record!=null && observed[path]!=(string)record.Attribute("after")) {
                var effect=Find(BND4.Read(input),Petals.Name);
                if(effect!=null && Hash(effect.Bytes)==Field(record.Element("entry"),"after"))
                    record.SetAttributeValue("external",true);
                else {
                    record.Remove();
                    record=null;
                }
            }
            Plan(path,output,record);
            Record(path).ReplaceNodes(new XElement("entry",new XAttribute("name",Petals.Name),
                new XAttribute("after",Hash(Data(Petals.Name+".new")))));
            bundles++;
        }
        state.Add(new XElement("seen",new XAttribute("path",path),new XAttribute("hash",Hash(output)),
            new XAttribute("version",version)));
    }

    static void Merge(string path, string kind, string[] names) {
        var input = Observe(path);
        var record = Record(path);
        // Cache manually installed files too, without claiming them during uninstall.
        var seen = state.Elements("seen").SingleOrDefault(e => Paths.Equals((string)e.Attribute("path"),path));
        if (seen != null && observed[path] != "-" && observed[path] == (string)seen.Attribute("hash")
            && (string)seen.Attribute("version") == version) return;
        if (seen != null) seen.Remove();
        bool repair=input==null && record!=null && Field(record,"before")!="-";
        if (repair) input=Restore(Field(record,"before"));
        var source = repair ? Field(record,"before") : observed[path];
        var package = BND4.Read(input ?? Data(kind+".base"));
        var owned = new List<XElement>();
        bool changed = false;
        foreach (var name in names) {
            var entry = Find(package,name);
            // Resurrection centralizes AI. Never inject missing scripts into its map stubs.
            if (entry == null && names==Scripts && kind != "ai") continue;
            if (name=="a000_003026.hkx") {
                if (entry!=null && PreviousClip(name,entry.Bytes)) {
                    entry.Bytes=Data(name+".old");
                    changed=true;
                }
                continue;
            }
            var desired = Data(name+".new");
            var old = record == null ? null : record.Elements("entry").SingleOrDefault(e => (string)e.Attribute("name")==name);
            if (entry != null && entry.Bytes.SequenceEqual(desired)) {
                if (old != null && (string)old.Attribute("after") == Hash(desired)) owned.Add(old);
                continue;
            }
            bool retained=old!=null && entry!=null && Hash(entry.Bytes)==Field(old,"after");
            var item = new XElement("entry",new XAttribute("name",name));
            if (name=="c7400.tae" && entry!=null) {
                var patched = PatchActions(entry.Bytes,old,item,false,false,source);
                if (patched==entry.Bytes) {
                    if (item.HasElements) owned.Add(old);
                    continue;
                }
                entry.Bytes=patched;
            } else if (entry == null) {
                if (kind != "ai") throw new Exception("缺失动作条目 " + name);
                int id = name == Scripts[0] ? 2211 : 2212;
                while (package.Files.Any(f => f.ID == id)) id=checked(id+1);
                entry = new BinderFile(SoulsFormats.Binder.FileFlags.x40,id,@"N:\NTC\data\Target\INTERROOT_win64\script\ai\out\bin\"+name,desired);
                int at = package.Files.FindIndex(f => f.ID > id);
                package.Files.Insert(at < 0 ? package.Files.Count : at,entry);
            } else {
                entry.Bytes = desired;
            }
            changed = true;
            item.SetAttributeValue("after",Hash(entry.Bytes));
            // Each entry can have a different baseline after a partial mod replacement.
            item.SetAttributeValue("source",retained ? Field(old,"source") ?? Field(record,"before") : source);
            owned.Add(item);
        }
        var output = changed ? Pack(package) : input;
        state.Add(new XElement("seen",new XAttribute("path",path),new XAttribute("hash",Hash(output)),
            new XAttribute("version",version)));
        if (!changed && !repair) return;
        // A new mod may have replaced the whole bundle, or kept some patched entries.
        // Only an untouched installation can safely restore the old bundle wholesale.
        if (!repair && record != null && observed[path] != (string)record.Attribute("after")) {
            if (owned.Any(item => item.Parent == record || Field(item,"source")!=source || RecordOwns(record,item))) record.SetAttributeValue("external",true);
            else { record.Remove(); record = null; }
        }
        Plan(path,output,record);
        record = Record(path);
        record.ReplaceNodes(owned);
        bundles++;
    }

    static bool RecordOwns(XElement record, XElement item) {
        return item.HasElements && record.Elements("entry").Any(e=>(string)e.Attribute("name")==(string)item.Attribute("name"));
    }

    static void Undo(XElement record) {
        string path = (string)record.Attribute("path");
        Safe(path);
        if (UndoLoader(path,record)) return;
        var kind = AiKind(path);
        bool ai = kind != null;
        if (!ai && !IsPetals(path) && !IsBehavior(path) && !path.EndsWith(@"\"+Ani,StringComparison.OrdinalIgnoreCase) && path != Runtime && path != Dll)
            throw new Exception("未知安装记录 " + path);
        var current = Observe(path);
        if (current == null) return;
        var before = Restore((string)record.Attribute("before"));
        if (record.Attribute("external") == null && observed[path] == (string)record.Attribute("after")) {
            edits.Add(path,before);
            return;
        }
        if (!record.HasElements) throw new Exception("安装后组件已更改 " + path);
        if (IsPetals(path)) {
            var priorEffect=before==null ? null : Find(BND4.Read(before),Petals.Name);
            var cleaned=Petals.Update(current,Data(Petals.Name+".new"),true,
                priorEffect==null ? null : priorEffect.Bytes,Field(record.Element("entry"),"after"));
            if(cleaned!=current) edits.Add(path,cleaned);
            return;
        }
        var package = BND4.Read(current);
        var baseline = (kind ?? (IsBehavior(path) ? "beh" : "ani"))+".base";
        var original = BND4.Read(before ?? Data(baseline));
        bool changed = false;
        foreach (var item in record.Elements("entry")) {
            var name = (string)item.Attribute("name");
            if (!(ai ? Scripts : IsBehavior(path) ? Graphs : Motions).Contains(name)) throw new Exception("未知条目 " + name);
            var file = Find(package,name);
            if (file==null) continue;
            if (name=="c7400.tae") {
                var reversed=PatchActions(file.Bytes,item,null,true);
                if (reversed!=file.Bytes) { file.Bytes=reversed; changed=true; }
                continue;
            }
            var source=(string)item.Attribute("source");
            var prior = Find(original,name);
            if (source!=null && source!=(string)record.Attribute("before"))
                prior=Find(BND4.Read(Restore(source) ?? Data(baseline)),name);
            if (prior != null && prior.Bytes.SequenceEqual(file.Bytes)) continue;
            if (Hash(file.Bytes) != (string)item.Attribute("after")) throw new Exception("卸载冲突 " + path + " / " + name);
            if (prior == null) package.Files.Remove(file);
            else file.Bytes = prior.Bytes;
            changed = true;
        }
        if (changed) edits.Add(path,Pack(package));
    }

    static void CheckGame() {
        if (startup) return;
        foreach (var process in Process.GetProcessesByName("sekiro")) {
            using (process) {
                if (!process.HasExited && Paths.Equals(process.MainModule.FileName,Path.Combine(game,"sekiro.exe")))
                    throw new Exception("请先退出只狼");
            }
        }
    }

    static void VerifyInputs() {
        CheckGame();
        foreach (var file in observed)
            if (Hash(Read(file.Key)) != file.Value) throw new Exception("合并期间文件已变化 " + file.Key);
    }

    static void Replace(string path, byte[] bytes, string expected) {
        Safe(path);
        if (bytes == null) {
            if (Hash(Read(path)) != expected) throw new IOException("文件已变化 " + path);
            File.Delete(path);
            return;
        }
        Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(path)));
        var temp = path+"."+Guid.NewGuid().ToString("N")+".tmp";
        try {
            using (var stream = new FileStream(temp,FileMode.CreateNew,FileAccess.Write,FileShare.None)) {
                stream.Write(bytes,0,bytes.Length);
                stream.Flush(true);
            }
            if (Hash(Read(temp)) != Hash(bytes) || Hash(Read(path)) != expected)
                throw new IOException("写入校验失败 " + path);
            if (expected == "-") File.Move(temp,path);
            else File.Replace(temp,path,null);
        } finally { if (File.Exists(temp)) File.Delete(temp); }
    }

    static void Publish() {
        foreach (var path in edits.Keys) {
            string hash = observed[path];
            if (hash == "-") continue;
            string backup = Backup(hash);
            if (Read(backup) == null) Replace(backup,Read(path),"-");
            Restore(hash);
        }
        VerifyInputs();
        CommitBatch();
    }

    static void Run(bool check) {
        if (!check && operation!="scan") CheckGame();
        if (!uninstall && operation!="scan" && !File.Exists("oo2core_6_win64.dll")) throw new Exception("缺少只狼的 oo2core_6_win64.dll");
        var previous = Observe(Journal);
        if (previous == null && startup) throw new Exception("《" + ModName + "》安装记录缺失");
        state = previous == null ? new XElement("emma") : XElement.Parse(System.Text.Encoding.UTF8.GetString(previous));
        if (state.Name != "emma") throw new Exception("安装记录无效");
        active=ModDirectory(new Settings(Observe(Ini) ?? Data(Ini)));
        // A registered folder carries its marker when moved. An unmarked
        // replacement at the same path must not inherit activation on startup.
        if (startup && Field(state,"format")=="2" && Observe(Path.Combine(active,Marker))==null) {
            inactive=true;
            return;
        }
        string stamp=startup ? TryStamp() : null;
        if (stamp!=null && File.Exists(Cache) && Hash(Read(Cache))==Hash(System.Text.Encoding.Unicode.GetBytes(stamp))) return;
        DiscoverInstances();
        if (operation=="scan") { ReportInstances(); return; }
        var token=Environment.GetEnvironmentVariable("EMMA_SELECTION");
        if (!startup && !check && !String.IsNullOrEmpty(token) && token!=Snapshot())
            throw new Exception("目录、资源或安装记录发生变化，请重新检测。");
        string result;
        bool cacheable=false;
        if (uninstall) {
            result=RemoveSelected(previous!=null);
        } else {
            var currentInstance=Instance(active);
            bool disabled=currentInstance!=null && !Enabled(active);
            if (startup && !Enabled(active)) { inactive=true; return; }
            state.SetAttributeValue("version",InstallerWindow.Release);
            if (!Paths.Equals(Mods(),active)) throw new Exception("Mod 目录发生变化");
            if (startup) {
                // The helper already runs from this path. Read it once, without a second comparison.
                Observe(Runtime);
                version=observed[Runtime];
                var worker=Record(Runtime);
                if (worker!=null && version!=(string)worker.Attribute("after")) throw new Exception("启动检查程序已变化");
            } else {
                var helper=File.ReadAllBytes(Self);
                version=Hash(helper);
                Component(Runtime,helper);
            }
            Component(Dll,Data("combat"));
            if (targets.Length==0) targets=new[]{active};
            string dir=targets[0],pendingAi=null;
            foreach (var dest in targets) {
                RequireCandidate(dest);
                if (missing.Contains(dest)) throw new Exception("原实例失联，请先找回目录或清除失联记录："+dest);
                var pending=MergeDirectory(dest);
                if (pendingAi==null) pendingAi=pending;
                Register(dest,operation=="install");
            }
            cacheable=targets.Contains(active,Paths);
            SaveJournal();
            bool manual=previous==null && (observed[Dll]!="-" || bundles==0);
            var status=check && disabled ? "已禁用 · 安装可重新启用" :
                check && currentInstance==null && previous!=null ? "当前目录未安装" :
                edits.Count==0 ? "已安装 · 当前版本" : !check ? "安装完成" :
                previous!=null ? "可更新" : manual ? "检测到手动安装版" : "未安装";
            Func<string,string> report=path=>!edits.ContainsKey(path) ? "已匹配" :
                !check ? "已更新" : observed[path]=="-" ? "待新增" : "待更新";
            result=String.Join("\n",loaderStatus+"   ·   "+dir,
                "战斗 AI    "+report(pendingAi),
                "动作资源    "+report(Path.Combine(dir,edits.ContainsKey(Path.Combine(dir,Beh)) ? Beh :
                    edits.ContainsKey(Path.Combine(dir,Sfx)) ? Sfx : Ani)),
                "战斗 DLL    "+report(Dll),
                "需合并的资源包 "+bundles,status);
        }
        if (!check && edits.Count > 0) Publish();
        if (startup && edits.Count==0) Remember(stamp);
        if (!startup && cacheable && !check) {
            // Prime only for the inputs this installation actually verified.
            var current=TryStamp();
            if (current!=null && observed.All(p=>Hash(Read(p.Key))==
                (edits.ContainsKey(p.Key) ? Hash(edits[p.Key]) : p.Value)))
                Remember(current);
        }
        if (finalRemoval && File.Exists(Cache)) {
            Safe(Cache);
            try { File.Delete(Cache); } catch (IOException) { } catch (UnauthorizedAccessException) { }
        }
        if (uninstall) PruneDirectories(prune);
        if (startup && bundles > 0) result = "已重新合并《" + ModName + "》资源。请重启一次只狼，让新资源生效。";
        if (silent) WriteMessage(Console.OpenStandardOutput(),result);
        else if (!startup || bundles > 0) MessageBox.Show(result,ModName,MessageBoxButtons.OK,MessageBoxIcon.Information);
    }

    static string MergeDirectory(string dir) {
        var aiPaths = new[]{Ai}.Concat(MapAi).Select(p => Path.Combine(dir,p)).ToArray();
        foreach (var path in aiPaths) Merge(path,AiKind(path),Scripts);
        var pendingAi = aiPaths.FirstOrDefault(p => edits.ContainsKey(p) && observed[p]!="-")
            ?? aiPaths.FirstOrDefault(edits.ContainsKey) ?? aiPaths[0];
        Merge(Path.Combine(dir,Ani),"ani",Motions);
        Merge(Path.Combine(dir,Beh),"beh",Graphs);
        MergePetals(Path.Combine(dir,Sfx));
        return pendingAi;
    }
}
