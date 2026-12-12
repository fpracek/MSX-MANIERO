using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;

namespace IlManiero.Creator.Model
{
    /// <summary>
    /// "Prova livello": non serve ricompilare. Si copia una ROM gia' compilata (dist/manor.rom o src/editor.rom, la piu'
    /// recente con una campagna valida) e si sostituisce il segmento 6 con una campagna in cui TUTTE le voci (16, piu' di
    /// qualsiasi cp_n) puntano al livello da provare. openMSX parte con uno script che sceglie "Play the campaign" e il
    /// livello 1, come src/tests/t_tall.tcl. La flash persistente della ROM di prova viene cancellata a ogni avvio.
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
            if (baseRom == null) throw new FileNotFoundException("Nessuna ROM compilata con una campagna valida (dist/manor.rom o src/editor.rom).");
            var l = level.Clone();
            if (startCol >= 0 && startRow >= 0)
            {
                // la partenza e' il portale: si toglie quello (o il tile START) di prima e si mette nella cella scelta
                var ts = p.Tiles;
                for (int i = 0; i < l.Tiles.Length; i++) if (ts.IsStartPart(l.Tiles[i])) l.Tiles[i] = 0;
                l.StartX = startCol; l.StartY = startRow;
                l[startCol, startRow] = ts.PortB;
                if (startRow > 0) l[startCol, startRow - 1] = ts.PortT;
                l.Ents.RemoveAll(e => e.Col == startCol && (e.Row == startRow || e.Row == startRow - 1));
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
            get { return Project.GetSetting("machine", "Panasonic_FS-A1FX"); }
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
            string script = WriteScript();
            var psi = new ProcessStartInfo(openmsx, "-machine " + Machine + " -script \"" + script + "\"")
            {
                UseShellExecute = false,
                WorkingDirectory = Path.GetDirectoryName(openmsx),
            };
            return Process.Start(psi);
        }

        /// <summary>
        /// Indirizzi (pagina 1) dei cicli del menu principale (mn_loop) e del menu della campagna (cp_loop), cercati nel codice
        /// della ROM: "ld a,7 / ld hl,v_prev7 / call edge / ld (v_e7),a" seguito da "bit 7,a / jr nz / ld a,(v_e8)" (menu)
        /// o da "bit 2,a / jr nz / bit 7,a" (campagna). -1 se la sequenza manca o non e' unica.
        /// </summary>
        public static void FindMenuLoops(byte[] rom, out int menu, out int camp)
        {
            menu = camp = -1;
            int nm = 0, nc = 0;
            int end = Math.Min(rom.Length, 0x4000) - 16;      // segmenti 0-1 = pagina 1 (0x4000-0x7FFF)
            for (int i = 0; i < end; i++)
            {
                if (rom[i] != 0x3E || rom[i + 1] != 0x07 || rom[i + 2] != 0x21 || rom[i + 5] != 0xCD || rom[i + 8] != 0x32) continue;
                int j = i + 11;
                if (rom[j] == 0xCB && rom[j + 1] == 0x7F && rom[j + 2] == 0x20 && rom[j + 4] == 0x3A) { menu = 0x4000 + i; nm++; }
                if (rom[j] == 0xCB && rom[j + 1] == 0x57 && rom[j + 2] == 0x20 && rom[j + 4] == 0xCB && rom[j + 5] == 0x7F) { camp = 0x4000 + i; nc++; }
            }
            if (nm != 1) menu = -1;
            if (nc != 1) camp = -1;
        }

        /// <summary>Script di openMSX: inserisce la ROM di prova, sceglie "Play the campaign" e il livello 1.</summary>
        public static string WriteScript()
        {
            string script = Path.Combine(Dir, "creator_test.tcl");
            int menu, camp;
            FindMenuLoops(File.ReadAllBytes(RomPath), out menu, out camp);
            var s = new System.Text.StringBuilder();
            s.Append("# generato dal Creator: ROM di prova, Play the campaign -> livello 1\n");
            s.Append("carta \"" + Tcl(RomPath) + "\" -romtype Yamanooto\n");
            s.Append("reset\n");
            s.Append("set throttle off\n");
            s.Append("proc ctap {} { keymatrixdown 7 0x80; after time 0.25 { keymatrixup 7 0x80 } }\n");
            if (camp >= 0)
            {
                // INVIO ogni 2 s finche' il menu della campagna non e' comparso (titolo, menu principale e sottomenu
                // PLAY -> 1 PLAYER: quanti passi servono dipende dalla versione della ROM, e il ciclo del menu principale
                // non sempre e' in pagina 1) e finche' il programma gira ancora nel menu della campagna; poi velocita' normale
                s.Append("set ::c_c 0\nset ::c_done 0\nset ::c_n 0\n");
                s.AppendFormat("debug set_bp 0x{0:X4} {{$::c_done == 0}} {{ set ::c_c 1 }}\n", camp);
                s.Append("proc ctick {} {\n" +
                         "  if {$::c_c} { set ::c_seen 1; ctap } elseif {![info exists ::c_seen]} { ctap } else { set ::c_done 1; set throttle on; return }\n" +
                         "  set ::c_c 0\n" +
                         "  if {[incr ::c_n] < 150} { after time 2 ctick } else { set throttle on }\n" +
                         "}\n");
                s.Append("after time 4 ctick\n");
            }
            else
            {
                // titolo -> PLAY -> 1 PLAYER -> lista della campagna -> livello 1
                s.Append("after time 30 { ctap }\nafter time 38 { ctap }\nafter time 46 { ctap }\nafter time 54 { ctap }\nafter time 55 { set throttle on }\n");
            }
            File.WriteAllText(script, s.ToString());
            return script;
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
