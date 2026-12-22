using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Windows.Forms;
using IlManiero.Creator.Model;
using IlManiero.Creator.UI;

namespace IlManiero.Creator
{
    static class Program
    {
        /// <summary>
        /// Avvio:
        ///   Creator.exe                         cerca la cartella del gioco risalendo da quella dell'eseguibile
        ///   Creator.exe [cartella_gioco]        apre il progetto indicato
        ///   Creator.exe --selftest cartella     rilegge e riscrive (in memoria) livelli e campagna, verifica che i byte siano identici
        ///                                       e verifica ogni livello (risultato in %TEMP%\CreatorSelfTest.txt)
        ///   Creator.exe --testrom cartella file.lvl [colonna riga]   crea la ROM di prova senza avviare openMSX
        ///   Creator.exe --snapshot cartella cartella_png              immagini dell'interfaccia
        ///   Creator.exe --build cartella        compila la ROM come il menu Gioco > Compila (%TEMP%\CreatorBuild.txt)
        /// </summary>
        [STAThread]
        static int Main(string[] args)
        {
            if (args.Length >= 2 && args[0] == "--selftest")
            {
                string report;
                bool ok;
                try { report = SelfTest(args[1], out ok); }
                catch (Exception ex) { report = "ERRORE: " + ex; ok = false; }
                File.WriteAllText(Path.Combine(Path.GetTempPath(), "CreatorSelfTest.txt"), report);
                return ok ? 0 : 1;
            }
            if (args.Length >= 2 && args[0] == "--build")
            {
                var sbl = new StringBuilder();
                bool ok;
                try { ok = GameBuild.Build(Path.GetFullPath(args[1]), l => { lock (sbl) sbl.AppendLine(l); }); }
                catch (Exception ex) { sbl.AppendLine("ERRORE: " + ex.Message); ok = false; }
                File.WriteAllText(Path.Combine(Path.GetTempPath(), "CreatorBuild.txt"), sbl.ToString());
                return ok ? 0 : 1;
            }
            if (args.Length >= 3 && args[0] == "--export")
            {
                string log;
                try
                {
                    int z = args.Length >= 4 ? int.Parse(args[3]) : 1;
                    if (!PngExport.Scales.Contains(z)) throw new ArgumentException("scala non valida: " + string.Join(", ", PngExport.Scales));
                    log = PngExport.SaveAll(Project.Open(args[1]), Path.GetFullPath(args[2]), z);
                }
                catch (Exception ex) { log = "ERRORE: " + ex.Message; }
                File.WriteAllText(Path.Combine(Path.GetTempPath(), "CreatorExport.txt"), log);
                return log.StartsWith("ERRORE") ? 1 : 0;
            }
            if (args.Length >= 3 && args[0] == "--testrom")
            {
                string log;
                try
                {
                    var p = Project.Open(args[1]);
                    var l = Level.Load(args[2]);
                    int c = args.Length >= 5 ? int.Parse(args[3]) : -1, r = args.Length >= 5 ? int.Parse(args[4]) : -1;
                    log = "ROM di prova: " + TestRun.RomPath + " (base " + TestRun.BuildRom(p, l, c, r) + ")";
                    log += "\r\nscript openMSX: " + TestRun.WriteScript();
                }
                catch (Exception ex) { log = "ERRORE: " + ex.Message; }
                File.WriteAllText(Path.Combine(Path.GetTempPath(), "CreatorTestRom.txt"), log);
                return log.StartsWith("ERRORE") ? 1 : 0;
            }

            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);

            if (args.Length >= 3 && args[0] == "--snapshot")
            {
                var f = new MainForm(args[1]) { WindowState = FormWindowState.Normal, StartPosition = FormStartPosition.Manual, Location = new System.Drawing.Point(-4000, -4000), ShowInTaskbar = false };
                f.Show();
                Application.DoEvents();
                f.SaveSnapshots(args[2]);
                f.Dispose();
                return 0;
            }

