using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    /// <summary>Pannello di scorrimento della mappa che impedisce lo scatto a (0,0) quando MapView riceve il focus.</summary>
    class MapScrollPanel : Panel
    {
        public MapScrollPanel()
        {
            DoubleBuffered = true;
            SetStyle(ControlStyles.ResizeRedraw, true);
        }

        protected override Point ScrollToControl(Control activeControl)
        {
            return DisplayRectangle.Location;
        }
    }

    /// <summary>Scheda "Livelli": elenco dei file assets/levels/*.lvl, mappa, foglio dei tile, proprieta' di livello e nemici.</summary>
    public class MapTab : TabPage
    {
        Project _p;
        readonly ToolStripComboBox _levels = new ToolStripComboBox { DropDownStyle = ComboBoxStyle.DropDownList, AutoSize = false, Width = 340 };
        readonly MapView _view = new MapView();
        /// <summary>Numeri dei tile sulla mappa (Ctrl sinistro tenuto premuto).</summary>
        public bool ShowIds { set { _view.ShowIds = value; } }
        readonly MapScrollPanel _scroll = new MapScrollPanel { Dock = DockStyle.Fill, AutoScroll = true, BackColor = Color.FromArgb(40, 40, 40) };
        readonly TilePalette _palette = new TilePalette();
        readonly PropertyGrid _grid = new PropertyGrid { Dock = DockStyle.Fill, ToolbarVisible = false, HelpVisible = true, PropertySort = PropertySort.Categorized };
        readonly Label _status = new Label { Dock = DockStyle.Bottom, Height = 22, Padding = new Padding(4, 4, 0, 0), BackColor = SystemColors.ControlLight };
        readonly Label _brushInfo = new Label { AutoSize = true, Padding = new Padding(0, 4, 0, 4) };
        readonly Dictionary<MapTool, ToolStripButton> _toolButtons = new Dictionary<MapTool, ToolStripButton>();
        readonly ComboBox _newType = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Width = 100 };
        readonly ComboBox _newSprite = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Width = 100 };
        readonly ComboBox _newAi = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Width = 110 };
        readonly NumericUpDown _newRange = new NumericUpDown { Minimum = 0, Maximum = 15, Value = 0, Width = 45, Margin = new Padding(0, 4, 3, 0) };
        readonly NumericUpDown _newDetect = new NumericUpDown { Minimum = 1, Maximum = 15, Value = 6, Width = 45, Margin = new Padding(0, 4, 3, 0) };
        bool _loadingBar;      // la barra dei nemici si sta riempiendo coi valori del nemico selezionato
        ToolStripButton _undoB, _redoB, _route, _copyB, _cutB, _pasteB;
        ToolStripSeparator _clipSep;
        CheckDialog _check;

        public event EventHandler Changed;

        public MapTab()
        {
            Text = "Livelli";
            var ts = new ToolStrip { GripStyle = ToolStripGripStyle.Hidden };
            ts.Items.Add(new ToolStripLabel("Livello:"));
            ts.Items.Add(_levels);
            _levels.SelectedIndexChanged += (s, e) => ShowLevel(_levels.SelectedItem as Item);
            ts.Items.Add(Btn("Nuovo...", NewLevel));
            ts.Items.Add(Btn("Duplica...", Duplicate));
            ts.Items.Add(Btn("Elimina...", Delete));
            ts.Items.Add(Btn("Importa .lvl...", Import));
            ts.Items.Add(new ToolStripSeparator());
            ts.Items.Add(Btn("Salva livello", SaveCurrent));
            _undoB = Btn("Annulla", () => { _view.Undo(); AfterEdit(); });
            _redoB = Btn("Ripeti", () => { _view.Redo(); AfterEdit(); });
            ts.Items.Add(_undoB); ts.Items.Add(_redoB);
            ts.Items.Add(new ToolStripSeparator());
            ts.Items.Add(Btn("Verifica...", ShowCheck));
            ts.Items.Add(Btn("Prova livello", () => Test(-1, -1)));
            ts.Items.Add(Btn("Prova da qui...", PickTestStart));
            ts.Items.Add(Btn("PNG...", ExportPng));
            var ts2 = new ToolStrip { GripStyle = ToolStripGripStyle.Hidden };
            ts2.Items.Add(new ToolStripLabel("Strumento:"));
            foreach (var t in new[] { MapTool.Pencil, MapTool.Rect, MapTool.Fill, MapTool.Picker, MapTool.Eraser, MapTool.Select, MapTool.Enemies, MapTool.Start, MapTool.Bonus })
            {
                var tool = t;
                var b = new ToolStripButton(ToolName(t)) { CheckOnClick = false };
                b.Click += (s, e) => SetTool(tool);
                _toolButtons[t] = b;
                ts2.Items.Add(b);
            }
            // con lo strumento Selezione compaiono Copia, Taglia e Incolla
            _clipSep = new ToolStripSeparator { Visible = false };
            _copyB = Btn("Copia", () => { _view.CopySelection(); UpdateClipButtons(); });
            _cutB = Btn("Taglia", () => _view.CutSelection());
            _pasteB = Btn("Incolla", Paste);
            _copyB.ToolTipText = "Copia le celle selezionate, con i loro nemici (Ctrl+C)";
            _cutB.ToolTipText = "Copia le celle selezionate e le svuota (Ctrl+X)";
            _pasteB.ToolTipText = "Il blocco copiato segue il mouse: clic = lo posa, destro o Esc = annulla (Ctrl+V)";
            ts2.Items.Add(_clipSep);
            foreach (var b in new[] { _copyB, _cutB, _pasteB }) { b.Visible = false; ts2.Items.Add(b); }
            ts2.Items.Add(new ToolStripSeparator());
            ts2.Items.Add(Btn("Zoom -", () => _view.Zoom--));
            ts2.Items.Add(Btn("Zoom +", () => _view.Zoom++));
            ts2.Items.Add(new ToolStripSeparator());
            ts2.Items.Add(new ToolStripLabel("Mostra:"));
            ts2.Items.Add(Toggle("Griglia", true, v => _view.ShowGrid = v));
            ts2.Items.Add(Toggle("Classi", false, v => _view.ShowClasses = v));
            ts2.Items.Add(Toggle("Sprite", true, v => _view.ShowSprites = v));
            ts2.Items.Add(Toggle("Schermate", true, v => _view.ShowScreens = v));
            var plat = Toggle("Piattaforme", true, v => { _view.ShowPlatforms = v; _view.Invalidate(); });
            plat.ToolTipText = "Percorso delle piattaforme mobili, calcolato come nel gioco: fino al primo tile non vuoto (H: max 12 caselle, V: max 6 righe)";
            ts2.Items.Add(plat);
            var bonus = Toggle("Bonus", true, v => { _view.ShowBonus = v; _view.Invalidate(); });
            _showBonus = bonus;
            bonus.ToolTipText = "Dove compare la moneta bonus (+100) quando si raccolgono tutte le monete: nella cella della prima moneta (COIN) che il motore trova.\r\n" +
                                "Livelli alti: la piu' in alto (a parita' di riga, la piu' a sinistra). Livelli normali: prima si guardano le colonne 0-62, poi le 63-126.\r\n" +
                                "Per sceglierla a mano: strumento Posiziona bonus (clic = posiziona, destro = torna automatica).";
            ts2.Items.Add(bonus);
            _route = Toggle("Percorso", false, v => { _view.ShowRoute = v; if (v) UpdateRoute(); });
            ts2.Items.Add(_route);

            _scroll.Controls.Add(_view);

            // pannello di destra
            var right = new Panel { Dock = DockStyle.Right, Width = _palette.Width + 24 };
            var top = new FlowLayoutPanel { Dock = DockStyle.Top, FlowDirection = FlowDirection.TopDown, AutoSize = true, WrapContents = false, Padding = new Padding(6) };
            top.Controls.Add(new Label { Text = "Tile (clic = uno, trascina = blocco):", AutoSize = true });
            top.Controls.Add(_palette);
            top.Controls.Add(_brushInfo);
            var blocks = new FlowLayoutPanel { AutoSize = true, WrapContents = true, MaximumSize = new Size(_palette.Width, 0) };
            blocks.Controls.Add(new Label { Text = "Blocchi:", AutoSize = true, Margin = new Padding(0, 6, 4, 0) });
            top.Controls.Add(blocks);
            var nw = new FlowLayoutPanel { AutoSize = true, WrapContents = true, MaximumSize = new Size(_palette.Width, 0) };
            nw.Controls.Add(new Label { Text = "Nemico (nuovo o selezionato):", AutoSize = true, Margin = new Padding(0, 6, 4, 0) });
            nw.Controls.Add(_newType); nw.Controls.Add(_newSprite); nw.Controls.Add(_newAi);
            nw.Controls.Add(new Label { Text = "Raggio:", AutoSize = true, Margin = new Padding(6, 6, 2, 0) });
            nw.Controls.Add(_newRange);
            nw.Controls.Add(new Label { Text = "Rilevamento:", AutoSize = true, Margin = new Padding(6, 6, 2, 0) });
            nw.Controls.Add(_newDetect);
            new ToolTip().SetToolTip(_newDetect, "Distanza a cui il nemico si accorge dell'eroe, 1-15 tile (cerchio giallo sul nemico selezionato).");
            new ToolTip().SetToolTip(_newRange, "Escursione del nemico, 0-15 tile (0 = illimitata; pipistrello: 6 tile). " +
                                                "Vale per il nemico selezionato e per i prossimi.");
            top.Controls.Add(nw);
            _newType.Items.AddRange(new object[] { TipoNemico.Goblin, TipoNemico.Pipistrello });
            foreach (var v in Enum.GetValues(typeof(SpriteNemico))) _newSprite.Items.Add(v);
            foreach (var v in Enum.GetValues(typeof(Comportamento))) _newAi.Items.Add(v);
            _newType.SelectedIndex = 0; _newSprite.SelectedIndex = 1; _newAi.SelectedIndex = 0;
            _newType.SelectedIndexChanged += (s, e) =>
            {
                _view.NewEnemyIsBat = _newType.SelectedIndex == 1;
                if (_loadingBar || _view.Selected == null) return;
                _view.PushUndo();
                _view.SelectedTypeChanged(_view.NewEnemyIsBat);
                _grid.Refresh();
            };
            _newSprite.SelectedIndexChanged += (s, e) => BarChanged(r => r.Sprite = _newSprite.SelectedIndex);
            _newAi.SelectedIndexChanged += (s, e) => BarChanged(r => r.Ai = _newAi.SelectedIndex);
            _newRange.ValueChanged += (s, e) => BarChanged(r => r.Range = (int)_newRange.Value);
            _newDetect.ValueChanged += (s, e) => BarChanged(r => r.Detect = (int)_newDetect.Value);
            _view.NewEnemy.Sprite = 1;
            right.Controls.Add(_grid);
            right.Controls.Add(top);
            _blocks = blocks;

            Controls.Add(_scroll);
            Controls.Add(right);
            Controls.Add(_status);
            Controls.Add(ts2);
            Controls.Add(ts);

            _palette.BrushChosen += (s, b) => { _view.Brush = b; if (_view.Tool != MapTool.Rect && _view.Tool != MapTool.Fill) SetTool(MapTool.Pencil); ShowBrush(); };
            _view.TilePicked += (s, t) => { _palette.Select(t); ShowBrush(); };
            _view.HoverCell += (s, c) => ShowHover(c);
            _view.Edited += (s, e) => AfterEdit();
            _view.SelectionChanged += (s, e) => ShowProps();
            _view.EnemyToolRequested += (s, e) => SetTool(MapTool.Enemies);
            _view.CellPicked += (s, c) => Test(c.X, c.Y);
            _view.ClipStateChanged += (s, e) => UpdateClipButtons();
            _view.PasteRequested += (s, e) => Paste();
            SetTool(MapTool.Pencil);
        }

        readonly FlowLayoutPanel _blocks;
        ToolStripButton _showBonus;

        static string ToolName(MapTool t)
        {
            switch (t)
            {
                case MapTool.Pencil: return "Matita";
                case MapTool.Rect: return "Rettangolo";
                case MapTool.Fill: return "Riempi";
                case MapTool.Picker: return "Contagocce";
                case MapTool.Eraser: return "Gomma";
                case MapTool.Select: return "Selezione";
                case MapTool.Enemies: return "Nemici";
                case MapTool.Bonus: return "Posiziona bonus";
                default: return "Partenza";
            }
        }

        static ToolStripButton Btn(string text, Action a)
        {
            var b = new ToolStripButton(text);
            b.Click += (s, e) => a();
            return b;
        }

        static ToolStripButton Toggle(string text, bool on, Action<bool> a)
        {
            var b = new ToolStripButton(text) { CheckOnClick = true, Checked = on };
            b.CheckedChanged += (s, e) => a(b.Checked);
            return b;
        }

        class Item
        {
            public Level Level; public Project P;
            public override string ToString()
            {
                int ci = P.Campaign == null ? -1 : P.Campaign.Entries.FindIndex(e => e.Level == Level);
                return Level.Name + (Level.Dirty ? " *" : "") + "  -  " + Level.Title + (Level.Tall ? "  [alto]" : "") + (ci >= 0 ? "  [campagna " + (ci + 1) + "]" : "");
            }
        }

        public Level Current { get { var i = _levels.SelectedItem as Item; return i == null ? null : i.Level; } }

        public void SetProject(Project p)
        {
            _p = p;
            _palette.SetTiles(p.Tiles);
            _view.Brush = new[,] { { 1 } };
            _palette.Select(1);
            BuildBlocks();
            RefreshList(p.Levels.FirstOrDefault(l => l.Tall) ?? p.Levels.FirstOrDefault());
            ShowBrush();
        }

        void BuildBlocks()
        {
            while (_blocks.Controls.Count > 1) _blocks.Controls.RemoveAt(1);
            var T = _p.Tiles.T;
            Func<string, int> t = k => T.ContainsKey(k) ? T[k] : 0;
            var list = new List<KeyValuePair<string, int[,]>>
            {
                new KeyValuePair<string, int[,]>("Portale (partenza)", new[,] { { t("PORTT") }, { t("PORTB") } }),
                new KeyValuePair<string, int[,]>("Porta (uscita)", new[,] { { t("DOORT") }, { t("DOORB") } }),
                new KeyValuePair<string, int[,]>("Trave", new[,] { { t("M54"), t("M55"), t("M56") } }),
                new KeyValuePair<string, int[,]>("Lava", new[,] { { t("LAVAT") }, { t("LAVA") } }),
                new KeyValuePair<string, int[,]>("Acqua", new[,] { { t("WATERT") }, { t("WATER") } }),
                new KeyValuePair<string, int[,]>("Albero", new[,] { { t("LEAVES") }, { t("TRUNK") } }),
            };
            foreach (var kv in list)
            {
                var b = new Button { Text = kv.Key, AutoSize = true, Height = 24 };
                var brush = kv.Value;
                b.Click += (s, e) => { _view.Brush = brush; _palette.ClearSelection(); SetTool(MapTool.Pencil); ShowBrush(); };
                _blocks.Controls.Add(b);
            }
        }

        void RefreshList(Level select)
        {
            _levels.Items.Clear();
            foreach (var l in _p.Levels) _levels.Items.Add(new Item { Level = l, P = _p });
            int i = select == null ? -1 : _p.Levels.IndexOf(select);
            if (i < 0 && _levels.Items.Count > 0) i = 0;
            if (i >= 0) _levels.SelectedIndex = i; else ShowLevel(null);
        }

        void RefreshNames()
        {
            for (int i = 0; i < _levels.Items.Count; i++) _levels.Items[i] = _levels.Items[i];   // aggiorna il testo (asterisco)
        }

        Level _shown;
        void ShowLevel(Item it)
        {
            var l = it == null ? null : it.Level;
            if (l == _shown) return;
            _shown = l;
            if (_check != null && !_check.IsDisposed) _check.Close();
            _view.SetLevel(_p, l);
            _scroll.AutoScrollPosition = new Point(0, l != null && l.Tall ? l.H * 16 * _view.Zoom : 0);   // i livelli alti partono in basso
            ShowProps();
            UpdateButtons();
            if (_view.ShowRoute) UpdateRoute();
        }

        void SetTool(MapTool t)
        {
            _view.Tool = t;
            foreach (var kv in _toolButtons) kv.Value.Checked = kv.Key == t;
            if (t != MapTool.Enemies && _view.Selected != null) { _view.Selected = null; ShowProps(); _view.Invalidate(); }
            if (t != MapTool.Select) _view.ClearSelection();
            bool sel = t == MapTool.Select;
            _clipSep.Visible = _copyB.Visible = _cutB.Visible = _pasteB.Visible = sel;
            if (t == MapTool.Bonus && !_showBonus.Checked) _showBonus.Checked = true;   // lo strumento senza il segno non si vedrebbe
            if (t == MapTool.Bonus) _status.Text = "Moneta bonus: clic = compare in questa cella quando si raccolgono tutte le monete; destro = automatica (la prima moneta)";
            if (sel) _status.Text = "Selezione: trascina sulla mappa per scegliere un blocco, poi Copia / Taglia / Incolla (Ctrl+C / X / V, Canc = svuota)";
            UpdateClipButtons();
        }

        void Paste()
        {
            if (MapView.Clip == null || _view.Level == null) return;
            if (_view.Tool != MapTool.Select) SetTool(MapTool.Select);
            _view.BeginPaste();
            _status.Text = "Incolla: blocco di " + MapView.Clip.W + " x " + MapView.Clip.H + " - clic = posa (angolo in alto a sinistra), destro o Esc = annulla";
        }

        void UpdateClipButtons()
        {
            if (_copyB == null) return;
            _copyB.Enabled = _cutB.Enabled = _view.HasSelection && !_view.Pasting;
            _pasteB.Enabled = MapView.Clip != null && _view.Level != null;
            _pasteB.Checked = _view.Pasting;
        }

        void ShowBrush()
        {
            var b = _view.Brush;
            if (b.Length == 1) { var i = _p.Tiles.Info[b[0, 0]]; _brushInfo.Text = "Pennello: " + i.Id + " " + i.Name + "  (" + i.Class + ")"; }
            else _brushInfo.Text = "Pennello: blocco " + b.GetLength(1) + " x " + b.GetLength(0);
        }

        void ShowHover(Point c)
        {
            var l = _view.Level;
            if (l == null) return;
            int t = l[c.X, c.Y];
            var i = _p.Tiles.Info[t < TileSet.MaxIds ? t : 0];
            var e = l.EnemyAt(c.X, c.Y);
            _status.Text = string.Format("colonna {0}, riga {1}   (px {2}, {3})   tile {4} {5} - {6}{7}", c.X, c.Y, c.X * 16, c.Y * 16, t, i.Name, i.Class,
                e != null ? "   nemico: " + (Comportamento)Math.Min(7, e.Ai) + ", vita " + e.Hp : "");
        }

        void ShowProps()
        {
            var l = _view.Level;
            if (l == null) { _grid.SelectedObject = null; return; }
            var e = _view.Selected;
            if (e != null)
            {
                LoadBar(l, e);
                _grid.SelectedObject = new EnemyProps(e, () => l[e.Col, e.Row] == _p.Tiles.Bat, bat => _view.SelectedTypeChanged(bat),
                                                      () => _view.PushUndo(), () => { l.Dirty = true; LoadBar(l, e); _view.Invalidate(); AfterEdit(); });
            }
            else
                _grid.SelectedObject = new LevelProps(l, () => _view.PushUndo(), () => { _view.Invalidate(); AfterEdit(); },
                                                      (c, r) => { _view.SetStart(c, r); });
        }

        /// <summary>La barra mostra i valori del nemico selezionato, che valgono anche per i prossimi nemici.</summary>
        void LoadBar(Level l, EnemyRec e)
        {
            _loadingBar = true;
            try
            {
                _view.NewEnemy = e.Clone();
                _newSprite.SelectedIndex = Math.Min(3, e.Sprite);
                _newAi.SelectedIndex = Math.Min(7, e.Ai);
                _newRange.Value = Math.Max(0, Math.Min(15, e.Range));
                _newDetect.Value = Math.Max(1, Math.Min(15, e.Detect));
                _newType.SelectedIndex = l[e.Col, e.Row] == _p.Tiles.Bat ? 1 : 0;
            }
            finally { _loadingBar = false; }
        }

        /// <summary>Un valore della barra e' cambiato: vale per i nemici nuovi e per quello selezionato.</summary>
        void BarChanged(Action<EnemyRec> set)
        {
            if (_loadingBar) return;
            set(_view.NewEnemy);
            var e = _view.Selected;
            if (e == null) return;
            _view.PushUndo();
            set(e);
            _view.Level.Dirty = true;
            _grid.Refresh();
            _view.Invalidate();
            AfterEdit();
        }

        void AfterEdit()
        {
            UpdateButtons();
            RefreshNames();
            if (_view.ShowRoute) UpdateRoute();
            if (Changed != null) Changed(this, EventArgs.Empty);
        }

        void UpdateButtons()
        {
            _undoB.Enabled = _view.CanUndo;
            _redoB.Enabled = _view.CanRedo;
        }

        void UpdateRoute()
        {
            var l = _view.Level;
            if (l == null) return;
            List<Step> route;
            LevelCheck.Run(l, _p.Tiles, out route);
            _view.Route = route;
            _view.Invalidate();
            _route.ToolTipText = route == null ? "Nessun percorso partenza -> uscita" : route.Count + " passi del percorso (bot)";
        }

        // ------------------------------------------------------------------ file
        void NewLevel()
        {
            using (var d = new NewLevelDialog(_p))
            {
                if (d.ShowDialog(this) != DialogResult.OK) return;
                _p.Levels.Add(d.Result);
                _p.SaveLevel(d.Result);
                RefreshList(d.Result);
                Raise();
            }
        }

        void Duplicate()
        {
            var l = Current;
            if (l == null) return;
            string n = Microsoft.VisualBasic.Interaction.InputBox("Nome del nuovo file (assets/levels/<nome>.lvl):", "Duplica livello", _p.NextFreeName(l.Name + "_"));
            if (n.Length == 0) return;
            if (!Project.ValidFileName(n)) { MessageBox.Show(this, "Nome non valido.", "Duplica"); return; }
            string path = Path.Combine(_p.LevelsDir, n + ".lvl");
            if (File.Exists(path)) { MessageBox.Show(this, "Il file esiste gia'.", "Duplica"); return; }
            var c = l.Clone();
            c.FilePath = path;
            _p.Levels.Add(c);
            _p.SaveLevel(c);
            RefreshList(c);
            Raise();
        }

        void Delete()
        {
            var l = Current;
            if (l == null) return;
            if (_p.Campaign.Entries.Any(e => e.Level == l))
            {
                MessageBox.Show(this, "Il livello e' nella campagna: toglilo prima dalla scheda Campagna.", "Elimina", MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }
            if (MessageBox.Show(this, "Spostare " + Path.GetFileName(l.FilePath) + " (e la sua anteprima .png) nel Cestino?", "Elimina", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return;
            try
            {
                foreach (var f in new[] { l.FilePath, Path.ChangeExtension(l.FilePath, ".png") })
                    if (File.Exists(f))
                        Microsoft.VisualBasic.FileIO.FileSystem.DeleteFile(f, Microsoft.VisualBasic.FileIO.UIOption.OnlyErrorDialogs, Microsoft.VisualBasic.FileIO.RecycleOption.SendToRecycleBin);
                _p.Levels.Remove(l);
                _shown = null;
                RefreshList(null);
                Raise();
            }
            catch (Exception ex) { MessageBox.Show(this, ex.Message, "Elimina", MessageBoxButtons.OK, MessageBoxIcon.Error); }
        }

        void Import()
        {
            using (var d = new OpenFileDialog { Filter = "Livelli (*.lvl)|*.lvl|Tutti i file|*.*", Title = "Importa un livello v1" })
            {
                if (d.ShowDialog(this) != DialogResult.OK) return;
                try
                {
                    var l = Level.Decode(File.ReadAllBytes(d.FileName));
                    string n = Path.GetFileNameWithoutExtension(d.FileName);
                    if (!Project.ValidFileName(n) || File.Exists(Path.Combine(_p.LevelsDir, n + ".lvl"))) n = _p.NextFreeName("importato");
                    l.FilePath = Path.Combine(_p.LevelsDir, n + ".lvl");
                    _p.Levels.Add(l);
                    _p.SaveLevel(l);
                    RefreshList(l);
                    Raise();
                }
                catch (Exception ex) { MessageBox.Show(this, "File non valido: " + ex.Message, "Importa", MessageBoxButtons.OK, MessageBoxIcon.Error); }
            }
        }

        public void SaveCurrent()
        {
            var l = Current;
            if (l == null) return;
            try { _p.SaveLevel(l); RefreshNames(); _status.Text = "Salvato " + l.FilePath + (_p.Campaign.Dirty ? "  (la campagna e' cambiata: salvala nella scheda Campagna)" : ""); Raise(); }
            catch (Exception ex) { MessageBox.Show(this, ex.Message, "Salva", MessageBoxButtons.OK, MessageBoxIcon.Error); }
        }

        public void AfterExternalSave() { RefreshNames(); }

        void Raise() { if (Changed != null) Changed(this, EventArgs.Empty); }

        void ExportPng()
        {
            var l = Current;
            if (l == null) return;
            using (var d = new SaveFileDialog { Filter = "PNG|*.png", FileName = l.Name + "_mappa.png" })
            {
                if (d.ShowDialog(this) != DialogResult.OK) return;
                using (var b = _p.RenderLevel(l, Math.Max(16, l.UsedWidth()), 1, _view.ShowSprites)) b.Save(d.FileName, System.Drawing.Imaging.ImageFormat.Png);
            }
        }

        // ------------------------------------------------------------------ verifica e prova
        void ShowCheck()
        {
            var l = Current;
            if (l == null) return;
            if (_check != null && !_check.IsDisposed) { _check.Rerun(); _check.Activate(); return; }
            _check = new CheckDialog(() => LevelCheck.Run(Current, _p.Tiles), () => Current.Name);
            _check.GoTo += (s, i) => { if (i.Col >= 0) _view.ScrollIntoView(i.Col, i.Row); };
            _check.Show(FindForm());
        }

        void PickTestStart()
        {
            if (Current == null) return;
            _view.PickingStart = true;
            _view.Cursor = Cursors.Cross;
            _view.Focus();
            _status.Text = "Prova da qui: clic sulla cella di partenza (destro o Esc = annulla)";
        }

        void Test(int col, int row)
        {
            var l = Current;
            if (l == null) return;
            var issues = LevelCheck.Run(l, _p.Tiles);
            var errs = issues.Where(i => i.Level == Severity.Errore).ToList();
            if (errs.Count > 0 && MessageBox.Show(this, "La verifica trova " + errs.Count + " errori:\n\n" + string.Join("\n", errs.Take(8).Select(i => i.ToString())) +
                    "\n\nProvare comunque?", "Prova livello", MessageBoxButtons.YesNo, MessageBoxIcon.Warning) != DialogResult.Yes) return;
            try
            {
                string baseRom = TestRun.BuildRom(_p, l, col, row);
                string exe = TestRun.FindOpenMsx();
                if (exe == null)
                {
                    using (var d = new OpenFileDialog { Filter = "openmsx.exe|openmsx.exe|Programmi|*.exe", Title = "Dov'e' openMSX?" })
                    {
                        if (d.ShowDialog(this) != DialogResult.OK) return;
                        exe = d.FileName;
                        Project.SetSetting("openmsx", exe);
                    }
                }
                TestRun.Launch(exe);
                _status.Text = "Prova: " + TestRun.RomPath + " (da " + Path.GetFileName(baseRom) + ", macchina " + TestRun.Machine + "); il livello parte da solo dopo l'avvio del menu.";
            }
            catch (Exception ex) { MessageBox.Show(this, ex.Message, "Prova livello", MessageBoxButtons.OK, MessageBoxIcon.Error); }
        }

        // ------------------------------------------------------------------ per --snapshot
        public void SelectForSnapshot(int index, bool enemy)
        {
            if (index < _levels.Items.Count) _levels.SelectedIndex = index;
            if (enemy && Current != null && Current.Ents.Count > 0)
            {
                SetTool(MapTool.Enemies);
                _view.Selected = Current.Ents[0];
                ShowProps();
                _view.ScrollIntoView(_view.Selected.Col, _view.Selected.Row);
                _view.Mark = new Point(-1, -1);
            }
        }
    }
}
