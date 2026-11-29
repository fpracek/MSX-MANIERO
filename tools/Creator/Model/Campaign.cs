using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace IlManiero.Creator.Model
{
    /// <summary>
    /// Campagna = segmento 6 della ROM (assets/campaign.bin, 8 KB, editor/campaign.asm):
    ///   byte 0 = numero di livelli, poi voci da 20 byte: offset(2), lunghezza(2), titolo(16), poi i blob; il resto e' 0xFF.
    /// Il numero di livelli che il menu mostra e' la costante cp_n di editor/campaign.asm (compilata nella ROM).
    /// </summary>
    public class Campaign
    {
        public const int SegSize = 8192, Segment = 6, EntrySize = 20, MaxLevels = 12;

        public class Entry
        {
            public Level Level;           // livello di assets/levels (null se la voce non corrisponde a nessun file)
            public byte[] Blob;           // blob attuale della voce
            public string Title;
            public string Label { get { return Level != null ? Level.Name + "  -  " + Title : "(solo in campaign.bin)  -  " + Title; } }
        }

        public readonly List<Entry> Entries = new List<Entry>();
        public bool Dirty;
        public int CompiledCount = -1;     // cp_n di campaign.asm
        Project _p;

        public string BinPath { get { return Path.Combine(_p.Root, "assets", "campaign.bin"); } }
        public string AsmPath { get { return Path.Combine(_p.Root, "editor", "campaign.asm"); } }

        public static Campaign Load(Project p)
        {
            var c = new Campaign { _p = p };
            c.CompiledCount = ReadCpN(c.AsmPath);
            if (!File.Exists(c.BinPath)) return c;
            var seg = File.ReadAllBytes(c.BinPath);
            foreach (var e in ParseDirectory(seg))
            {
                // la voce si lega al file .lvl con gli stessi byte
                var lvl = p.Levels.FirstOrDefault(l => SameBytes(l.Encode(), e.Blob));
                e.Level = lvl;
                c.Entries.Add(e);
            }
            return c;
        }

        public static List<Entry> ParseDirectory(byte[] seg)
        {
            var list = new List<Entry>();
            int n = seg.Length > 0 ? seg[0] : 0;
            if (n == 0xFF || 1 + EntrySize * n > seg.Length) return list;
            for (int i = 0; i < n; i++)
            {
                int o = 1 + EntrySize * i;
                int off = seg[o] | (seg[o + 1] << 8), len = seg[o + 2] | (seg[o + 3] << 8);
                if (off + len > seg.Length || len < 27) break;
                int z = Array.IndexOf(seg, (byte)0, o + 4, 16);
                var blob = new byte[len];
                Array.Copy(seg, off, blob, 0, len);
                list.Add(new Entry { Blob = blob, Title = Encoding.ASCII.GetString(seg, o + 4, (z < 0 ? o + 20 : z) - o - 4) });
            }
            return list;
        }

        static bool SameBytes(byte[] a, byte[] b) { return a.Length == b.Length && a.SequenceEqual(b); }

        public static int ReadCpN(string asm)
        {
            if (!File.Exists(asm)) return -1;
            var m = Regex.Match(File.ReadAllText(asm), @"^cp_n\s+equ\s+(\d+)", RegexOptions.Multiline);
            return m.Success ? int.Parse(m.Groups[1].Value) : -1;
        }

        /// <summary>Un livello della campagna e' stato salvato: la voce prende il nuovo blob.</summary>
        public void LevelSaved(Level l)
        {
            foreach (var e in Entries.Where(e => e.Level == l))
            {
                var b = l.Encode();
                if (!SameBytes(b, e.Blob) || e.Title != l.Title) { e.Blob = b; e.Title = l.Title; Dirty = true; }
            }
        }

        public void Add(Level l) { Entries.Add(new Entry { Level = l, Blob = l.Encode(), Title = l.Title }); Dirty = true; }

        /// <summary>Contenuto del segmento (tools/make_levels.py): directory + blob, riempito con 0xFF.</summary>
        public static byte[] Build(IList<KeyValuePair<string, byte[]>> items)
        {
            var dir = new List<byte> { (byte)items.Count };
            var data = new List<byte>();
            int b = 1 + EntrySize * items.Count;
            foreach (var it in items)
            {
                int off = b + data.Count;
                dir.Add((byte)(off & 0xFF)); dir.Add((byte)(off >> 8));
                dir.Add((byte)(it.Value.Length & 0xFF)); dir.Add((byte)(it.Value.Length >> 8));
                var t = Encoding.ASCII.GetBytes(Level.SanitizeTitle(it.Key));
                for (int i = 0; i < 16; i++) dir.Add(i < t.Length ? t[i] : (byte)0);
                data.AddRange(it.Value);
            }
            var used = dir.Concat(data).ToList();
            if (used.Count > SegSize) throw new InvalidDataException("la campagna occupa " + used.Count + " byte, il segmento ne ha " + SegSize);
            while (used.Count < SegSize) used.Add(0xFF);
            return used.ToArray();
        }

        public List<KeyValuePair<string, byte[]>> Items()
        {
            // i livelli modificati ma non ancora salvati entrano con la versione su disco (quella della voce)
            return Entries.Select(e => new KeyValuePair<string, byte[]>(e.Title, e.Blob)).ToList();
        }

        public int UsedBytes { get { return 1 + EntrySize * Entries.Count + Entries.Sum(e => e.Blob.Length); } }

        /// <summary>
        /// Scrive assets/campaign.bin. Se il numero di livelli e' quello compilato (cp_n) aggiorna anche il segmento 6
        /// delle ROM gia' compilate (dist/maniero.rom, editor/*.rom): la campagna nuova si gioca subito.
        /// Altrimenti aggiorna cp_n in editor/campaign.asm e la ROM va ricompilata (sh editor/build.sh).
        /// Restituisce un riassunto.
        /// </summary>
        public string Save()
        {
            if (Entries.Count == 0) throw new InvalidOperationException("la campagna deve avere almeno un livello");
            if (Entries.Count > MaxLevels) throw new InvalidOperationException("al massimo " + MaxLevels + " livelli (righe del menu della campagna)");
            var seg = Build(Items());
            File.WriteAllBytes(BinPath, seg);
            var sb = new StringBuilder("assets/campaign.bin: " + UsedBytes + " byte usati su " + SegSize + ".\n");
            if (CompiledCount != Entries.Count && File.Exists(AsmPath))
            {
                string text = File.ReadAllText(AsmPath);
                text = Regex.Replace(text, @"^(cp_n\s+equ\s+)\d+", "${1}" + Entries.Count, RegexOptions.Multiline);
                File.WriteAllText(AsmPath, text);
                sb.Append("Numero di livelli cambiato (" + CompiledCount + " -> " + Entries.Count + "): aggiornato cp_n in editor/campaign.asm.\n");
                CompiledCount = Entries.Count;
            }
            // il numero di voci gia' nel segmento 6 di una ROM e' quello con cui e' stata compilata (cp_n)
            bool rebuild = false;
            foreach (var rom in RomsWithCampaign(_p.Root))
            {
                var data = File.ReadAllBytes(rom);
                if (data[Segment * SegSize] != Entries.Count) { rebuild = true; continue; }
                Array.Copy(seg, 0, data, Segment * SegSize, SegSize);
                File.WriteAllBytes(rom, data);
                sb.Append("Aggiornato il segmento 6 di " + Rel(rom) + ": la campagna nuova si gioca subito.\n");
            }
            if (rebuild)
                sb.Append("Le ROM compilate hanno un altro numero di livelli: va ricompilata la ROM (sh editor/build.sh, " +
                          "poi copiare editor/editor.rom in dist/maniero.rom).\n");
            Dirty = false;
            return sb.ToString();
        }

        /// <summary>Vero se dist/maniero.rom ha un numero di livelli diverso dalla campagna (serve ricompilare).</summary>
        public bool NeedsRebuild
        {
            get
            {
                string rom = Path.Combine(_p.Root, "dist", "maniero.rom");
                if (!File.Exists(rom)) return false;
                using (var f = File.OpenRead(rom))
                {
                    if (f.Length <= Segment * SegSize) return false;
                    f.Position = Segment * SegSize;
                    return f.ReadByte() != Entries.Count;
                }
            }
        }

        string Rel(string f) { return f.Substring(_p.Root.Length).TrimStart('\\', '/'); }

        /// <summary>ROM compilate il cui segmento 6 contiene una directory di campagna valida.</summary>
        public static List<string> RomsWithCampaign(string root)
        {
            var list = new List<string>();
            foreach (var f in new[] { Path.Combine(root, "dist", "maniero.rom"), Path.Combine(root, "editor", "editor.rom"), Path.Combine(root, "editor", "editor_test.rom") })
            {
                if (!File.Exists(f)) continue;
                var data = File.ReadAllBytes(f);
                if (data.Length < (Segment + 1) * SegSize) continue;
                var seg = new byte[SegSize];
                Array.Copy(data, Segment * SegSize, seg, 0, SegSize);
                var d = ParseDirectory(seg);
                if (d.Count > 0 && d.All(e => e.Blob[0] == 'L' && e.Blob[1] == 'V')) list.Add(f);
            }
            return list;
        }
    }
}