            string root = args.Length > 0 && Directory.Exists(args[0]) ? args[0] : null;
            Application.Run(new MainForm(root));
            return 0;
        }

        /// <summary>Posizioni di what in data (Skip(i) a ogni posizione e' troppo lento con la ROM da 512 KB).</summary>
        static List<int> FindAll(byte[] data, byte[] what)
        {
            var hits = new List<int>();
            for (int i = 0; i + what.Length <= data.Length; i++)
            {
                int j = 0;
                while (j < what.Length && data[i + j] == what[j]) j++;
                if (j == what.Length) hits.Add(i);
            }
            return hits;
        }

        static string SelfTest(string root, out bool ok)
        {
            ok = true;
            var sb = new StringBuilder();
            var p = Project.Open(root);
            sb.AppendLine("Progetto: " + p.Root);
            sb.AppendLine("Tile: " + p.Tiles.Count + " (T_COUNT), START " + p.Tiles.Start + ", GOBLIN " + p.Tiles.Goblin + ", BAT " + p.Tiles.Bat + ", PORTB " + p.Tiles.PortB);
            foreach (var e in p.LoadErrors) { sb.AppendLine("ERRORE lettura: " + e); ok = false; }
            foreach (var l in p.Levels)
            {
                var orig = File.ReadAllBytes(l.FilePath);
                bool same = l.Encode().SequenceEqual(orig);
                if (!same) ok = false;
                var issues = LevelCheck.Run(l, p.Tiles);
                sb.AppendLine(string.Format("{0,-10} {1}x{2} {3,5} byte, {4,2} nemici  riscrittura identica: {5}   errori {6}, avvisi {7}",
                    l.Name, l.W, l.H, orig.Length, l.Ents.Count, same ? "SI" : "NO",
                    issues.Count(i => i.Level == Severity.Errore), issues.Count(i => i.Level == Severity.Avviso)));
                foreach (var i in issues) sb.AppendLine("    " + i);
                for (int rr = 0; rr < l.H; rr++)
                    for (int cc = 0; cc < l.W; cc++)
                    {
                        if (!p.Tiles.IsEnemy(l[cc, rr])) continue;
                        var en = l.EnemyAt(cc, rr) ?? new EnemyRec { Col = cc, Row = rr };
                        int a, b;
                        bool ok2 = EnemySim.Extent(l, p.Tiles, en, out a, out b);
                        sb.AppendLine(string.Format("    escursione {0} ({1},{2}) raggio {3}: {4}", l[cc, rr] == p.Tiles.Bat ? "pipistrello" : "goblin", cc, rr, en.Range,
                                                    ok2 ? "x " + a + ".." + b + " px" : "nessuna (cade)"));
                    }
            }
            var c = p.Campaign;
            sb.AppendLine("Campagna: " + c.Entries.Count + " livelli (cp_n = " + c.CompiledCount + "), " + c.UsedBytes + " byte: " +
                          string.Join(", ", c.Entries.Select(e => e.Label)));
            if (File.Exists(c.BinPath))
            {
                bool same = Campaign.Build(c.Items()).SequenceEqual(File.ReadAllBytes(c.BinPath));
                sb.AppendLine("campaign.bin ricostruito identico: " + (same ? "SI" : "NO"));
                if (!same) ok = false;
            }
            sb.AppendLine("ROM con la campagna: " + string.Join(", ", Campaign.RomsWithCampaign(p.Root)));
            if (p.Tiles.Editable)
            {
                var a = Path.Combine(p.Root, "assets");
                bool same = p.Tiles.Encode().SequenceEqual(File.ReadAllBytes(Path.Combine(a, "tiles.bin")));
                var segs = p.Tiles.Segments();
                for (int k = 0; k < segs.Length; k++)
                {
                    string f = Path.Combine(a, k == 0 ? "tiles_seg.bin" : "tiles_seg" + (k + 1) + ".bin");
                    same &= File.Exists(f) && segs[k].SequenceEqual(File.ReadAllBytes(f));
                }
                sb.AppendLine("Tile: tiles.bin e tiles_seg*.bin ricostruiti identici: " + (same ? "SI" : "NO") + ", modificati: " + p.Tiles.EditedIds.Count());
                if (!same) ok = false;
            }
            else { sb.AppendLine("Tile: assets/tiles.bin mancante o corto"); ok = false; }
            foreach (var e in p.Fonts.Errors) { sb.AppendLine("ERRORE font: " + e); ok = false; }
            var gameRom = File.Exists(Project.GameRom(p.Root)) ? File.ReadAllBytes(Project.GameRom(p.Root)) : new byte[0];
            foreach (var f in p.Fonts.Fonts)
            {
                bool same = f.Render() == File.ReadAllText(f.Path_, Encoding.UTF8);
                var bytes = f.Encode();
                int hits = FindAll(gameRom, bytes).Count;
                sb.AppendLine(string.Format("Font {0}: {1} glifi, {2} byte, riscrittura identica: {3}, nella ROM: {4} volte, modificati: {5}",
                    f.Key, f.Count, bytes.Length, same ? "SI" : "NO", hits, f.EditedGlyphs.Count()));
                if (!same) ok = false;
            }
            var sw = p.Sprites;
            foreach (var e in sw.Errors) { sb.AppendLine("ERRORE sprite software: " + e); ok = false; }
            if (sw.Loaded)
            {
                string bad;
                bool same = sw.RoundTrip(p.Root, out bad);
                sb.AppendLine(string.Format("Sprite software: {0} frame, swfr*.inc e swtab.inc rigenerati identici: {1}{2}, in dist/manor.rom: {3}, modificati: {4}",
                    sw.Frames.Count, same ? "SI" : "NO", same ? "" : " (" + bad + ")", gameRom.Length > 0 && sw.RomMatches(gameRom) >= 0 ? "SI" : "NO (da ricompilare)",
                    sw.Edited.Count()));
                if (!same) ok = false;
            }
            if (!WriteTest(p.Root, sb)) ok = false;
            sb.AppendLine(ok ? "RISULTATO: OK" : "RISULTATO: DIFFERENZE");
            return sb.ToString();
        }

