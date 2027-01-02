using System;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using SoulsFormats;

partial class Setup {
    // Keep assembly resolution independent from SoulsFormats. The CLR can invoke
    // this method while resolving the assembly containing BND4 itself.
    static byte[] Data(string name) {
        var assembly = Assembly.GetExecutingAssembly();
        using (var raw = assembly.GetManifestResourceStream(name)) {
            if (raw != null) {
                using (var reader = new BinaryReader(raw)) return reader.ReadBytes((int)raw.Length);
            }
        }
        using (var packed = assembly.GetManifestResourceStream(name + ".deflate")) {
            if (packed != null) {
                using (var decoder = new DeflateStream(packed,CompressionMode.Decompress))
                using (var bytes = new MemoryStream()) {
                    decoder.CopyTo(bytes);
                    return bytes.ToArray();
                }
            }
        }
        return StockEntry(name);
    }

    // All unmodified animation/behavior entries already exist in the two
    // fallback binders. The retired 3026 patch restores the stock clip.
    static byte[] StockEntry(string name) {
        if (name == "a000_003026.hkx.new") name = "a000_003026.hkx.old";
        if (!name.EndsWith(".old",StringComparison.Ordinal)) throw new InvalidDataException(name);
        var leaf = name.Substring(0,name.Length-4);
        var binder = BND4.Read(Data(leaf == "c9997.hkx" ? "beh.base" : "ani.base"));
        var entry = Find(binder,leaf);
        if (entry == null) throw new InvalidDataException(name);
        return entry.Bytes;
    }
}
