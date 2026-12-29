using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Xml.Linq;

partial class Setup {
    const string Marker=".emma-instance";
    static readonly string[] ResourcePaths={Ai,@"script\m11_01_00_00.luabnd.dcx", @"script\m11_02_00_00.luabnd.dcx",Ani,Beh,Sfx};
    static string active;
    static string[] targets=new string[0];
    static bool inactive, finalRemoval, migrate;
    static readonly HashSet<string> candidates=new HashSet<string>(Paths), missing=new HashSet<string>(Paths);
    static readonly XElement prune=new XElement("cleanup");

    static string ResourceDirectory(string path) {
        foreach (var rel in ResourcePaths)
            if (path.EndsWith(@"\"+rel,StringComparison.OrdinalIgnoreCase))
                return path.Substring(0,path.Length-rel.Length-1);
        return null;
    }
    static string Field(XElement item,string key) { return (string)item.Attribute(key); }
    static XElement Instance(string dir) {
        return state.Elements("instance").SingleOrDefault(e=>Paths.Equals(Field(e,"dir"),dir));
    }
    static bool Enabled(string dir) {
        var item=Instance(dir);
        return item!=null && !missing.Contains(dir) && (bool)item.Attribute("enabled");
    }
    static XElement NewInstance(string dir,string release) {
        return new XElement("instance",new XAttribute("dir",dir),new XAttribute("id",Guid.NewGuid().ToString("N")),
            new XAttribute("enabled",true),new XAttribute("installs",0),new XAttribute("release",release));
    }
    static void Candidate(string dir) {
        Safe(dir);
        if (new[]{"Emma-data","Emma-backups","BI-data","BI-backups"}.Contains(dir.Split('\\')[0],Paths) || dir.Contains('/'))
            throw new Exception("保留目录 "+dir);
        candidates.Add(dir);
    }
    static void RequireCandidate(string dir) {
        if (!candidates.Contains(dir)) throw new Exception("请重新检测 Mod 目录："+dir);
    }
    static bool Belongs(XElement e,string dir) {
        var path=Field(e,"path");
        if (e.Name=="directory") return Paths.Equals(path,dir) || path.StartsWith(dir+@"\",StringComparison.OrdinalIgnoreCase);
        return (e.Name=="seen" || e.Name=="file") && Paths.Equals(ResourceDirectory(path),dir);
    }

    // Old journals have no identity marker. Prefer a complete fingerprint over
    // a directory name, and never guess between two possible backup histories.
    static string MatchLegacy(string dir,Dictionary<string,XElement[]> entries) {
        var exact=new List<string>();
        var partial=new List<string>();
        foreach (var pair in entries) {
            var signatures=pair.Value.Where(e=>e.Name=="seen").ToArray();
            if (signatures.Length==0) signatures=pair.Value.Where(e=>e.Name=="file").ToArray();
            int matches=0;
            foreach (var item in signatures) {
                string path=dir+Field(item,"path").Substring(pair.Key.Length);
                if (!observed.ContainsKey(path)) Observe(path);
                if (observed[path]!="-" && observed[path]==(Field(item,"hash") ?? Field(item,"after"))) matches++;
            }
            if (matches>0 && matches==signatures.Length && (matches>=2 || Paths.Equals(dir,pair.Key))) exact.Add(pair.Key);
            else if (matches>=3 || (matches>0 && Paths.Equals(dir,pair.Key))) partial.Add(pair.Key);
        }
        if (exact.Contains(dir,Paths)) return dir;
        if (exact.Count==1) return exact[0];
        if (exact.Count>1) throw new Exception("旧版资源匹配多个备份，无法确定来源："+dir);
        if (partial.Contains(dir,Paths)) return dir;
        if (partial.Count>0 && migrate) throw new Exception("仅部分匹配旧版永真，请核对目录和原始备份："+dir);
        return null;
    }

    static void DiscoverInstances() {
        Candidate(active);
        migrate=state.Attribute("format")==null;
        if (!migrate && Field(state,"format")!="2") throw new Exception("未知安装记录版本");
        var records=state.Elements().Where(e=>e.Name=="seen" || e.Name=="file").ToArray();
        foreach (var entry in records) {
            var path=Field(entry,"path");
            ValidateTarget(path);
            var dir=ResourceDirectory(path);
            if (dir==null) continue;
            if (Instance(dir)==null) {
                if (!migrate) throw new Exception("资源缺少实例记录："+dir);
                state.Add(NewInstance(dir,Field(state,"version") ?? "旧版"));
            }
        }
        if (!migrate && !state.Elements("instance").Any()) throw new Exception("实例日志为空，请检查备份。");
        var originals=state.Elements("instance").ToDictionary(e=>Field(e,"dir"),Paths);
        var ids=originals.Values.ToDictionary(e=>Field(e,"id"),e=>Field(e,"dir"),Paths);
        foreach (var item in originals.Values) {
            Guid id;
            if (!Guid.TryParseExact(Field(item,"id"),"N",out id) || item.Attribute("enabled")==null)
                throw new Exception("实例身份记录损坏");
            Candidate(Field(item,"dir"));
        }
        foreach (var path in Directory.EnumerateDirectories(game)) {
            if ((File.GetAttributes(path)&FileAttributes.ReparsePoint)!=0) continue;
            var name=Path.GetFileName(path);
            if (name.IndexOf("mod",StringComparison.OrdinalIgnoreCase)>=0 || File.Exists(Path.Combine(path,Marker))) Candidate(name);
        }

        var entries=originals.Keys.ToDictionary(d=>d,d=>state.Elements().Where(e=>Belongs(e,d)).ToArray(),Paths);
        var source=new Dictionary<string,string>(Paths);
        foreach (var dir in candidates) {
            var bytes=Observe(Path.Combine(dir,Marker));
            string origin;
            if (bytes!=null) {
                if (!ids.TryGetValue(Encoding.ASCII.GetString(bytes),out origin))
                    throw new Exception("找不到对应永真安装记录，请核对原始日志："+dir);
            } else {
                if (!Directory.Exists(dir)) continue;
                origin=MatchLegacy(dir,entries);
                if (origin==null) continue;
            }
            source.Add(dir,origin);
        }

        // Bind every source before touching paths. Swaps keep both histories.
        // Copies get independent XML records sharing immutable hash backups.
        foreach (var pair in originals) {
            string old=pair.Key;
            var locations=source.Where(p=>Paths.Equals(p.Value,old)).Select(p=>p.Key)
                .OrderBy(d=>Paths.Equals(d,old)?0:1).ThenBy(d=>d,Paths).ToArray();
            if (locations.Length==0) {
                if (source.ContainsKey(old)) throw new Exception("原实例失联，目录已被其他实例占用："+old);
                missing.Add(old);
                continue;
            }
            var rows=entries[old];
            if (locations.Length==1 && Paths.Equals(locations[0],old)) continue;
            pair.Value.Remove();
            foreach (var row in rows) row.Remove();
            for (int i=0;i<locations.Length;i++) {
                var item=new XElement(pair.Value);
                item.SetAttributeValue("dir",locations[i]);
                if (i!=0) {
                    item.SetAttributeValue("id",Guid.NewGuid().ToString("N"));
                    item.SetAttributeValue("installs",0);
                }
                state.Add(item);
                foreach (var row in rows) {
                    var copy=new XElement(row);
                    copy.SetAttributeValue("path",locations[i]+Field(row,"path").Substring(old.Length));
                    state.Add(copy);
                }
            }
        }
    }

    static string Snapshot() {
        var lines=new List<string>();
        foreach (var d in candidates.OrderBy(x=>x,Paths)) {
            lines.Add(d+"|"+observed[Path.Combine(d,Marker)]+"|"+Directory.Exists(d));
            foreach (var rel in ResourcePaths) lines.Add(Stamp(Path.Combine(d,rel)));
        }
        lines.Add(observed[Ini]);
        lines.Add(observed[Journal]);
        return Hash(Encoding.UTF8.GetBytes(String.Join("\n",lines)));
    }
    static void ReportInstances() {
        var output=new XElement("scan",new XAttribute("active",active),new XAttribute("token",Snapshot()),
            new XAttribute("count",(int?)state.Attribute("installs") ?? 0),new XAttribute("total",state.Elements("instance").Count()));
        foreach (var d in candidates.OrderBy(x=>Paths.Equals(x,active)?0:1).ThenBy(x=>x,Paths)) {
            var item=Instance(d);
            var status=item==null ? "未安装" : missing.Contains(d) ? "失联" : !Enabled(d) ? "已禁用" :
                state.Elements("seen").Any(e=>Belongs(e,d) && Hash(Read(Field(e,"path")))!=Field(e,"hash")) ? "资源有变化" :
                Field(item,"release")!=InstallerWindow.Release ? "可更新" : "已启用";
            output.Add(new XElement("folder",new XAttribute("dir",d),new XAttribute("status",status),
                new XAttribute("version",item==null ? "" : Field(item,"release")),
                new XAttribute("count",item==null ? 0 : (int)item.Attribute("installs"))));
        }
        WriteMessage(Console.OpenStandardOutput(),output.ToString());
    }

    static void Register(string dir,bool manual) {
        var item=Instance(dir);
        if (item==null) { item=NewInstance(dir,InstallerWindow.Release); state.Add(item); }
        item.SetAttributeValue("enabled",true);
        item.SetAttributeValue("release",InstallerWindow.Release);
        if (manual) {
            item.SetAttributeValue("installs",checked((int)item.Attribute("installs")+1));
            state.SetAttributeValue("installs",checked(((int?)state.Attribute("installs") ?? 0)+1));
        }
    }
    static void SaveJournal() {
        state.SetAttributeValue("format",2);
        foreach (var item in state.Elements("instance")) {
            string dir=Field(item,"dir");
            if (missing.Contains(dir)) continue;
            var path=Path.Combine(dir,Marker);
            var data=Encoding.ASCII.GetBytes(Field(item,"id"));
            if (observed[path]!=Hash(data)) edits.Add(path,data);
        }
        RecordDirectories(state,edits.Keys.Concat(new[]{Journal}));
        var xml=Encoding.UTF8.GetBytes(state.ToString());
        if (observed[Journal]!=Hash(xml)) edits.Add(Journal,xml);
    }

    static string RemoveSelected(bool journal) {
        bool forget=operation=="forget", disable=operation=="disable";
        if (targets.Length==0) {
            if (disable || forget || state.Elements("instance").Count()>1)
                throw new Exception("请在 Mod 管理中选择要操作的实例。");
            targets=new[]{state.Elements("instance").Select(e=>Field(e,"dir")).FirstOrDefault() ?? active};
        }
        foreach (string dir in targets) {
            RequireCandidate(dir);
            var item=Instance(dir);
            if (item==null && (journal || disable || forget || !Paths.Equals(dir,active)))
                throw new Exception("未找到安装记录："+dir);
            if (missing.Contains(dir)!=forget) throw new Exception("实例失联或状态发生变化，请重新检测："+dir);
            var rows=state.Elements().Where(e=>Belongs(e,dir)).ToArray();
            if (!forget && (item==null || Enabled(dir))) {
                foreach (var file in rows.Where(e=>e.Name=="file")) Undo(file);
                CleanDirectory(dir);
            }
            foreach (var row in rows) {
                if (row.Name=="directory" && disable) continue;
                if (!forget) prune.Add(new XElement(row));
                row.Remove();
            }
            if (disable) { item.SetAttributeValue("enabled",false); continue; }
            // A previously disabled instance has already released its file records.
            if (!forget && item!=null && !Enabled(dir)) {
                foreach (var rel in ResourcePaths)
                    prune.Add(new XElement("file",new XAttribute("path",Path.Combine(dir,rel))));
            }
            if (item!=null) item.Remove();
            var tag=Path.Combine(dir,Marker);
            if (!forget && observed[tag]!="-") {
                edits.Add(tag,null);
                prune.Add(new XElement("file",new XAttribute("path",tag)));
            }
        }
        int remaining=state.Elements("instance").Count();
        if (remaining==0) {
            finalRemoval=true;
            foreach (var record in state.Elements("file")) Undo(record);
            Purge();
            if (journal) edits.Add(Journal,null);
            prune.Add(state.Elements());
            return edits.Count==0 ? "未发现可卸载的文件" : "卸载完成";
        }
        // Legacy startup always installs into the active path. Replace only
        // its two managed components when converting a partial installation.
        if (migrate) {
            Component(Runtime,File.ReadAllBytes(Self));
            Component(Dll,Data("combat"));
            state.SetAttributeValue("version",InstallerWindow.Release);
        }
        SaveJournal();
        return (disable ? "已禁用" : forget ? "已清除失联记录" : "已卸载所选目录")+"，保留共享组件，剩余 "+remaining+" 个实例";
    }
}
