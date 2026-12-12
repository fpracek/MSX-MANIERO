using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Linq;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    /// <summary>
    /// Scheda "Font": i tre font del gioco (testo, arcade della schermata iniziale, HUD). Si sceglie un glifo nella griglia
    /// (o premendo il suo tasto) e lo si ridisegna a destra; sotto la griglia un testo di prova scritto con il font.
    /// "Salva tutto" (Ctrl+S) scrive src/*font.inc, assets/font_edits.json e aggiorna le ROM compilate (FontSet.Save).
    /// </summary>
    public class FontsTab : TabPage
    {
        // rampe di arcdraw.asm (pa_ramps) e schemi dell'HUD (hud.asm, hs_sch: righe 0-3, righe 4-7)
        static readonly string[] RampNames = { "FIRE", "ICE", "CHROME", "PINK" };
        static readonly int[][] Ramps = { new[] { 11, 11, 7, 7, 7, 7, 12, 12 }, new[] { 15, 15, 14, 14, 14, 14, 13, 13 },
                                          new[] { 15, 15, 15, 15, 10, 10, 10, 10 }, new[] { 15, 9, 9, 9, 9, 8, 8, 8 } };
        static readonly int[][] Schemes = { new[] { 15, 15 }, new[] { 11, 7 }, new[] { 9, 12 }, new[] { 14, 13 } };
        static readonly Dictionary<string, string> Samples = new Dictionary<string, string>
        {
            { "textfont", "THE MANOR  1UP 0123456789\r\nABCDEFGHIJKLMNOPQRSTUVWXYZ\r\nabcdefghijklmnopqrstuvwxyz\r\nLevel cleared! !\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~" },
            { "arcfont", "THE MANOR\r\nPUSH SPACE KEY\r\n} 2026 NICOLA BROGELLI\r\n0123456789 {{{" },
            { "hudfont", "SCORE 001200  LEVEL 3\r\nABCDEFGHIJKLMNOPQRSTUVWXYZ\r\n0123456789 !?.,:-\r\nHI 009500  X3" },
        };

        Project _p;
        GameFont _f;
        int _g = -1;
        byte[] _px;
        readonly Stack<byte[]> _undo = new Stack<byte[]>(), _redo = new Stack<byte[]>();
        readonly ToolStripComboBox _font = new ToolStripComboBox { DropDownStyle = ComboBoxStyle.DropDownList, AutoSize = false, Width = 300 };
        readonly ToolStripComboBox _ramp = new ToolStripComboBox { DropDownStyle = ComboBoxStyle.DropDownList, AutoSize = false, Width = 90, ToolTipText = "Rampa di colori (arcdraw.asm, pa_ramps): un colore per riga del glifo" };
        readonly ToolStripComboBox _scheme = new ToolStripComboBox { DropDownStyle = ComboBoxStyle.DropDownList, AutoSize = false, Width = 90, ToolTipText = "Schema dell'HUD (hud.asm, hs_sch): il colore 15 delle lettere diventa questo" };
        readonly ToolStripLabel _rampLbl = new ToolStripLabel("Rampa:"), _schemeLbl = new ToolStripLabel("Schema HUD:");
        readonly CheckBox _syncChk = new CheckBox { Text = "Maiuscola = minuscola", Checked = true, BackColor = Color.Transparent };
        readonly ToolStripControlHost _sync;
        readonly GlyphGrid _grid = new GlyphGrid();
        readonly GlyphCanvas _canvas = new GlyphCanvas();
        readonly PaletteStrip _pal = new PaletteStrip();
        readonly TextBox _sample = new TextBox { Multiline = true, Dock = DockStyle.Top, Height = 70, ScrollBars = ScrollBars.Vertical, Font = new Font(FontFamily.GenericMonospace, 9f) };
        readonly TextPreview _prev = new TextPreview { Dock = DockStyle.Fill };
        readonly Label _title = new Label { AutoSize = false, Height = 22, Dock = DockStyle.Top, Font = new Font(SystemFonts.DefaultFont, FontStyle.Bold) };
        readonly Label _hint = new Label { AutoSize = false, Height = 20, Dock = DockStyle.Bottom };
        readonly Label _help = new Label { Size = new Size(330, 260) };
        readonly Dictionary<PixTool, ToolStripButton> _toolBtn = new Dictionary<PixTool, ToolStripButton>();
        readonly Dictionary<string, string> _texts = new Dictionary<string, string>(Samples);
        ToolStripButton _bUndo, _bRedo, _bOrig, _bInvert;
        const string ClipFormat = "IlManiero.Creator.GlyphPixels";

        /// <summary>Un glifo e' cambiato (titolo della finestra da aggiornare).</summary>
        public event EventHandler Changed;

        public FontsTab()
        {
            Text = "Font";
            _sync = new ToolStripControlHost(_syncChk) { ToolTipText = "Nel font arcade le minuscole sono copie delle maiuscole: ridisegnando una lettera cambia anche l'altra" };

            var top = new ToolStrip { GripStyle = ToolStripGripStyle.Hidden, Dock = DockStyle.Top };
            top.Items.Add(new ToolStripLabel("Font:"));
            top.Items.Add(_font);
            top.Items.Add(new ToolStripSeparator());
            top.Items.Add(_rampLbl); top.Items.Add(_ramp);
            top.Items.Add(_schemeLbl); top.Items.Add(_scheme);
            top.Items.Add(_sync);
            foreach (var r in RampNames) _ramp.Items.Add(r);
            for (int i = 0; i < Schemes.Length; i++) _scheme.Items.Add(i == 0 ? "bianco" : Schemes[i][0] + " / " + Schemes[i][1]);
            _ramp.SelectedIndex = 0; _scheme.SelectedIndex = 0;
            _font.SelectedIndexChanged += (s, e) => ChooseFont();
            _ramp.SelectedIndexChanged += (s, e) => Repaint();
            _scheme.SelectedIndexChanged += (s, e) => Repaint();

            // --- sinistra: griglia dei glifi e testo di prova
            _grid.Selected += (s, g) => Open(g);
            _grid.KeyPress += (s, e) => { if (_f != null) { int g = _f.GlyphFor(e.KeyChar); if (g >= 0) { Open(g); e.Handled = true; } } };
            _sample.TextChanged += (s, e) => { if (_f != null) _texts[_f.Key] = _sample.Text; _prev.Text = _sample.Text; _prev.Invalidate(); };
            var gridBox = new Panel { Dock = DockStyle.Top, Height = 280, AutoScroll = true };
            _grid.Location = new Point(4, 4);
            gridBox.Controls.Add(_grid);
            var left = new Panel { Dock = DockStyle.Fill };
            left.Controls.Add(_prev);
            left.Controls.Add(_sample);
            left.Controls.Add(new Label { Dock = DockStyle.Top, Height = 20, Text = "Testo di prova (scritto con il font, come nel gioco):", Padding = new Padding(4, 4, 0, 0) });
            left.Controls.Add(gridBox);

            // --- destra: editor del glifo
            var tools = new ToolStrip { GripStyle = ToolStripGripStyle.Hidden, Dock = DockStyle.Top };
            foreach (PixTool t in Enum.GetValues(typeof(PixTool)))
            {
                var tt = t;
                var b = new ToolStripButton(t.ToString());
                b.Click += (s, e) => SetTool(tt);
                _toolBtn[t] = b;
                tools.Items.Add(b);
            }
            tools.Items.Add(new ToolStripSeparator());
            _bUndo = Btn(tools, "Annulla", "Annulla (Ctrl+Z)", Undo);
            _bRedo = Btn(tools, "Ripeti", "Ripeti (Ctrl+Y)", Redo);
            var ops = new ToolStrip { GripStyle = ToolStripGripStyle.Hidden, Dock = DockStyle.Top };
            Btn(ops, "Specchia ↔", "Specchia in orizzontale", () => Transform((x, y) => new Point(7 - x, y)));
            Btn(ops, "Specchia ↕", "Specchia in verticale", () => Transform((x, y) => new Point(x, 7 - y)));
            ops.Items.Add(new ToolStripSeparator());
            Btn(ops, "←", "Sposta di un pixel a sinistra (il bordo rientra dall'altra parte)", () => Transform((x, y) => new Point((x + 1) & 7, y)));
            Btn(ops, "→", "Sposta di un pixel a destra", () => Transform((x, y) => new Point((x + 7) & 7, y)));
            Btn(ops, "↑", "Sposta di un pixel in alto", () => Transform((x, y) => new Point(x, (y + 1) & 7)));
            Btn(ops, "↓", "Sposta di un pixel in basso", () => Transform((x, y) => new Point(x, (y + 7) & 7)));
            ops.Items.Add(new ToolStripSeparator());
            _bInvert = Btn(ops, "Inverti", "Scambia pixel accesi e spenti", () => { Push(); for (int i = 0; i < 64; i++) _px[i] ^= 1; Commit(); });
            Btn(ops, "Svuota", "Spegne tutti i pixel (HUD: colore secondario)", () => { Push(); for (int i = 0; i < 64; i++) _px[i] = (byte)(_f.Color ? _pal.Secondary : 0); Commit(); });
            _bOrig = Btn(ops, "Originale", "Ripristina il glifo com'era prima delle modifiche del Creator", Original);
            ops.Items.Add(new ToolStripSeparator());
            Btn(ops, "Copia", "Copia il glifo (Ctrl+C); negli appunti c'e' anche l'immagine 8x8", CopyGlyph);
            Btn(ops, "Incolla", "Incolla un glifo copiato o un'immagine dagli appunti (Ctrl+V)", PasteGlyph);

            _canvas.Location = new Point(8, 8);
            _canvas.Stroke += (s, e) => Push();
            _canvas.Edited += (s, e) => Commit();
            _canvas.Picked += (s, c) => { if (_f.Color) { if (c.Value) _pal.Primary = c.Key; else _pal.Secondary = c.Key; } };
            _canvas.Hover += (s, p) => _hint.Text = p.X < 0 || _px == null ? HintText() : string.Format("x {0}, y {1}   {2}", p.X, p.Y, _f.Color ? "colore " + _px[p.Y * 8 + p.X] : _px[p.Y * 8 + p.X] != 0 ? "acceso" : "spento");
            _canvas.ColorFor = l => _f == null ? 0 : _f.Color ? (l ? _pal.Primary : _pal.Secondary) : (l ? 1 : 0);
            _canvas.PixColor = (x, y, v) => PixColor(_g, y, v, true);
            _pal.Location = new Point(8, _canvas.Bottom + 10);
            _help.Location = new Point(_canvas.Right + 16, 8);

            var work = new Panel { Dock = DockStyle.Fill, AutoScroll = true };
            work.Controls.Add(_canvas);
            work.Controls.Add(_pal);
            work.Controls.Add(_help);
            var right = new Panel { Dock = DockStyle.Fill };
            right.Controls.Add(work);
            right.Controls.Add(ops);
            right.Controls.Add(tools);
            right.Controls.Add(_title);
            right.Controls.Add(_hint);

            var split = new SplitContainer { Dock = DockStyle.Fill, FixedPanel = FixedPanel.Panel2, Orientation = Orientation.Vertical };
            split.Panel1.Controls.Add(left);
            split.Panel2.Controls.Add(right);
            Controls.Add(split);
            Controls.Add(top);
            Controls.Add(new Label
            {
                Dock = DockStyle.Top, Height = 40, Padding = new Padding(6),
                Text = "Font del gioco: scegli un glifo nella griglia (o premi il suo tasto) e ridisegnalo a destra. Il file e' src/<font>.inc; le modifiche restano anche in\r\n" +
                       "assets/font_edits.json, che tools/gen_textfont.py, gen_arcfont.py e gen_hudfont.py riapplicano. Nella griglia i glifi modificati hanno un punto arancione."
            });
            _grid.Color = (g, y, v) => PixColor(g, y, v, false);
            _prev.Color = (g, y, v) => PixColor(g, y, v, false);
            HandleCreated += (s, e) => BeginInvoke((Action)(() => { try { split.SplitterDistance = Math.Max(300, split.Width - 760); } catch { } }));
            SetTool(PixTool.Matita);
            UpdateButtons();
        }

        ToolStripButton Btn(ToolStrip ts, string text, string tip, Action a)
        {
            var b = new ToolStripButton(text) { ToolTipText = tip };
            b.Click += (s, e) => { if (_px != null) a(); };
            ts.Items.Add(b);
            return b;
        }

        void SetTool(PixTool t)
        {
            _canvas.Tool = t;
            foreach (var kv in _toolBtn) kv.Value.Checked = kv.Key == t;
        }

        string HintText() { return _g < 0 ? "Scegli un glifo nella griglia." : _f.Color ? "8x8 pixel, 16 colori (palette del gioco)" : "8x8 pixel: sinistro = accende, destro = spegne"; }

        Color[] Pal { get { return _p != null ? _p.Tiles.Pal : Enumerable.Range(0, 16).Select(i => Color.FromArgb(i * 17, i * 17, i * 17)).ToArray(); } }

        /// <summary>Colore di un pixel come lo mostra il gioco. raw = per l'editor dell'HUD: gli indici veri, senza lo schema.</summary>
        Color PixColor(int g, int y, byte v, bool raw)
        {
            if (_f == null) return Color.Black;
            var pal = Pal;
            switch (_f.Key)
            {
                case "arcfont": return v != 0 ? pal[Ramps[Math.Max(0, _ramp.SelectedIndex)][y]] : Color.Black;
                case "hudfont":
                    if (!raw && v == 15 && g < 64) return pal[Schemes[Math.Max(0, _scheme.SelectedIndex)][y < 4 ? 0 : 1]];
                    return pal[v & 15];
                default: return v != 0 ? Color.White : Color.Black;
            }
        }

        public void SetProject(Project p)
        {
            _p = p;
            _pal.SetPalette(p.Tiles.Pal);
            _pal.Primary = 15; _pal.Secondary = 1;
            _font.Items.Clear();
            foreach (var f in p.Fonts.Fonts) _font.Items.Add(f.Title + "  -  " + f.Key + ".inc");
            _f = null; _g = -1; _px = null;
            if (_font.Items.Count > 0) _font.SelectedIndex = 0;
            else { _title.Text = "Nessun font: " + string.Join("; ", p.Fonts.Errors); Repaint(); }
            if (p.Fonts.Errors.Count > 0) _hint.Text = "Font: " + string.Join("; ", p.Fonts.Errors);
        }

        void ChooseFont()
        {
            if (_p == null || _font.SelectedIndex < 0) return;
            _f = _p.Fonts.Fonts[_font.SelectedIndex];
            bool arc = _f.Key == "arcfont", hud = _f.Color;
            _rampLbl.Visible = _ramp.Visible = _sync.Visible = arc;
            _schemeLbl.Visible = _scheme.Visible = hud;
            _pal.Visible = hud;
            _bInvert.Enabled = !hud;
            _grid.Font_ = _f;
            _prev.Font_ = _f;
            _sample.Text = _texts.ContainsKey(_f.Key) ? _texts[_f.Key] : "";
            _help.Text = (hud ? "Sinistro = colore primario, destro = secondario (tavolozza sotto: sinistro/destro sceglie il colore).\r\n" +
                                "Nelle lettere il colore 15 diventa quello dello schema dell'HUD; il colore 1 e' il contorno nero. Le icone (ultimi 4 glifi) tengono i loro colori.\r\n"
                              : "Sinistro = accende il pixel, destro = lo spegne.\r\n" +
                                (arc ? "Il colore viene dalla rampa (una tinta per riga): scegli la rampa in alto per vedere le varianti del menu.\r\n" : "Il colore e' quello della stampa (FORCLR).\r\n")) +
                         "Ctrl+clic = contagocce. Ctrl+Z / Ctrl+Y annulla e ripete.\r\nCtrl+C / Ctrl+V copia e incolla un glifo (anche tra font diversi, o un'immagine).\r\n" +
                         "Nella griglia: clic o il tasto del carattere sceglie il glifo.\r\n\r\n" +
                         "'Salva tutto' (Ctrl+S) scrive src/" + _f.Key + ".inc e assets/font_edits.json e aggiorna dist/manor.rom (e le ROM in src/) se contengono il font com'era; " +
                         "altrimenti ricompilare (Gioco > Compila, F7).\r\nGeneratore: " + _f.Generator + " (riapplica font_edits.json).";
            _g = -1; _px = null;
            Open(_f.GlyphFor('A') >= 0 ? _f.GlyphFor('A') : 0);
        }

        void Open(int g)
        {
            if (_f == null || g < 0 || g >= _f.Count) return;
            if (g != _g) { _undo.Clear(); _redo.Clear(); }
            _g = g;
            _px = (byte[])_f.Px[g].Clone();
            _canvas.Px = _px;
            _grid.Sel = g;
            _grid.EnsureVisibleIn();
            _title.Text = string.Format("{0}  -  glifo {1}{2}: {3}", _f.Key, g, _f.Key == "hudfont" && g >= 64 ? "" : " (codice " + (_f.First + g) + ")", _f.GlyphName(g));
            _hint.Text = HintText();
            Repaint();
            UpdateButtons();
        }

        void Repaint() { _canvas.Invalidate(); _grid.Invalidate(); _prev.Invalidate(); }

        void Push() { _undo.Push((byte[])_px.Clone()); _redo.Clear(); }

        /// <summary>Lettera gemella nel font arcade (minuscola di una maiuscola e viceversa), -1 se non c'e'.</summary>
        int Twin(int g)
        {
            if (_f.Key != "arcfont" || !_syncChk.Checked) return -1;
            char c = (char)(_f.First + g);
            if (c >= 'A' && c <= 'Z') return _f.GlyphFor(char.ToLowerInvariant(c));
            if (c >= 'a' && c <= 'z') return _f.GlyphFor(char.ToUpperInvariant(c));
            return -1;
        }

        void Commit()
        {
            _f.SetPixels(_g, _px);
            int t = Twin(_g);
            if (t >= 0) _f.SetPixels(t, _px);
            Repaint();
            UpdateButtons();
            if (Changed != null) Changed(this, EventArgs.Empty);
        }

        void Undo() { if (_undo.Count == 0) return; _redo.Push((byte[])_px.Clone()); Array.Copy(_undo.Pop(), _px, 64); Commit(); }
        void Redo() { if (_redo.Count == 0) return; _undo.Push((byte[])_px.Clone()); Array.Copy(_redo.Pop(), _px, 64); Commit(); }

        void Transform(Func<int, int, Point> f)
        {
            Push();
            var src = (byte[])_px.Clone();
            for (int y = 0; y < 8; y++)
                for (int x = 0; x < 8; x++) { var q = f(x, y); _px[y * 8 + x] = src[q.Y * 8 + q.X]; }
            Commit();
        }

        void Original()
        {
            byte[] o;
            if (!_f.Orig.TryGetValue(_g, out o) || o.SequenceEqual(_px)) return;
            Push();
            Array.Copy(o, _px, 64);
            Commit();
        }

        void CopyGlyph()
        {
            var data = new DataObject();
            data.SetData(ClipFormat, false, (_f.Color ? "c" : "m") + Convert.ToBase64String(_px));
            var bmp = new Bitmap(8, 8, System.Drawing.Imaging.PixelFormat.Format32bppArgb);
            for (int y = 0; y < 8; y++)
                for (int x = 0; x < 8; x++) bmp.SetPixel(x, y, PixColor(_g, y, _px[y * 8 + x], true));
            data.SetImage(bmp);
            try { Clipboard.SetDataObject(data, true); }
            catch (Exception ex) { MessageBox.Show(this, "Appunti non disponibili: " + ex.Message, "Copia", MessageBoxButtons.OK, MessageBoxIcon.Warning); return; }
            _hint.Text = "Glifo '" + _f.GlyphName(_g) + "' copiato negli appunti.";
        }

        /// <summary>Glifo dagli appunti: copiato dal Creator (convertito se viene da un font dell'altro tipo) o un'immagine ridotta a 8x8.</summary>
        void PasteGlyph()
        {
            IDataObject data;
            try { data = Clipboard.GetDataObject(); } catch { data = null; }
            byte[] src = null;
            if (data != null && data.GetDataPresent(ClipFormat))
            {
                try
                {
                    var s = (string)data.GetData(ClipFormat);
                    var b = Convert.FromBase64String(s.Substring(1));
                    if (b.Length == 64)
                    {
                        bool color = s[0] == 'c';
                        if (color == _f.Color) src = b;
                        else if (color) src = b.Select(v => (byte)(v != 0 && v != 1 ? 1 : 0)).ToArray();          // HUD -> 1 bit: il contorno (1) e' spento
                        else src = b.Select(v => (byte)(v != 0 ? _pal.Primary : _pal.Secondary)).ToArray();          // 1 bit -> HUD: primario/secondario
                    }
                }
                catch { }
            }
            if (src == null && data != null && data.GetDataPresent(DataFormats.Bitmap))
            {
                var img = data.GetData(DataFormats.Bitmap) as Image;
                if (img != null)
                    using (var bmp = new Bitmap(8, 8, System.Drawing.Imaging.PixelFormat.Format32bppArgb))
                    {
                        using (var gr = Graphics.FromImage(bmp))
                        {
                            gr.InterpolationMode = InterpolationMode.NearestNeighbor;
                            gr.PixelOffsetMode = PixelOffsetMode.Half;
                            gr.DrawImage(img, new Rectangle(0, 0, 8, 8));
                        }
                        src = new byte[64];
                        var pal = Pal;
                        for (int y = 0; y < 8; y++)
                            for (int x = 0; x < 8; x++)
                            {
                                var c = bmp.GetPixel(x, y);
                                if (!_f.Color) { src[y * 8 + x] = (byte)(c.A >= 128 && c.GetBrightness() > 0.25f ? 1 : 0); continue; }
                                if (c.A < 128) { src[y * 8 + x] = 1; continue; }
                                int best = 0, bd = int.MaxValue;
                                for (int i = 0; i < 16; i++)
                                {
                                    int dr = c.R - pal[i].R, dg = c.G - pal[i].G, db = c.B - pal[i].B, d = dr * dr + dg * dg + db * db;
                                    if (d < bd) { bd = d; best = i; }
                                }
                                src[y * 8 + x] = (byte)best;
                            }
                    }
            }
            if (src == null) { _hint.Text = "Negli appunti non c'e' un glifo ne' un'immagine."; return; }
            Push();
            Array.Copy(src, _px, 64);
            Commit();
            _hint.Text = "Incollato nel glifo '" + _f.GlyphName(_g) + "'. Ctrl+Z annulla.";
        }

        void UpdateButtons()
        {
            bool on = _px != null;
            _bUndo.Enabled = on && _undo.Count > 0;
            _bRedo.Enabled = on && _redo.Count > 0;
            _bOrig.Enabled = on && _f.IsEdited(_g);
        }

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (_px != null && !_sample.Focused)
            {
                if (keyData == (Keys.Control | Keys.Z)) { Undo(); return true; }
                if (keyData == (Keys.Control | Keys.Y) || keyData == (Keys.Control | Keys.Shift | Keys.Z)) { Redo(); return true; }
                if (keyData == (Keys.Control | Keys.C)) { CopyGlyph(); return true; }
                if (keyData == (Keys.Control | Keys.V)) { PasteGlyph(); return true; }
            }
            return base.ProcessCmdKey(ref msg, keyData);
        }

        /// <summary>Dopo il salvataggio: punti dei glifi modificati e pulsanti.</summary>
        public void RefreshMarks() { Repaint(); UpdateButtons(); }

        public void SelectForSnapshot(int font)
        {
            if (font >= 0 && font < _font.Items.Count) _font.SelectedIndex = font;
        }
    }

    /// <summary>Griglia di tutti i glifi di un font (16 per riga): clic = sceglie.</summary>
    public class GlyphGrid : Control
    {
        public const int Cols = 16, Zoom = 4, Cell = 8 * Zoom + 8;
        GameFont _font;
        public Func<int, int, byte, Color> Color;      // glifo, riga, valore -> colore
        public int Sel = -1;
        int _hov = -1;
        public event EventHandler<int> Selected;
        readonly ToolTip _tip = new ToolTip();

        public GlyphGrid() { DoubleBuffered = true; SetStyle(ControlStyles.Selectable, true); TabStop = true; Size = new Size(Cols * Cell + 1, Cell + 1); }

        public GameFont Font_
        {
            get { return _font; }
            set { _font = value; Size = new Size(Cols * Cell + 1, ((_font == null ? 1 : (_font.Count + Cols - 1) / Cols)) * Cell + 1); Invalidate(); }
        }

        int At(Point p)
        {
            int c = p.X / Cell, r = p.Y / Cell, g = r * Cols + c;
            return _font != null && c < Cols && g >= 0 && g < _font.Count ? g : -1;
        }

        public void EnsureVisibleIn()
        {
            var sp = Parent as ScrollableControl;
            if (sp == null || Sel < 0) return;
            var r = new Rectangle((Sel % Cols) * Cell, (Sel / Cols) * Cell, Cell, Cell);
            r.Offset(Location);
            if (!sp.ClientRectangle.Contains(r)) sp.AutoScrollPosition = new Point(0, Math.Max(0, (Sel / Cols) * Cell - 8));
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            Focus();
            int g = At(e.Location);
            if (g >= 0 && Selected != null) Selected(this, g);
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            base.OnMouseMove(e);
            int g = At(e.Location);
            if (g == _hov) return;
            _hov = g;
            _tip.SetToolTip(this, g < 0 ? "" : string.Format("{0}  (glifo {1}){2}", _font.GlyphName(g), g, _font.IsEdited(g) ? "  - modificato" : ""));
            Invalidate();
        }

        protected override void OnMouseLeave(EventArgs e) { base.OnMouseLeave(e); _hov = -1; Invalidate(); }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            var g = e.Graphics;
            g.Clear(System.Drawing.Color.FromArgb(24, 24, 24));
            if (_font == null || Color == null) return;
            for (int i = 0; i < _font.Count; i++)
            {
                int ox = (i % Cols) * Cell, oy = (i / Cols) * Cell;
                var px = _font.Px[i];
                for (int y = 0; y < 8; y++)
                    for (int x = 0; x < 8; x++)
                        using (var b = new SolidBrush(Color(i, y, px[y * 8 + x]))) g.FillRectangle(b, ox + 4 + x * Zoom, oy + 4 + y * Zoom, Zoom, Zoom);
                g.DrawRectangle(Pens.DimGray, ox + 3, oy + 3, 8 * Zoom + 1, 8 * Zoom + 1);
                if (_font.IsEdited(i)) g.FillEllipse(Brushes.Orange, ox + Cell - 9, oy + 1, 7, 7);
                if (i == _hov) using (var pen = new Pen(System.Drawing.Color.Cyan, 1)) g.DrawRectangle(pen, ox + 1, oy + 1, Cell - 2, Cell - 2);
                if (i == Sel) using (var pen = new Pen(System.Drawing.Color.Yellow, 2)) g.DrawRectangle(pen, ox + 1, oy + 1, Cell - 2, Cell - 2);
            }
        }
    }

    /// <summary>Glifo 8x8 ingrandito dove si disegnano i pixel (stessi strumenti del Tile Studio).</summary>
    public class GlyphCanvas : Control
    {
        public const int Z = 40, N = 8;
        public byte[] Px;
        public PixTool Tool;
        public Func<bool, int> ColorFor;
        public Func<int, int, byte, Color> PixColor;    // x, y, valore -> colore
        public event EventHandler Stroke, Edited;
        public event EventHandler<KeyValuePair<int, bool>> Picked;
        public event EventHandler<Point> Hover;
        Point _a, _b, _hov = new Point(-1, -1);
        bool _down, _left;
        byte[] _base;

        public GlyphCanvas() { DoubleBuffered = true; Size = new Size(N * Z + 1, N * Z + 1); Cursor = Cursors.Cross; }

        Point Cell(Point p) { return new Point(Math.Max(0, Math.Min(N - 1, p.X / Z)), Math.Max(0, Math.Min(N - 1, p.Y / Z))); }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (Px == null || (e.Button != MouseButtons.Left && e.Button != MouseButtons.Right)) return;
            Focus();
            _left = e.Button == MouseButtons.Left;
            var c = Cell(e.Location);
            var tool = (ModifierKeys & Keys.Control) != 0 ? PixTool.Contagocce : Tool;
            if (tool == PixTool.Contagocce) { if (Picked != null) Picked(this, new KeyValuePair<int, bool>(Px[c.Y * N + c.X], _left)); return; }
            int col = ColorFor(_left);
            if (tool == PixTool.Riempi)
            {
                if (Px[c.Y * N + c.X] == col) return;
                if (Stroke != null) Stroke(this, EventArgs.Empty);
                Fill(c, (byte)col);
                if (Edited != null) Edited(this, EventArgs.Empty);
                return;
            }
            if (Stroke != null) Stroke(this, EventArgs.Empty);
            _down = true;
            _a = _b = c;
            _base = (byte[])Px.Clone();
            Draw();
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            base.OnMouseMove(e);
            var c = Cell(e.Location);
            if (c != _hov) { _hov = c; if (Hover != null) Hover(this, c); Invalidate(); }
            if (!_down || c == _b) return;
            if (Tool == PixTool.Matita) { _a = _b; _b = c; _base = null; } else _b = c;
            Draw();
        }

        protected override void OnMouseUp(MouseEventArgs e)
        {
            base.OnMouseUp(e);
            if (!_down) return;
            _down = false;
            if (Edited != null) Edited(this, EventArgs.Empty);
        }

        protected override void OnMouseLeave(EventArgs e)
        {
            base.OnMouseLeave(e);
            _hov = new Point(-1, -1);
            if (Hover != null) Hover(this, _hov);
            Invalidate();
        }

        void Draw()
        {
            byte col = (byte)ColorFor(_left);
            if (_base != null && Tool != PixTool.Matita) Array.Copy(_base, Px, Px.Length);
            if (Tool == PixTool.Rettangolo)
            {
                int x0 = Math.Min(_a.X, _b.X), x1 = Math.Max(_a.X, _b.X), y0 = Math.Min(_a.Y, _b.Y), y1 = Math.Max(_a.Y, _b.Y);
                bool full = (ModifierKeys & Keys.Shift) != 0;
                for (int y = y0; y <= y1; y++)
                    for (int x = x0; x <= x1; x++)
                        if (full || x == x0 || x == x1 || y == y0 || y == y1) Px[y * N + x] = col;
            }
            else
            {
                int dx = Math.Abs(_b.X - _a.X), dy = -Math.Abs(_b.Y - _a.Y), sx = _a.X < _b.X ? 1 : -1, sy = _a.Y < _b.Y ? 1 : -1, err = dx + dy;
                int px = _a.X, py = _a.Y;
                while (true)
                {
                    Px[py * N + px] = col;
                    if (px == _b.X && py == _b.Y) break;
                    int e2 = 2 * err;
                    if (e2 >= dy) { err += dy; px += sx; }
                    if (e2 <= dx) { err += dx; py += sy; }
                }
            }
            Invalidate();
        }

        void Fill(Point s, byte col)
        {
            byte from = Px[s.Y * N + s.X];
            var q = new Queue<Point>();
            q.Enqueue(s);
            while (q.Count > 0)
            {
                var p = q.Dequeue();
                if (p.X < 0 || p.X >= N || p.Y < 0 || p.Y >= N || Px[p.Y * N + p.X] != from) continue;
                Px[p.Y * N + p.X] = col;
                q.Enqueue(new Point(p.X + 1, p.Y)); q.Enqueue(new Point(p.X - 1, p.Y));
                q.Enqueue(new Point(p.X, p.Y + 1)); q.Enqueue(new Point(p.X, p.Y - 1));
            }
            Invalidate();
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            var g = e.Graphics;
            g.Clear(Color.FromArgb(40, 40, 40));
            if (Px == null || PixColor == null) return;
            for (int y = 0; y < N; y++)
                for (int x = 0; x < N; x++)
                    using (var b = new SolidBrush(PixColor(x, y, Px[y * N + x]))) g.FillRectangle(b, x * Z, y * Z, Z, Z);
            using (var thin = new Pen(Color.FromArgb(70, 255, 255, 255)))
            using (var half = new Pen(Color.FromArgb(150, 255, 255, 255)))
                for (int i = 0; i <= N; i++)
                {
                    var pen = i % 4 == 0 ? half : thin;
                    g.DrawLine(pen, i * Z, 0, i * Z, N * Z);
                    g.DrawLine(pen, 0, i * Z, N * Z, i * Z);
                }
            if (_hov.X >= 0) using (var pen = new Pen(Color.Yellow, 2)) g.DrawRectangle(pen, _hov.X * Z + 1, _hov.Y * Z + 1, Z - 2, Z - 2);
        }
    }

    /// <summary>Testo di prova scritto con il font (celle di 8 pixel come nel gioco), ingrandito 3 volte.</summary>
    public class TextPreview : Control
    {
        public const int Zoom = 3;
        public GameFont Font_;
        public Func<int, int, byte, Color> Color;

        public TextPreview() { DoubleBuffered = true; }

        protected override void OnResize(EventArgs e) { base.OnResize(e); Invalidate(); }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            var g = e.Graphics;
            g.Clear(System.Drawing.Color.Black);
            if (Font_ == null || Color == null || Text == null) return;
            var lines = Text.Replace("\r\n", "\n").Split('\n');
            for (int li = 0; li < lines.Length; li++)
                for (int ci = 0; ci < lines[li].Length; ci++)
                {
                    int gl = Font_.GlyphFor(lines[li][ci]);
                    if (gl < 0) continue;
                    int ox = 8 + ci * 8 * Zoom, oy = 8 + li * 10 * Zoom;
                    if (ox > Width) break;
                    var px = Font_.Px[gl];
                    for (int y = 0; y < 8; y++)
                        for (int x = 0; x < 8; x++)
                        {
                            var c = Color(gl, y, px[y * 8 + x]);
                            if (c.ToArgb() == System.Drawing.Color.Black.ToArgb()) continue;
                            using (var b = new SolidBrush(c)) g.FillRectangle(b, ox + x * Zoom, oy + y * Zoom, Zoom, Zoom);
                        }
                }
        }
    }
}
