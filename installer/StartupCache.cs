using System;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using Microsoft.Win32.SafeHandles;

partial class Setup {
    const string Cache=@"Emma-data\startup.cache";

    [StructLayout(LayoutKind.Sequential)]
    struct BasicInfo {
        public long Created, Accessed, Written, Changed;
        public uint Attributes;
    }
    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool GetFileInformationByHandleEx(SafeFileHandle handle,int infoClass,out BasicInfo info,int size);

    // Use NTFS change time as well as the modification time. A copied file may retain its old timestamp.
    static string Stamp(string path) {
        Safe(path);
        if (!File.Exists(path)) return "-";
        using (var stream=File.Open(path,FileMode.Open,FileAccess.Read,FileShare.ReadWrite|FileShare.Delete)) {
            BasicInfo info;
            if (!GetFileInformationByHandleEx(stream.SafeFileHandle,0,out info,Marshal.SizeOf(typeof(BasicInfo))) ||
                info.Changed==0) throw new IOException("文件时间不可用");
            return String.Join("/",stream.Length,info.Created,info.Written,info.Changed);
        }
    }

    static string StartupStamp() {
        var entries=new StringBuilder("emma-2\n");
        foreach (var path in new[]{Journal,Runtime,Dll,Proxy,Engine,Ini,Chain,Other,"BI-Setup.exe","BI-install.json","oo2core_6_win64.dll"})
            entries.AppendLine(path+"|"+Stamp(path));
        foreach (var item in state.Elements("seen")) {
            var path=(string)item.Attribute("path");
            entries.AppendLine(path+"|"+Stamp(path));
        }
        return Hash(Encoding.UTF8.GetBytes(entries.ToString()));
    }
    static string TryStamp() {
        try { return StartupStamp(); }
        catch (IOException) { return null; }
        catch (UnauthorizedAccessException) { return null; }
    }
    static void Remember(string stamp) {
        if (stamp==null || stamp!=TryStamp()) return;
        try {
            var previous=Read(Cache);
            var bytes=Encoding.ASCII.GetBytes(stamp);
            if (previous==null || !previous.SequenceEqual(bytes)) Replace(Cache,bytes,Hash(previous));
        } catch (IOException) { }
          catch (UnauthorizedAccessException) { }
    }
}
