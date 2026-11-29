using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;

namespace IlManiero.Creator.Model
{
    /// <summary>
    /// "Prova livello": non serve ricompilare. Si copia una ROM gia' compilata (dist/maniero.rom o editor/editor.rom, la piu'
    /// recente con una campagna valida) e si sostituisce il segmento 6 con una campagna in cui TUTTE le voci (16, piu' di
    /// qualsiasi cp_n) puntano al livello da provare. openMSX parte con uno script che sceglie "Play the campaign" e il
    /// livello 1, come editor/tests/t_tall.tcl. La flash persistente della ROM di prova viene cancellata a ogni avvio.
    /// </summary>
    public static class TestRun
    {
        public const string RomName = "creator_test.rom";
        public static string Dir { get { return Path.Combine(Project.SettingsDir, "test"); } }
        public static string RomPath { get { return Path.Combine(Dir, RomName); } }

        public static string BaseRom(string root)
        {
            return Campaign.RomsWithCampaign(root).Where(f => !f.EndsWith("editor_test.rom", StringComparison.OrdinalIgnoreCase))
                           .OrderByDescending(f => File.GetLastWriteTimeUtc(f)).FirstOrDefault();
        }

        /// <summary>Crea la ROM di prova; startCol/startRow &gt;= 0 spostano la partenza (Prova da qui).</summary>
        public static string BuildRom(Project p, Level level, int startCol = -1, int startRow = -1)
        {
            string baseRom = BaseRom(p.Root);
            if (baseRom == null) throw new FileNotFoundException("Nessuna ROM compilata con una campagna valida (dist/maniero.rom o editor/editor.rom).");
            var l = level.Clone();
            if (startCol >= 0 && startRow >= 0)
            {
                for (int i = 0; i < l.Tiles.Length; i++) if (l.Tiles[i] == p.Tiles.Start) l.Tiles[i] = 0;
                l.StartX = startCol; l.StartY = startRow;
                l[startCol, startRow] = p.Tiles.Start;
                l.Ents.RemoveAll(e => e.Col == startCol && e.Row == startRow);
            }
            var blob = l.Encode();
            // 16 voci con lo stesso blob (un solo blob nel segmento)
            const int n = 16;
            var seg = Enumerable.Repeat((byte)0xFF, Campaign.SegSize).ToArray();
            int off = 1 + Campaign.EntrySize * n;
            if (off + blob.Length > Campaign.SegSize) throw new InvalidDataException("livello troppo grande per il segmento della campagna");
            seg[0] = n;
            var title = System.Text.Encoding.ASCII.GetBytes(Level.SanitizeTitle(l.Title.Length > 0 ? l.Title : "TEST"));
            for (int i = 0; i < n; i++)
            {
                int o = 1 + Campaign.EntrySize * i;
                seg[o] = (byte)(off & 0xFF); seg[o + 1] = (byte)(off >> 8);
                seg[o + 2] = (byte)(blob.Length & 0xFF); seg[o + 3] = (byte)(blob.Length >> 8);
                for (int k = 0; k < 16; k++) seg[o + 4 + k] = k < title.Length ? title[k] : (byte)0;
            }
            Array.Copy(blob, 0, seg, off, blob.Length);
            var rom = File.ReadAllBytes(baseRom);
            Array.Copy(seg, 0, rom, Campaign.Segment * Campaign.SegSize, Campaign.SegSize);
            Directory.CreateDirectory(Dir);
            File.WriteAllBytes(RomPath, rom);
            return baseRom;
        }

        // ------------------------------------------------------------------ openMSX
        public static string FindOpenMsx()
        {
            var cands = new List<string>();
            string saved = Project.GetSetting("openmsx", null);
            if (saved != null) cands.Add(saved);
            string env = Environment.GetEnvironmentVariable("OPENMSX");
            if (!string.IsNullOrEmpty(env)) cands.Add(env);
            foreach (var d in (Environment.GetEnvironmentVariable("PATH") ?? "").Split(';'))
            {
                try { if (d.Trim().Length > 0) cands.Add(Path.Combine(d.Trim().Trim('"'), "openmsx.exe")); } catch { }
            }
            cands.Add(@"C:\Program Files\openMSX\openmsx.exe");
            cands.Add(@"C:\Program Files (x86)\openMSX\openmsx.exe");
            return cands.FirstOrDefault(File.Exists);
        }

        public static string Machine
        {
            get { return Project.GetSetting("machine", "Panasonic_FS-A1ST"); }
            set { Project.SetSetting("machine", value); }
        }

        static string Tcl(string s) { return s.Replace('\\', '/'); }

        /// <summary>Avvia openMSX sulla ROM di prova. Restituisce il processo.</summary>
        public static Process Launch(string openmsx)
        {
            // flash persistente della ROM di prova: va cancellata, altrimenti openMSX riparte dalla ROM vecchia
            foreach (var ud in UserDataDirs())
            {
                string d = Path.Combine(ud, "persistent", "roms", RomName);
                try { if (Directory.Exists(d)) Directory.Delete(d, true); } catch { }
            }
            string script = Path.Combine(Dir, "creator_test.tcl");
            File.WriteAllText(script,
                "# generato dal Creator: ROM di prova, Play the campaign -> livello 1\n" +
                "carta \"" + Tcl(RomPath) + "\" -romtype Yamanooto\n" +
                "reset\n" +
                "set throttle off\n" +
                "proc ctap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }\n" +
                "after time 24 { ctap 7 0x80 }\n" +
                "after time 40 { ctap 7 0x80 }\n" +
                "after time 41 { set throttle on }\n");
            var psi = new ProcessStartInfo(openmsx, "-machine " + Machine + " -script \"" + script + "\"")
            {
                UseShellExecute = false,
                WorkingDirectory = Path.GetDirectoryName(openmsx),
            };
            return Process.Start(psi);
        }

        static IEnumerable<string> UserDataDirs()
        {
            string od = Environment.GetEnvironmentVariable("OPENMSX_USER_DATA");
            if (!string.IsNullOrEmpty(od)) yield return od;
            yield return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyDocuments), "openMSX");
            string up = Environment.GetEnvironmentVariable("USERPROFILE");
            if (!string.IsNullOrEmpty(up)) yield return Path.Combine(up, "Documents", "openMSX");
        }
    }
}
