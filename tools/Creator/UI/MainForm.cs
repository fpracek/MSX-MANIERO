using System;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    public class MainForm : Form
    {
        Project _p;
        readonly TabControl _tabs = new TabControl { Dock = DockStyle.Fill };
        readonly MapTab _mapTab = new MapTab();
        readonly CampaignTab _campTab = new CampaignTab();
        readonly TilesTab _tilesTab = new TilesTab();
        readonly FontsTab _fontsTab = new FontsTab();
        readonly SpritesTab _spritesTab = new SpritesTab();
        readonly ToolStripStatusLabel _status = new ToolStripStatusLabel();

        public MainForm(string root)
        {
            Text = "THE MANOR - Creator";
            Size = new Size(1500, 950);
            StartPosition = FormStartPosition.CenterScreen;
            WindowState = FormWindowState.Maximized;
            KeyPreview = true;

            var menu = new MenuStrip();
            var file = new ToolStripMenuItem("&File");
            file.DropDownItems.Add(new ToolStripMenuItem("&Apri progetto...", null, (s, e) => ChooseProject()));
            file.DropDownItems.Add(new ToolStripMenuItem("&Ricarica dal disco", null, (s, e) => { if (_p != null && ConfirmDiscard()) LoadProject(_p.Root); }));
            file.DropDownItems.Add(new ToolStripSeparator());
            file.DropDownItems.Add(new ToolStripMenuItem("&Salva tutto", null, (s, e) => SaveAll(), Keys.Control | Keys.S));
            file.DropDownItems.Add(new ToolStripSeparator());
            file.DropDownItems.Add(new ToolStripMenuItem("&Esci", null, (s, e) => Close()));
            var game = new ToolStripMenuItem("&Gioco");
            game.DropDownItems.Add(new ToolStripMenuItem("&Compila", null, (s, e) => BuildGame(false), Keys.F7));
            game.DropDownItems.Add(new ToolStripMenuItem("Compila e &avvia in openMSX", null, (s, e) => BuildGame(true), Keys.F5));
            var opt = new ToolStripMenuItem("&Opzioni");
            opt.DropDownItems.Add(new ToolStripMenuItem("Percorso di openMSX...", null, (s, e) => ChooseOpenMsx()));
            opt.DropDownItems.Add(new ToolStripMenuItem("Percorso di sjasmplus...", null, (s, e) => ChooseSjasm()));
            opt.DropDownItems.Add(new ToolStripMenuItem("Macchina per la prova...", null, (s, e) => ChooseMachine()));
            var help = new ToolStripMenuItem("&?");
            help.DropDownItems.Add(new ToolStripMenuItem("Guida rapida", null, (s, e) => ShowHelp()));
            menu.Items.Add(file); menu.Items.Add(game); menu.Items.Add(opt); menu.Items.Add(help);

            _tabs.TabPages.Add(_mapTab);
            _tabs.TabPages.Add(_campTab);
            _tabs.TabPages.Add(_tilesTab);
            _tabs.TabPages.Add(_fontsTab);
            _tabs.TabPages.Add(_spritesTab);
            _tabs.SelectedIndexChanged += (s, e) => { if (_tabs.SelectedTab == _campTab) _campTab.RefreshAll(); UpdateIds(); };

            var bar = new StatusStrip();
            bar.Items.Add(_status);
            Controls.Add(_tabs);
            Controls.Add(menu);
            Controls.Add(bar);
            MainMenuStrip = menu;

            _mapTab.Changed += (s, e) => UpdateTitle();
            _campTab.Changed += (s, e) => { _mapTab.AfterExternalSave(); UpdateTitle(); };
            _tilesTab.Changed += (s, e) => { _mapTab.Refresh(); UpdateTitle(); };
            _fontsTab.Changed += (s, e) => UpdateTitle();
            _spritesTab.Changed += (s, e) => { _mapTab.Refresh(); UpdateTitle(); };

            Shown += (s, e) =>
            {
                string r = root ?? Project.FindRoot(AppDomain.CurrentDomain.BaseDirectory) ?? Project.FindRoot(Environment.CurrentDirectory);
                if (r != null) LoadProject(r); else ChooseProject();
            };
        }

        [System.Runtime.InteropServices.DllImport("user32.dll")]
        static extern short GetKeyState(int vk);
        const int VK_LCONTROL = 0xA2;

        /// <summary>Ctrl sinistro premuto nella scheda Livelli: la mappa mostra il numero del tile di ogni cella.</summary>
        void UpdateIds()
        {
            _mapTab.ShowIds = ContainsFocus && _tabs.SelectedTab == _mapTab && (GetKeyState(VK_LCONTROL) & 0x8000) != 0;
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.ControlKey) UpdateIds();
            base.OnKeyDown(e);
        }

        protected override void OnKeyUp(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.ControlKey) UpdateIds();
            base.OnKeyUp(e);
        }

        protected override void OnDeactivate(EventArgs e)
        {
            _mapTab.ShowIds = false;
            base.OnDeactivate(e);
        }

        void ChooseProject()
        {
            if (!ConfirmDiscard()) return;
            using (var dlg = new FolderBrowserDialog { Description = "Cartella del gioco (quella che contiene src\\ e assets\\)" })
            {
                if (dlg.ShowDialog() != DialogResult.OK) return;
                if (!Project.LooksLikeProject(dlg.SelectedPath))
                {
                    MessageBox.Show("La cartella non contiene src\\editor.asm e assets\\tileset.inc.", "Apri progetto", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    return;
                }
                LoadProject(dlg.SelectedPath);
            }
        }

        public void LoadProject(string root)
        {
            try
            {
                _p = Project.Open(root);
                _mapTab.SetProject(_p);
                _campTab.SetProject(_p);
                _tilesTab.SetProject(_p);
                _fontsTab.SetProject(_p);
                _spritesTab.SetProject(_p);
                _status.Text = string.Format("Progetto: {0}   |   {1} tile, {2} livelli, campagna di {3}", _p.Root, _p.Tiles.Count, _p.Levels.Count, _p.Campaign.Entries.Count);
                if (_p.LoadErrors.Count > 0)
                    MessageBox.Show("Alcuni livelli non si leggono:\n" + string.Join("\n", _p.LoadErrors), "Apri progetto", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                UpdateTitle();
            }
            catch (Exception ex)
            {
                MessageBox.Show("Impossibile aprire il progetto:\n" + ex.Message, "Apri progetto", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        void UpdateTitle()
        {
            Text = "THE MANOR - Creator" + (_p != null && _p.AnyDirty ? "  (modifiche non salvate)" : "");
        }

        void SaveAll()
        {
            if (_p == null) return;
            try
            {
                int n = 0;
                foreach (var l in _p.Levels.Where(l => l.Dirty).ToList()) { _p.SaveLevel(l); n++; }
                bool camp = _p.Campaign.Dirty;
                if (camp) _campTab.Save(false);
                string tiles = _p.Tiles.Dirty ? _p.Tiles.Save(_p.Root) : null;
                string fonts = _p.Fonts.Dirty ? _p.Fonts.Save(_p.Root) : null;
                string sprites = _p.Sprites.Dirty ? _p.Sprites.Save(_p.Root) : null;
                _tilesTab.RefreshMarks();
                _fontsTab.RefreshMarks();
                _spritesTab.RefreshMarks();
                _mapTab.AfterExternalSave();
                _campTab.RefreshAll();
                _status.Text = "Salvati " + n + " livelli" + (camp ? " e la campagna" + (_p.Campaign.NeedsRebuild ? " (ricompilare la ROM: il numero di livelli e' cambiato)" : "") : "") +
                               (tiles != null ? "   |   " + tiles : "") + (fonts != null ? "   |   " + fonts : "") + (sprites != null ? "   |   " + sprites : "");
                UpdateTitle();
            }
            catch (Exception ex) { MessageBox.Show("Errore nel salvataggio:\n" + ex.Message, "Salva", MessageBoxButtons.OK, MessageBoxIcon.Error); }
        }

        bool ConfirmDiscard()
        {
            if (_p == null || !_p.AnyDirty) return true;
            var r = MessageBox.Show("Ci sono modifiche non salvate. Salvarle?", "THE MANOR - Creator", MessageBoxButtons.YesNoCancel, MessageBoxIcon.Question);
            if (r == DialogResult.Cancel) return false;
            if (r == DialogResult.Yes) SaveAll();
            return true;
        }

        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (!ConfirmDiscard()) e.Cancel = true;
            base.OnFormClosing(e);
        }

        void ChooseOpenMsx()
        {
            using (var d = new OpenFileDialog { Filter = "openmsx.exe|openmsx.exe|Programmi|*.exe", Title = "Dov'e' openMSX?" })
            {
                string cur = TestRun.FindOpenMsx();
                if (cur != null) d.InitialDirectory = Path.GetDirectoryName(cur);
                if (d.ShowDialog(this) == DialogResult.OK) Project.SetSetting("openmsx", d.FileName);
            }
        }

        void ChooseSjasm()
        {
            using (var d = new OpenFileDialog { Filter = "sjasmplus.exe|sjasmplus.exe|Programmi|*.exe", Title = "Dov'e' sjasmplus?" })
            {
                string cur = GameBuild.FindSjasm();
                if (cur != null) d.InitialDirectory = Path.GetDirectoryName(cur);
                if (d.ShowDialog(this) == DialogResult.OK) Project.SetSetting("sjasmplus", d.FileName);
            }
        }

        /// <summary>Menu Gioco: compila la ROM (come src/build.sh) e la copia in dist/manor.rom; con launch avvia openMSX come run_game.bat.</summary>
        void BuildGame(bool launch)
        {
            if (_p == null) return;
            if (_p.AnyDirty)
            {
                var r = MessageBox.Show("Ci sono modifiche non salvate: la ROM si compila dai file su disco. Salvarle prima?",
                                        "Compila", MessageBoxButtons.YesNoCancel, MessageBoxIcon.Question);
                if (r == DialogResult.Cancel) return;
                if (r == DialogResult.Yes) { SaveAll(); if (_p.AnyDirty) return; }
            }
            if (GameBuild.FindSjasm() == null)
            {
                MessageBox.Show("sjasmplus non trovato: indicare dov'e'.", "Compila", MessageBoxButtons.OK, MessageBoxIcon.Information);
                ChooseSjasm();
                if (GameBuild.FindSjasm() == null) return;
            }
            string openmsx = null;
            if (launch)
            {
                openmsx = TestRun.FindOpenMsx();
                if (openmsx == null)
                {
                    MessageBox.Show("openMSX non trovato: indicare dov'e' openmsx.exe.", "Compila e avvia", MessageBoxButtons.OK, MessageBoxIcon.Information);
                    ChooseOpenMsx();
                    openmsx = TestRun.FindOpenMsx();
                    if (openmsx == null) return;
                }
            }
            bool ok;
            using (var dlg = new BuildDialog(_p.Root, launch, openmsx)) { dlg.ShowDialog(this); ok = dlg.Ok; }
            _status.Text = ok ? "Compilazione riuscita: " + Project.GameRom(_p.Root) + (launch ? " (avviata in openMSX)" : "") : "Compilazione fallita";
            if (ok) _campTab.RefreshAll();     // la ROM ricompilata puo' cambiare lo stato della campagna (cp_n)
        }

        void ChooseMachine()
        {
            string m = Microsoft.VisualBasic.Interaction.InputBox("Macchina openMSX per la prova (serve un MSX2+ o turbo R, V9958):", "Macchina", TestRun.Machine);
            if (m.Trim().Length > 0) TestRun.Machine = m.Trim();
        }

        /// <summary>Immagini dell'interfaccia (--snapshot).</summary>
        public void SaveSnapshots(string dir)
        {
            Directory.CreateDirectory(dir);
            Action<string> shot = name =>
            {
                Application.DoEvents();
                using (var bmp = new Bitmap(ClientSize.Width, ClientSize.Height))
                {
                    DrawToBitmap(bmp, new Rectangle(0, 0, bmp.Width, bmp.Height));
                    bmp.Save(Path.Combine(dir, name + ".png"), System.Drawing.Imaging.ImageFormat.Png);
                }
            };
            for (int i = 0; i < _tabs.TabPages.Count; i++) { _tabs.SelectedIndex = i; shot("tab" + i); }
            _tabs.SelectedTab = _fontsTab;
            _fontsTab.SelectForSnapshot(1); shot("font_arcade");
            _fontsTab.SelectForSnapshot(2); shot("font_hud");
            _fontsTab.SelectForSnapshot(0);
            _tabs.SelectedTab = _spritesTab;
            _spritesTab.SelectForSnapshot("bsr0"); shot("sprite_boss");
            _spritesTab.SelectForSnapshot("gob_r2"); shot("sprite_soldato");
            _tabs.SelectedIndex = 0;
            _mapTab.SelectForSnapshot(0, true);
            shot("nemico");
            _mapTab.ShowIds = true; shot("numeri_tile"); _mapTab.ShowIds = false;
            if (_p != null)
            {
                var tall = _p.Levels.FindIndex(l => l.Tall);
                if (tall >= 0) { _mapTab.SelectForSnapshot(tall, false); shot("alto"); }
                var lvl = _p.Levels.FirstOrDefault(l => l.Tall) ?? _p.Levels.FirstOrDefault();
                if (lvl != null)
                    using (var chk = new CheckDialog(() => LevelCheck.Run(lvl, _p.Tiles), () => lvl.Name))
                    {
                        chk.StartPosition = FormStartPosition.Manual;
                        chk.Location = new Point(-4000, -4000);
                        chk.Show();
                        Application.DoEvents();
                        using (var bmp = new Bitmap(chk.Width, chk.Height))
                        {
                            chk.DrawToBitmap(bmp, new Rectangle(0, 0, bmp.Width, bmp.Height));
                            bmp.Save(Path.Combine(dir, "verifica.png"), System.Drawing.Imaging.ImageFormat.Png);
                        }
                        chk.Close();
                    }
            }
        }

        void ShowHelp()
        {
            MessageBox.Show(
                "LIVELLI (assets/levels/*.lvl, formato v1 di docs/LEVEL.md)\n" +
                " - Normali 128x12 (come l'editor del gioco e il server) o alti 64x32 (campagna, docs/TALL.md).\n" +
                " - Pennello: clic sul foglio dei tile (trascina = blocco) o un pulsante 'Blocchi' (portale, porta...).\n" +
                " - Matita (destro = cancella), Rettangolo, Riempi, Contagocce, Gomma.\n" +
                " - Selezione: trascina = sceglie un blocco; compaiono Copia, Taglia, Incolla (Ctrl+C / X / V).\n" +
                "   Incolla: il blocco segue il mouse, clic = posa, destro o Esc = annulla; Canc = svuota la selezione.\n" +
                "   I nemici si copiano con le loro proprieta'; la partenza non si copia. Si puo' incollare in un altro livello.\n" +
                " - Nemici: clic sul vuoto = aggiunge (valori dalla barra 'Nemico'), clic = seleziona (anche con la Matita),\n" +
                "   trascina = sposta, destro o Canc = elimina. Proprieta' nella barra 'Nemico' o nel pannello a destra.\n" +
                " - Partenza: clic sulla cella dove parte l'eroe: ci va il portale (PORTB, con PORTT sopra).\n" +
                "   Uscita: la porta (DOORT sopra DOORB, pulsante 'Porta (uscita)').\n" +
                " - Ctrl sinistro tenuto premuto: su ogni blocco della mappa compare il numero del suo tile (rosso = inesistente).\n" +
                " - Piattaforme mobili (PLATH / PLATV, solo livelli alti, max 2): la corsa arriva al primo tile non vuoto\n" +
                "   (H a destra, max 12 caselle; V in basso, max 6 righe). 'Piattaforme' ne disegna il percorso.\n" +
                " - Verifica: limiti del motore, controllo C del gioco e percorso partenza -> chiave -> uscita.\n" +
                "   'Percorso' disegna il percorso trovato.\n" +
                " - Prova livello / Prova da qui: openMSX con una copia di dist/manor.rom in cui la campagna\n" +
                "   contiene solo questo livello (nessuna ricompilazione).\n\n" +
                "TILE (Tile Studio)\n" +
                " - Scheda 'Tile': scegli un tile e ridisegnalo (matita, linea, rettangolo, riempi, contagocce,\n" +
                "   specchia/ruota/sposta, annulla/ripeti, 'Originale' = tile generato da gen_tiles.py).\n" +
                " - 'Classe di collisione': come il motore tratta il tile (solido, piattaforma, pericolo...).\n" +
                "   Al salvataggio cambiano tileset.inc, catalog.json e la tabella tile_class delle ROM compilate.\n" +
                " - 'Salva tutto' scrive assets/tiles.bin, tiles.png, tiles_seg*.bin e tile_edits.json e aggiorna i\n" +
                "   segmenti 5/7/8 di dist/manor.rom (nessuna ricompilazione). gen_tiles.py riapplica tile_edits.json.\n\n" +
                "FONT\n" +
                " - Scheda 'Font': testo (textfont), arcade della schermata iniziale (arcfont), HUD (hudfont, 16 colori).\n" +
                "   Clic su un glifo (o il suo tasto) e ridisegnalo; sotto, un testo di prova scritto con il font.\n" +
                " - 'Salva tutto' scrive src/<font>.inc e assets/font_edits.json (riapplicato da gen_*font.py) e\n" +
                "   aggiorna dist/manor.rom se contiene il font com'era; altrimenti Gioco > Compila.\n\n" +
                "SPRITE (sprite software, MSX2+)\n" +
                " - Scheda 'Sprite': eroe, giocatore 2, soldato, medico, poliziotto, colonnello, proiettile, moneta, piattaforma.\n" +
                "   Scegli un frame e ridisegnalo (colore T = trasparente); l'anteprima anima i frame dello stesso movimento.\n" +
                "   'Aggiorna anche il giocatore 2' ricolora i frame del secondo giocatore; 'Copia specchiato' fa l'altro verso.\n" +
                " - Un byte (2 pixel) con un solo pixel opaco: l'altro diventa nero nel gioco (segnato con un punto).\n" +
                " - 'Salva tutto' rigenera src/swfr*.inc e swtab.inc, scrive assets/swsprite_edits.json (riapplicato\n" +
                "   da gen_swsprites.py) e aggiorna dist/manor.rom se contiene i frame di prima; altrimenti Gioco > Compila.\n\n" +
                "CAMPAGNA (assets/campaign.bin, segmento 6)\n" +
                " - Ordine dei livelli, spazio (8 KB). Con lo stesso numero di livelli si aggiorna anche\n" +
                "   dist/manor.rom; altrimenti cp_n in src/campaign.asm e si ricompila (sh src/build.sh).\n\n" +
                "GIOCO\n" +
                " - Compila (F7): sjasmplus come src/build.sh, poi copia src/editor.rom in dist/manor.rom.\n" +
                " - Compila e avvia in openMSX (F5): come sopra, poi avvia il gioco come dist/run_game.bat.\n\n" +
                "ATTENZIONE: python tools/make_levels.py rigenera tall_1..4.lvl, 01..07.lvl e campaign.bin\n" +
                "dai sorgenti Python e sovrascrive le modifiche fatte qui a quei file.",
                "Guida rapida");
        }
    }
}