        /// <summary>Prova di scrittura su una copia temporanea: nuovo livello, campagna da 5 (cp_n cambia) e da 4 (segmento 6 della ROM).</summary>
        static bool WriteTest(string root, StringBuilder sb)
        {
            string tmp = Path.Combine(Path.GetTempPath(), "CreatorWriteTest");
            if (Directory.Exists(tmp)) Directory.Delete(tmp, true);
            foreach (var rel in new[] { @"assets\tileset.inc", @"assets\catalog.json", @"assets\tiles.png", @"assets\campaign.bin", @"assets\maniero\src\sprite.png",
                                        @"assets\tiles.bin", @"assets\palette.bin", @"assets\tiles_seg.bin", @"assets\tiles_seg2.bin", @"assets\tiles_seg3.bin",
                                        Path.Combine("src", "editor.asm"), Path.Combine("src", "campaign.asm"), Path.Combine("dist", "manor.rom"),
                                        Path.Combine("src", "textfont.inc"), Path.Combine("src", "arcfont.inc"), Path.Combine("src", "hudfont.inc"),
                                        Path.Combine("src", "swfr10.inc"), Path.Combine("src", "swfr11.inc"), Path.Combine("src", "swfr12.inc"),
                                        Path.Combine("src", "swfr13.inc"), Path.Combine("src", "swfr33.inc"), Path.Combine("src", "swfr34.inc"), Path.Combine("src", "swfr35.inc"), Path.Combine("src", "swtab.inc") })
            {
                // i file del progetto vero si cercano anche con la struttura vecchia (editor/, dist/maniero.rom)
                string from = Path.Combine(root, rel);
                if (rel.StartsWith("src")) from = Path.Combine(Project.SrcDir(root), Path.GetFileName(rel));
                if (rel.StartsWith("dist")) from = Project.GameRom(root);
                Directory.CreateDirectory(Path.GetDirectoryName(Path.Combine(tmp, rel)));
                File.Copy(from, Path.Combine(tmp, rel));
            }
            Directory.CreateDirectory(Path.Combine(tmp, "assets", "levels"));
            foreach (var f in Directory.GetFiles(Path.Combine(root, "assets", "levels"), "*.lvl")) File.Copy(f, Path.Combine(tmp, "assets", "levels", Path.GetFileName(f)));

            bool ok = true;
            Action<bool, string> chk = (c, what) => { sb.AppendLine("  scrittura: " + what + ": " + (c ? "SI" : "NO")); if (!c) ok = false; };
            var p = Project.Open(tmp);
            var l = NewLevelDialog.Make(p.Tiles, true, 32, true, "Prova scrittura");
            l.FilePath = Path.Combine(p.LevelsDir, "prova.lvl");
            p.Levels.Add(l);
            p.SaveLevel(l);
            var issues = LevelCheck.Run(l, p.Tiles);
            chk(!issues.Any(i => i.Level == Severity.Errore), "livello nuovo (cornice) senza errori");
            chk(Level.Load(l.FilePath).Encode().SequenceEqual(l.Encode()) && File.Exists(Path.ChangeExtension(l.FilePath, ".png")), "livello nuovo salvato e riletto, anteprima PNG");

            // campagna: i controlli partono da quella del progetto, qualunque sia il numero di livelli
            Func<Campaign, List<string>> names = c => c.Entries.Select(e => e.Level != null ? e.Level.Name : "(senza file) " + e.Title).ToList();
            var start = names(p.Campaign);
            int n0 = start.Count;
            if (n0 == 0 || n0 >= Campaign.MaxLevels)
                sb.AppendLine("  scrittura della campagna: saltata (" + n0 + " livelli: ne serve almeno uno e meno di " + Campaign.MaxLevels + ")");
            else
            {
                p.Campaign.Add(l);
                p.Campaign.Save();
                chk(Campaign.ReadCpN(p.Campaign.AsmPath) == n0 + 1, "campagna da " + (n0 + 1) + ": cp_n = " + (n0 + 1) + " in campaign.asm");
                var p2 = Project.Open(tmp);
                chk(names(p2.Campaign).SequenceEqual(start.Concat(new[] { "prova" })), "campagna da " + (n0 + 1) + " riletta, voci legate ai file");

                // via il livello aggiunto, e il primo va al terzo posto (o in fondo, se i livelli sono meno di tre)
                p2.Campaign.Entries.RemoveAt(n0);
                var e0 = p2.Campaign.Entries[0];
                p2.Campaign.Entries.RemoveAt(0);
                p2.Campaign.Entries.Insert(Math.Min(2, n0 - 1), e0);
                p2.Campaign.Dirty = true;
                p2.Campaign.Save();
                var order = start.Skip(1).ToList();
                order.Insert(Math.Min(2, n0 - 1), start[0]);
                var rom = File.ReadAllBytes(Path.Combine(tmp, "dist", "manor.rom"));
                var seg = File.ReadAllBytes(p2.Campaign.BinPath);
                chk(rom.Skip(Campaign.Segment * Campaign.SegSize).Take(Campaign.SegSize).SequenceEqual(seg), "campagna da " + n0 + ": segmento 6 di dist/manor.rom = campaign.bin");
                var p3 = Project.Open(tmp);
                chk(names(p3.Campaign).SequenceEqual(order), "nuovo ordine riletto (" + string.Join(", ", order) + ")");

                // un livello della campagna modificato e salvato aggiorna la sua voce, e solo quella
                int at3 = p3.Campaign.Entries.FindLastIndex(e => e.Level != null);
                if (at3 >= 0)
                {
                    var lv = p3.Campaign.Entries[at3].Level;
                    var others = p3.Campaign.Entries.Where(e => e.Level != lv).Select(e => e.Title).ToList();
                    lv.Title = "Prova titolo X"; lv.Dirty = true;
                    p3.SaveLevel(lv);
                    chk(p3.Campaign.Dirty && p3.Campaign.Entries[at3].Title == lv.Title && p3.Campaign.Entries[at3].Blob.SequenceEqual(lv.Encode()) &&
                        p3.Campaign.Entries.Where(e => e.Level != lv).Select(e => e.Title).SequenceEqual(others), "salvare un livello della campagna (" + lv.Name + ") aggiorna la sua voce");
                }
            }

            // Tile Studio: un tile modificato e salvato finisce in tiles.bin, tile_edits.json e nei segmenti 5/7/8 della ROM
            if (File.Exists(Path.Combine(tmp, @"assets\tiles_seg.bin")) && File.ReadAllBytes(Path.Combine(tmp, "dist", "manor.rom")).Skip(5 * TileSet.SegSize).Take(TileSet.SegSize)
                    .SequenceEqual(File.ReadAllBytes(Path.Combine(tmp, @"assets\tiles_seg.bin"))))
            {
                var romBefore = File.ReadAllBytes(Path.Combine(tmp, "dist", "manor.rom"));
                var pt = Project.Open(tmp);
                int id = pt.Tiles.T["BRICK"], id2 = pt.Tiles.Count - 1;
                var px = (byte[])pt.Tiles.Pix[id].Clone();
                for (int i = 0; i < 16; i++) px[i * 17] = 15;              // diagonale bianca
                pt.Tiles.SetPixels(id, px);
                var px2 = (byte[])pt.Tiles.Pix[id2].Clone();
                px2[0] = (byte)((px2[0] + 1) & 15);
                pt.Tiles.SetPixels(id2, px2);
                sb.AppendLine("  " + pt.Tiles.Save(tmp));
                var rom2 = File.ReadAllBytes(Path.Combine(tmp, "dist", "manor.rom"));
                var segs = pt.Tiles.Segments();
                chk(TileSet.TileSegments.Select((s, k) => rom2.Skip(s * TileSet.SegSize).Take(TileSet.SegSize).SequenceEqual(segs[k])).All(x => x),
                    "tile: segmenti 5/7/8 di dist/manor.rom = tiles_seg*.bin nuovi");
                chk(rom2.Length == romBefore.Length && Enumerable.Range(0, rom2.Length / TileSet.SegSize).Where(s => !TileSet.TileSegments.Contains(s))
                    .All(s => rom2.Skip(s * TileSet.SegSize).Take(TileSet.SegSize).SequenceEqual(romBefore.Skip(s * TileSet.SegSize).Take(TileSet.SegSize))),
                    "tile: gli altri segmenti della ROM non cambiano");
                var pr = Project.Open(tmp);
                chk(pr.Tiles.Pix[id].SequenceEqual(px) && pr.Tiles.Pix[id2].SequenceEqual(px2) && pr.Tiles.EditedIds.SequenceEqual(new[] { id, id2 }),
                    "tile: modifiche rilette da tiles.bin e tile_edits.json");
                pr.Tiles.SetPixels(id, pr.Tiles.Orig[id]);
                pr.Tiles.SetPixels(id2, pr.Tiles.Orig[id2]);
                pr.Tiles.Save(tmp);
                chk(!File.Exists(TileSet.EditsFile(tmp)) && File.ReadAllBytes(Path.Combine(tmp, "dist", "manor.rom")).SequenceEqual(romBefore),
                    "tile: ripristino degli originali = ROM e file di partenza, tile_edits.json cancellato");

                // classe di collisione: tileset.inc, catalog.json, tabella tile_class della ROM, tile_edits.json
                string incf = Path.Combine(tmp, @"assets\tileset.inc"), catf = Path.Combine(tmp, @"assets\catalog.json");
                var incBefore = File.ReadAllBytes(incf); var catBefore = File.ReadAllBytes(catf);
                var oldTab = TileSet.ReadClassTable(File.ReadAllText(incf)).Take(pr.Tiles.Count).ToArray();
                int hitsBefore = FindAll(romBefore, oldTab).Count;
                chk(hitsBefore == 1, "classi: tabella tile_class trovata una sola volta in dist/manor.rom");
                var pc = Project.Open(tmp);
                pc.Tiles.SetClass(id, TileClass.Piattaforma);
                sb.AppendLine("  " + pc.Tiles.Save(tmp));
                var newTab = pc.Tiles.ClassTable();
                var rom3 = File.ReadAllBytes(Path.Combine(tmp, "dist", "manor.rom"));
                int at = FindAll(rom3, newTab).FirstOrDefault();
                chk(at > 0 && rom3[at + id] == (byte)TileClass.Piattaforma && rom3.Where((b, i) => b != romBefore[i]).Count() == 1, "classi: un solo byte cambiato nella ROM (tile_class)");
                var pc2 = Project.Open(tmp);
                chk(pc2.Tiles.Cls(id) == TileClass.Piattaforma && pc2.Tiles.IsClassEdited(id) && !pc2.Tiles.IsPixelEdited(id) &&
                    File.ReadAllText(catf).Contains("\"classe\": \"piattaforma\"") && TileSet.ReadClassTable(File.ReadAllText(incf))[id] == 2,
                    "classi: riletta da tileset.inc, catalog.json e tile_edits.json");
                pc2.Tiles.SetClass(id, pc2.Tiles.OrigClass[id]);
                pc2.Tiles.Save(tmp);
                chk(File.ReadAllBytes(incf).SequenceEqual(incBefore) && File.ReadAllBytes(catf).SequenceEqual(catBefore) && !File.Exists(TileSet.EditsFile(tmp)) &&
                    File.ReadAllBytes(Path.Combine(tmp, "dist", "manor.rom")).SequenceEqual(romBefore), "classi: ripristino = tileset.inc, catalog.json e ROM identici");
            }
            else sb.AppendLine("  scrittura dei tile: saltata (dist/manor.rom non e' compilata con assets/tiles_seg.bin)");

            // Font: un glifo modificato finisce nel .inc, in font_edits.json e nella ROM; ripristinato, tutto torna com'era
            {
                var pf = Project.Open(tmp);
                var romBefore = File.ReadAllBytes(Path.Combine(tmp, "dist", "manor.rom"));
                foreach (var f in pf.Fonts.Fonts)
                {
                    var incBefore = File.ReadAllBytes(f.Path_);
                    var oldBytes = f.Encode();
                    int g = f.GlyphFor('A');
                    var px = (byte[])f.Px[g].Clone();
                    px[0] = (byte)(px[0] == 0 ? 1 : 0);
                    f.SetPixels(g, px);
                    var newBytes = f.Encode();
                    sb.AppendLine("  " + pf.Fonts.Save(tmp));
                    var romF = File.ReadAllBytes(Path.Combine(tmp, "dist", "manor.rom"));
                    int diff = romF.Where((v, i) => v != romBefore[i]).Count();
                    var re = Project.Open(tmp).Fonts.Fonts.First(x => x.Key == f.Key);
                    chk(re.Px[g].SequenceEqual(px) && re.IsEdited(g) && File.Exists(FontSet.EditsFile(tmp)), "font " + f.Key + ": glifo riletto da .inc e font_edits.json");
                    chk(oldBytes.Length == newBytes.Length && diff == 1, "font " + f.Key + ": un solo byte cambiato in dist/manor.rom");
                    f.SetPixels(g, f.Orig[g]);
                    pf.Fonts.Save(tmp);
                    chk(File.ReadAllBytes(f.Path_).SequenceEqual(incBefore) && !File.Exists(FontSet.EditsFile(tmp)) &&
                        File.ReadAllBytes(Path.Combine(tmp, "dist", "manor.rom")).SequenceEqual(romBefore), "font " + f.Key + ": ripristino = .inc e ROM identici");
                }
            }
            // Sprite software: un frame modificato (e il gemello del giocatore 2) finisce nei .inc, in swsprite_edits.json e nei
            // segmenti dei frame nella ROM; ripristinato, tutto torna com'era
            {
                var ps = Project.Open(tmp);
                var romPath = Path.Combine(tmp, "dist", "manor.rom");
                var romBefore = File.ReadAllBytes(romPath);
                if (ps.Sprites.Loaded && ps.Sprites.RomMatches(romBefore) >= 0)
                {
                    var incBefore = SwSpriteSet.Segs.Select(k => File.ReadAllBytes(Path.Combine(tmp, "src", "swfr" + k + ".inc"))).ToList();
                    var tabBefore = File.ReadAllBytes(Path.Combine(tmp, "src", "swtab.inc"));
                    var g = ps.Sprites["gob_r0"];
                    var px = (byte[])g.Px.Clone();
                    for (int i = 0; i < 16; i++) px[i * 16 + 7] = 15;           // colonna bianca: piu' pixel opachi, il codice cresce
                    ps.Sprites.SetPixels(g, px);
                    var h = ps.Sprites["h1r_jump"];
                    var hx = (byte[])h.Px.Clone();
                    hx[0] = 9; hx[1] = 0;                                       // byte mezzo opaco: il secondo pixel diventa nero
                    ps.Sprites.SetPixels(h, hx);
                    sb.AppendLine("  " + ps.Sprites.Save(tmp));
                    var rom2 = File.ReadAllBytes(romPath);
                    var segs = ps.Sprites.Segments();
                    chk(Enumerable.Range(0, SwSpriteSet.Segs.Length).All(k => rom2.Skip(SwSpriteSet.Segs[k] * 8192).Take(8192).SequenceEqual(segs[k])), "sprite: segmenti dei frame di dist/manor.rom rigenerati");
                    chk(ps.Sprites.RomMatches(rom2) >= 0, "sprite: tabella swf_adr/swf_seg aggiornata nella ROM");
                    chk(Enumerable.Range(0, rom2.Length / 8192).Where(s => !SwSpriteSet.Segs.Contains(s)).All(s => s == 3 ||
                        rom2.Skip(s * 8192).Take(8192).SequenceEqual(romBefore.Skip(s * 8192).Take(8192))), "sprite: gli altri segmenti (tranne il 3, tabella) non cambiano");
                    var pr = Project.Open(tmp);
                    chk(pr.Sprites["gob_r0"].Px.SequenceEqual(px) && pr.Sprites["h1r_jump"].Px.SequenceEqual(hx) && pr.Sprites["h1r_jump"].Disk[1] == 1 &&
                        pr.Sprites.Edited.Select(f => f.Name).SequenceEqual(new[] { "h1r_jump", "gob_r0" }) && File.Exists(SwSpriteSet.EditsFile(tmp)),
                        "sprite: modifiche rilette da swfr*.inc e swsprite_edits.json (contorno nero aggiunto)");
                    foreach (var f in pr.Sprites.Frames) pr.Sprites.SetPixels(f, f.Orig);
                    pr.Sprites.Save(tmp);
                    chk(Enumerable.Range(0, SwSpriteSet.Segs.Length).All(k => File.ReadAllBytes(Path.Combine(tmp, "src", "swfr" + SwSpriteSet.Segs[k] + ".inc")).SequenceEqual(incBefore[k])) &&
                        File.ReadAllBytes(Path.Combine(tmp, "src", "swtab.inc")).SequenceEqual(tabBefore) && !File.Exists(SwSpriteSet.EditsFile(tmp)) &&
                        File.ReadAllBytes(romPath).SequenceEqual(romBefore), "sprite: ripristino = .inc, swtab.inc e ROM identici");
                }
                else sb.AppendLine("  scrittura degli sprite: saltata (dist/manor.rom non e' compilata con src/swfr*.inc)");
            }
            Directory.Delete(tmp, true);
            return ok;
        }
    }
}
