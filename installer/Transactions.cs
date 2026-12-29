using System;
using System.IO;
using System.Linq;
using System.Text;
using System.Xml.Linq;

partial class Setup {
    const string Pending=@"Emma-backups\pending.xml";
    static string operation;

    static void ValidateTarget(string path) {
        Safe(path);
        if (!path.EndsWith(@"\"+Marker,StringComparison.OrdinalIgnoreCase) && path!=Journal && path!=Runtime && path!=Dll && !LoaderPath(path) &&
            AiKind(path)==null && !IsBehavior(path) && !IsPetals(path) &&
            !path.EndsWith(@"\"+Ani,StringComparison.OrdinalIgnoreCase))
            throw new Exception("无效的恢复路径 " + path);
    }
    static void CommitBatch() {
        var batch=new XElement("batch",new XAttribute("operation",operation));
        foreach (string path in edits.Keys.OrderBy(p=>p==Journal ? 3 : p==Dll ? (uninstall ? -1 : 2) : 0)) {
            ValidateTarget(path);
            batch.Add(new XElement("file",new XAttribute("path",path),
                new XAttribute("before",observed[path]),new XAttribute("after",Hash(edits[path]))));
        }
        RecordDirectories(batch,edits.Keys);
        var data=Encoding.UTF8.GetBytes(batch.ToString());
        Replace(Pending,data,"-");
        try {
            foreach (var item in batch.Elements("file")) {
                string path=(string)item.Attribute("path");
                Replace(path,edits[path],observed[path]);
                if (Hash(Read(path))!=(string)item.Attribute("after")) throw new IOException("写入失败 " + path);
            }
            Replace(Pending,null,Hash(data));
        } catch (Exception failure) {
            try { Recover(); }
            catch (Exception error) { throw new Exception(failure.Message+"\n恢复未完成，请保留备份并重新运行安装器。\n"+error.Message); }
            throw;
        }
    }

    // Idempotent after a crash, including interruption during rollback itself.
    static void Recover() {
        var bytes=Read(Pending);
        if (bytes==null) return;
        var batch=XElement.Parse(Encoding.UTF8.GetString(bytes));
        if (batch.Name!="batch" || !batch.HasElements) throw new Exception("恢复记录损坏");
        foreach (var item in batch.Elements("file").Reverse()) {
            string path=(string)item.Attribute("path");
            ValidateTarget(path);
            var actual=Hash(Read(path));
            string before=(string)item.Attribute("before");
            if (actual==before) continue;
            if (actual!=(string)item.Attribute("after")) throw new Exception("恢复冲突 " + path);
            Replace(path,Restore(before),actual);
            if (Hash(Read(path))!=before) throw new Exception("恢复校验失败 " + path);
        }
        PruneDirectories(batch);
        Replace(Pending,null,Hash(bytes));
    }
}
