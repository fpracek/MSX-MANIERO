using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace IlManiero.Creator.Model
{
    /// <summary>
    /// Menu "Gioco": compila la ROM come src/build.sh (sjasmplus editor.asm, poi sjasmplus -DTESTBUILD editor.asm) e copia
    /// src/editor.rom in dist/manor.rom; "Compila e avvia" lancia poi openMSX come dist/run_game.bat
    /// (-machine M -ext unapinet -script dist/manor.tcl).
    /// </summary>
    public static class GameBuild
    {
        public static string FindSjasm()
        {
            var cands = new List<string>();
            string saved = Project.GetSetting("sjasmplus", null);
            if (saved != null) cands.Add(saved);
            string env = Environment.GetEnvironmentVariable("SJASMPLUS");
            if (!string.IsNullOrEmpty(env)) cands.Add(env);
            foreach (var d in (Environment.GetEnvironmentVariable("PATH") ?? "").Split(';'))
            {
                try { if (d.Trim().Length > 0) cands.Add(Path.Combine(d.Trim().Trim('"'), "sjasmplus.exe")); } catch { }
            }
            return cands.FirstOrDefault(File.Exists);
        }

        /// <summary>Compila. log riceve le righe di sjasmplus (da un thread di lavoro). true = nessun errore e dist/manor.rom aggiornata.</summary>
        public static bool Build(string root, Action<string> log)
        {
            string sj = FindSjasm();
            if (sj == null) { log("sjasmplus non trovato: impostarlo in Opzioni > Percorso di sjasmplus (o metterlo nel PATH)."); return false; }
            string src = Project.SrcDir(root);
            log("sjasmplus: " + sj);
            log("cartella: " + src);
            foreach (var args in new[] { "editor.asm", "-DTESTBUILD editor.asm" })
            {
                log("");
                log("> sjasmplus " + args);
                int errors;
                if (Run(sj, args, src, log, out errors) != 0 || errors != 0)
                {
                    log("COMPILAZIONE FALLITA" + (errors > 0 ? " (" + errors + " errori)" : ""));
                    return false;
                }
            }
            string rom = Path.Combine(src, "editor.rom"), dist = Project.GameRom(root);
            if (!File.Exists(rom)) { log("manca " + rom); return false; }
            Directory.CreateDirectory(Path.GetDirectoryName(dist));
            File.Copy(rom, dist, true);
            log("");
            log("Copiato " + rom + " -> " + dist);
            log("COMPILAZIONE RIUSCITA");
            return true;
        }

        static int Run(string exe, string args, string dir, Action<string> log, out int errors)
        {
            int err = 0;
            var psi = new ProcessStartInfo(exe, args)
            {
                WorkingDirectory = dir, UseShellExecute = false, CreateNoWindow = true,
                RedirectStandardOutput = true, RedirectStandardError = true,
            };
            using (var p = new Process { StartInfo = psi })
            {
                DataReceivedEventHandler h = (s, e) =>
                {
                    if (e.Data == null) return;
                    // i soli avvisi "RAM limit exceeded ... by ORG" sono attesi (segmenti oltre i 64 KB): non si mostrano
                    if (e.Data.Contains("RAM limit exceeded")) return;
                    var m = Regex.Match(e.Data, @"Errors:\s*(\d+)");
                    if (m.Success) err = int.Parse(m.Groups[1].Value);
                    log(e.Data);
                };
                p.OutputDataReceived += h;
                p.ErrorDataReceived += h;
                p.Start();
                p.BeginOutputReadLine();
                p.BeginErrorReadLine();
                p.WaitForExit();
                p.WaitForExit();            // svuota i buffer asincroni
                errors = err;
                return p.ExitCode;
            }
        }

        /// <summary>Avvia il gioco in openMSX come dist/run_game.bat. Restituisce il processo.</summary>
        public static Process Launch(string root, string openmsx)
        {
            string dist = Path.GetDirectoryName(Project.GameRom(root));
            string tcl = Path.Combine(dist, "manor.tcl");
            if (!File.Exists(tcl)) throw new FileNotFoundException("manca " + tcl);
            var psi = new ProcessStartInfo(openmsx, "-machine " + TestRun.Machine + " -ext unapinet -script \"" + tcl + "\"")
            {
                UseShellExecute = false,
                WorkingDirectory = dist,
            };
            return Process.Start(psi);
        }
    }
}
