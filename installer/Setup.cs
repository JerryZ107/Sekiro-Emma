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

[assembly: AssemblyTitle("修罗斩·其一 安装器")]
[assembly: AssemblyProduct("修罗斩·其一")]
[assembly: AssemblyFileVersion("1.1.6.0")]
[assembly: AssemblyInformationalVersion("1.1.6")]
partial class Setup {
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
    static readonly string[] Scripts = { "740000_battle.lua", "740000_logic.lua" };
    static readonly string[] Motions = { "c7400.tae", "a000_003040.hkx", "a000_003075.hkx" };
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
                if (args.Length != 2 || !new[]{"install","check","uninstall","recover"}.Contains(args[0]))
                    throw new ArgumentException("Emma-Setup.exe install|check|uninstall|recover <游戏目录>");
                game = Path.GetFullPath(args[1]);
                uninstall = args[0] == "uninstall";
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
                    if (!mutex.WaitOne(0)) throw new Exception("已有修罗斩·其一安装任务正在运行");
                } catch (System.Threading.AbandonedMutexException) { }
                try {
                    operation=args[0];
                    if (Read(Pending)!=null) {
                        if (operation=="check" || startup) throw new Exception("检测到未完成的写入，请退出游戏后重新检测并确认恢复。");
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
            return 0;
        } catch (Exception ex) {
            if (silent) WriteMessage(Console.OpenStandardError(),ex.Message);
            else MessageBox.Show(ex.Message + "\n\n请退出游戏后运行 Emma-Setup.exe 检查。","修罗斩·其一安装失败",MessageBoxButtons.OK,MessageBoxIcon.Error);
            return 1;
        }
    }

    static void WriteMessage(Stream output, string message) {
        var bytes = System.Text.Encoding.UTF8.GetBytes(message + Environment.NewLine);
        output.Write(bytes,0,bytes.Length);
    }

    static string Hash(byte[] data) {
        if (data == null) return "-";
        using (var sha = SHA256.Create()) return BitConverter.ToString(sha.ComputeHash(data)).Replace("-","");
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
        observed.Add(path,Hash(data));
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
        if (startup || (observed[path] != "-" && observed[path] != (string)(record == null ? null : record.Attribute("after"))
            && !(path == Dll && observed[path] == Hash(Data("legacy")))))
            throw new Exception("组件冲突，请检查 " + path);
        if (observed[path] == "-" && record != null) record.Remove();
        Plan(path,next,observed[path] == "-" ? null : record);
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
        return name=="a000_003075.hkx" && Hash(data)=="4C7EBE094F5DB3049B38BF3C796E7E85DA969D52F36DFB69C4B0B8CC6128DB5F";
    }

    static bool PreviousBattle(string name,byte[] data) {
        if (name!=Scripts[0]) return false;
        var digest=Hash(data);
        return digest=="03FF5EDFEE1B4F4BC952D5D894571A4746B2E9A93C4E87298EB801E1BD699FEE" ||
            digest=="3F0F179B60E69CBA7C51AD53EB1CE0CD2FD7BB403C8C06E6E141D4E128238A4A";
    }

    static void Merge(string path, string kind, string[] names) {
        var input = Observe(path);
        var record = Record(path);
        // Cache manually installed files too, without claiming them during uninstall.
        var seen = state.Elements("seen").SingleOrDefault(e => Paths.Equals((string)e.Attribute("path"),path));
        if (seen != null && observed[path] != "-" && observed[path] == (string)seen.Attribute("hash")
            && (string)seen.Attribute("version") == version) return;
        if (seen != null) seen.Remove();
        var package = BND4.Read(input ?? Data(kind+".base"));
        var owned = new List<XElement>();
        bool changed = false;
        foreach (var name in names) {
            var entry = Find(package,name);
            // Resurrection centralizes AI. Never inject missing scripts into its map stubs.
            if (entry == null && kind != "ai" && kind != "ani") continue;
            var desired = Data(name+".new");
            var old = record == null ? null : record.Elements("entry").SingleOrDefault(e => (string)e.Attribute("name")==name);
            if (entry != null && entry.Bytes.SequenceEqual(desired)) {
                if (old != null && (string)old.Attribute("after") == Hash(desired)) owned.Add(old);
                continue;
            }
            var item = new XElement("entry",new XAttribute("name",name));
            if (name=="c7400.tae" && entry!=null) {
                var patched = PatchActions(entry.Bytes,old,item,false);
                if (patched==entry.Bytes) {
                    if (item.HasElements) owned.Add(old);
                    continue;
                }
                entry.Bytes=patched;
            } else if (entry == null) {
                if (kind != "ai") throw new Exception("缺失动作条目 " + name);
                int id = name == Scripts[0] ? 2211 : 2212;
                if (package.Files.Any(f => f.ID == id)) throw new Exception("AI 编号冲突 " + id);
                entry = new BinderFile(SoulsFormats.Binder.FileFlags.x40,id,@"N:\NTC\data\Target\INTERROOT_win64\script\ai\out\bin\"+name,desired);
                int at = package.Files.FindIndex(f => f.ID > id);
                package.Files.Insert(at < 0 ? package.Files.Count : at,entry);
            } else {
                if (!PreviousClip(name,entry.Bytes) && !PreviousBattle(name,entry.Bytes) && !entry.Bytes.SequenceEqual(Data(name+".old")) &&
                    (old == null || Hash(entry.Bytes) != (string)old.Attribute("after")))
                    throw new Exception(path + " 与其他修改冲突\n" + name);
                entry.Bytes = desired;
            }
            changed = true;
            item.SetAttributeValue("after",Hash(entry.Bytes));
            // Each entry can have a different baseline after a partial mod replacement.
            var source = observed[path];
            if (old!=null && observed[path]==(string)record.Attribute("after"))
                source=(string)old.Attribute("source") ?? (string)record.Attribute("before");
            item.SetAttributeValue("source",source);
            owned.Add(item);
        }
        var output = changed ? Pack(package) : input;
        state.Add(new XElement("seen",new XAttribute("path",path),new XAttribute("hash",Hash(output)),
            new XAttribute("version",version)));
        if (!changed) return;
        // A new mod may have replaced the whole bundle, or kept some patched entries.
        // Only an untouched installation can safely restore the old bundle wholesale.
        if (record != null && observed[path] != (string)record.Attribute("after")) {
            if (owned.Any(item => item.Parent == record || RecordOwns(record,item))) record.SetAttributeValue("external",true);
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
        if (!ai && !path.EndsWith(@"\"+Ani,StringComparison.OrdinalIgnoreCase) && path != Runtime && path != Dll)
            throw new Exception("未知安装记录 " + path);
        var current = Observe(path);
        if (current == null) return;
        var before = Restore((string)record.Attribute("before"));
        if (record.Attribute("external") == null && observed[path] == (string)record.Attribute("after")) {
            edits.Add(path,before);
            return;
        }
        if (!record.HasElements) throw new Exception("安装后组件已更改 " + path);
        var package = BND4.Read(current);
        var original = BND4.Read(before ?? Data((kind ?? "ani")+".base"));
        bool changed = false;
        foreach (var item in record.Elements("entry")) {
            var name = (string)item.Attribute("name");
            if (!(ai ? Scripts : Motions).Contains(name)) throw new Exception("未知条目 " + name);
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
                prior=Find(BND4.Read(Restore(source) ?? Data((kind ?? "ani")+".base")),name);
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
        if (!check) CheckGame();
        if (!uninstall && !File.Exists("oo2core_6_win64.dll")) throw new Exception("缺少只狼的 oo2core_6_win64.dll");
        var previous = Observe(Journal);
        if (previous == null && startup) throw new Exception("修罗斩·其一安装记录缺失");
        state = previous == null ? new XElement("emma") : XElement.Parse(System.Text.Encoding.UTF8.GetString(previous));
        if (state.Name != "emma") throw new Exception("安装记录无效");
        string stamp=startup ? TryStamp() : null;
        if (stamp!=null && File.Exists(Cache) && Hash(Read(Cache))==Hash(System.Text.Encoding.ASCII.GetBytes(stamp))) return;
        string result;
        if (uninstall) {
            foreach (var record in state.Elements("file")) Undo(record);
            Purge();
            if (previous != null) edits.Add(Journal,null);
            result = edits.Count==0 ? "未发现可卸载的文件" : "卸载完成";
        } else {
            state.SetAttributeValue("version",InstallerWindow.Release);
            var dir = Mods();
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
            var aiPaths = new[]{Ai}.Concat(MapAi).Select(p => Path.Combine(dir,p)).ToArray();
            foreach (var path in aiPaths) Merge(path,AiKind(path),Scripts);
            var pendingAi = aiPaths.FirstOrDefault(p => edits.ContainsKey(p) && observed[p]!="-")
                ?? aiPaths.FirstOrDefault(edits.ContainsKey) ?? aiPaths[0];
            Merge(Path.Combine(dir,Ani),"ani",Motions);
            RecordDirectories(state,edits.Keys.Concat(new[]{Journal}));
            var xml = System.Text.Encoding.UTF8.GetBytes(state.ToString());
            if (observed[Journal] != Hash(xml)) edits.Add(Journal,xml);
            bool manual=previous==null && (observed[Dll]!="-" || bundles==0);
            var status=edits.Count==0 ? "已安装 · 当前版本" : !check ? "安装完成" :
                previous!=null ? "可更新" : manual ? "检测到手动安装版" : "未安装";
            Func<string,string> report=path=>!edits.ContainsKey(path) ? "已匹配" :
                !check ? "已更新" : observed[path]=="-" ? "待新增" : "待更新";
            result=String.Join("\n",loaderStatus+"   ·   "+dir,
                "战斗 AI    "+report(pendingAi),
                "动作资源    "+report(Path.Combine(dir,Ani)),
                "战斗 DLL    "+report(Dll),
                "需合并的资源包 "+bundles,status);
        }
        if (!check && edits.Count > 0) Publish();
        if (startup && edits.Count==0) Remember(stamp);
        if (uninstall && File.Exists(Cache)) {
            Safe(Cache);
            try { File.Delete(Cache); } catch (IOException) { } catch (UnauthorizedAccessException) { }
        }
        if (uninstall) PruneDirectories(state);
        if (startup && bundles > 0) result = "已重新合并修罗斩·其一资源。请重启一次只狼，让新资源生效。";
        if (silent) WriteMessage(Console.OpenStandardOutput(),result);
        else if (!startup || bundles > 0) MessageBox.Show(result,"修罗斩·其一",MessageBoxButtons.OK,MessageBoxIcon.Information);
    }
}
