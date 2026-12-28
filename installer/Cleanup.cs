using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Xml.Linq;
using SoulsFormats;

partial class Setup {
    static void RecordDirectories(XElement record,IEnumerable<string> paths) {
        var known = new HashSet<string>(record.Elements("directory").Select(x=>(string)x.Attribute("path")),Paths);
        foreach (var path in paths) {
            for (string dir=Path.GetDirectoryName(path); !String.IsNullOrEmpty(dir); dir=Path.GetDirectoryName(dir)) {
                Safe(dir);
                if (Directory.Exists(dir)) break;
                if (known.Add(dir)) record.Add(new XElement("directory",new XAttribute("path",dir)));
            }
        }
    }

    static void PruneDirectories(XElement record) {
        var parents=new HashSet<string>(Paths);
        foreach (var file in record.Elements("file")) {
            string path=(string)file.Attribute("path");
            ValidateTarget(path);
            for (string dir=Path.GetDirectoryName(path); !String.IsNullOrEmpty(dir); dir=Path.GetDirectoryName(dir))
                parents.Add(dir);
        }
        var dirs=record.Elements("directory").Select(x=>(string)x.Attribute("path")).Where(parents.Contains);
        foreach (var dir in dirs.Distinct(Paths).OrderByDescending(x=>x.Length)) {
            Safe(dir);
            // Non-recursive deletion also protects files created between the check and the delete.
            try {
                if (Directory.Exists(dir) && !Directory.EnumerateFileSystemEntries(dir).Any())
                    Directory.Delete(dir,false);
            } catch (IOException) { }
              catch (UnauthorizedAccessException) { }
        }
    }

    // Inspect the result of normal uninstall before committing either operation.
    static byte[] PlannedFile(string path) {
        byte[] data;
        if (edits.TryGetValue(path,out data)) return data;
        if (!observed.ContainsKey(path)) return Observe(path);
        data=Read(path);
        if (Hash(data)!=observed[path]) throw new IOException("清理期间文件已变化 "+path);
        return data;
    }

    static void StripManualEntries(string path,bool ai) {
        var bytes=PlannedFile(path);
        if (bytes==null) return;
        var package=BND4.Read(bytes);
        bool changed=false;
        foreach (var name in ai ? Scripts : Motions) {
            var file=Find(package,name);
            if (file==null) continue;
            if (name=="c7400.tae") {
                var reversed=PatchActions(file.Bytes,new XElement("entry"),null,true,true);
                if (reversed==file.Bytes) continue;
                file.Bytes=reversed;
            } else {
                if (!file.Bytes.SequenceEqual(Data(name+".new")) && !PreviousBattle(name,file.Bytes) && !PreviousClip(name,file.Bytes)) continue;
                file.Bytes=Data(name+".old");
            }
            changed=true;
        }
        if (changed) edits[path]=Pack(package);
    }

    static void Purge() {
        var dll=PlannedFile(Dll);
        if (dll!=null) {
            string hash=Hash(dll);
            var known=Encoding.ASCII.GetString(Data("known-dlls")).Split('\n');
            if (hash!=Hash(Data("combat")) && !known.Contains(hash))
                throw new Exception("无法确认 dinput8_Emma.dll 的版本，已停止清理。");
            edits[Dll]=null;
        }

        var paths=new HashSet<string>(Paths);
        foreach (var seen in state.Elements("seen")) {
            string path=(string)seen.Attribute("path");
            ValidateTarget(path);
            paths.Add(path);
        }
        var ini=PlannedFile(Ini);
        if (ini!=null) {
            var config=new Settings(ini);
            var chain=(config.Get("chainDInput8DLLPath") ?? "").Trim('"').Replace('/','\\').TrimStart('\\');
            if (Paths.Equals(chain,Dll)) {
                config.Set("chainDInput8DLLPath","\"\"");
                edits[Ini]=config.Bytes();
            }
            if (config.Get("useModOverrideDirectory")!="0") {
                var dir=ModDirectory(config);
                paths.Add(Path.Combine(dir,Ai));
                foreach (var map in MapAi) paths.Add(Path.Combine(dir,map));
                paths.Add(Path.Combine(dir,Ani));
            }
        }
        foreach (var path in paths) {
            if (AiKind(path)!=null) StripManualEntries(path,true);
            else if (path.EndsWith(@"\"+Ani,StringComparison.OrdinalIgnoreCase)) StripManualEntries(path,false);
        }
    }
}
