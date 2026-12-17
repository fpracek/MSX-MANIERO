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
    /// Scheda "Sprite": i frame degli sprite software (eroe, giocatore 2, nemici, oggetti, boss) letti da src/swfr10..13.inc,
    /// con l'editor dei pixel del Tile Studio (colore 0 = trasparente) e l'anteprima animata. "Salva tutto" rigenera il codice
    /// dei frame e aggiorna le ROM compilate (SwSpriteSet.Save).
    /// </summary>
    public class SpritesTab : TabPage
    {
        Project _p;
        SwFrame _f;
        byte[] _px;
        readonly Stack<byte[]> _undo = new Stack<byte[]>(), _redo = new Stack<byte[]>();
        readonly ListView _list = new ListView { Dock = DockStyle.Fill, View = View.Details, FullRowSelect = true, GridLines = true, HideSelection = false, MultiSelect = false };
        readonly ImageList _imgs = new ImageList { ImageSize = new Size(32, 32), ColorDepth = ColorDepth.Depth32Bit };
        readonly PixelCanvas _canvas = new PixelCanvas { Transparent0 = true };
        readonly PaletteStrip _pal = new PaletteStrip { Transparent0 = true };
        readonly SpritePreview _prev = new SpritePreview();
        readonly Label _title = new Label { AutoSize = false, Height = 22, Dock = DockStyle.Top, Font = new Font(SystemFonts.DefaultFont, FontStyle.Bold) };
        readonly Label _hint = new Label { AutoSize = false, Height = 20, Dock = DockStyle.Bottom };
        readonly Dictionary<PixTool, ToolStripButton> _toolBtn = new Dictionary<PixTool, ToolStripButton>();
        readonly ToolStripButton _p2 = new ToolStripButton("Aggiorna anche il giocatore 2") { CheckOnClick = true, Checked = true,
            ToolTipText = "I frame del giocatore 2 sono quelli del giocatore 1 con gli abiti rossi (blu 14 -> 12, blu scuro 13 -> 5): ridisegnando il giocatore 1 si aggiornano anche loro" };
        ToolStripButton _bUndo, _bRedo, _bOrig, _bPaste, _bPasteOver, _bMirror;
        readonly ExportButton _export;

        public event EventHandler Changed;

        public SpritesTab()
        {
            Text = "Sprite";
            _list.SmallImageList = _imgs;
            _list.Columns.Add("id", 70);
            _list.Columns.Add("nome", 100);
            _list.Columns.Add("descrizione", 260);
            _list.Columns.Add("mod.", 50);
            _list.SelectedIndexChanged += (s, e) => { if (_list.SelectedItems.Count > 0) Open((SwFrame)_list.SelectedItems[0].Tag); };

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
            tools.Items.Add(new ToolStripSeparator());
            _export = new ExportButton("sprite", false, () => PngExport.Sprites(S), () => _f == null ? -1 : _f.Index, () => _p.Tiles.Pal, t => _hint.Text = t) { Enabled = false };
            tools.Items.Add(_export);

            var ops = new ToolStrip { GripStyle = ToolStripGripStyle.Hidden, Dock = DockStyle.Top };
            Btn(ops, "Specchia ↔", "Specchia in orizzontale", () => Transform((x, y) => new Point(15 - x, y)));
            Btn(ops, "Specchia ↕", "Specchia in verticale", () => Transform((x, y) => new Point(x, 15 - y)));
            ops.Items.Add(new ToolStripSeparator());
            Btn(ops, "←", "Sposta di un pixel a sinistra (il bordo rientra dall'altra parte)", () => Transform((x, y) => new Point((x + 1) & 15, y)));
            Btn(ops, "→", "Sposta di un pixel a destra", () => Transform((x, y) => new Point((x + 15) & 15, y)));
            Btn(ops, "↑", "Sposta di un pixel in alto", () => Transform((x, y) => new Point(x, (y + 1) & 15)));
            Btn(ops, "↓", "Sposta di un pixel in basso", () => Transform((x, y) => new Point(x, (y + 15) & 15)));
            ops.Items.Add(new ToolStripSeparator());
            Btn(ops, "Svuota", "Rende trasparente tutto il frame", () => { Push(); Array.Clear(_px, 0, _px.Length); Commit(); });
            _bOrig = Btn(ops, "Originale", "Ripristina il frame generato da tools/gen_swsprites.py", Original);
            ops.Items.Add(new ToolStripSeparator());
            Btn(ops, "Copia", "Copia i pixel (Ctrl+C); negli appunti c'e' anche l'immagine 16x16", CopyFrame);
            _bPaste = Btn(ops, "Incolla", "Incolla i pixel copiati (anche da un tile) o un'immagine (Ctrl+V)", () => Paste(false));
            _bPasteOver = Btn(ops, "Incolla sopra", "Incolla senza i pixel trasparenti (Ctrl+Maiusc+V)", () => Paste(true));

            var opts = new ToolStrip { GripStyle = ToolStripGripStyle.Hidden, Dock = DockStyle.Top };
            _bMirror = Btn(opts, "Copia specchiato nell'altro verso", "Copia questo frame, specchiato, nel frame dell'altro verso (destra <-> sinistra)", MirrorToOther);
            opts.Items.Add(new ToolStripSeparator());
            opts.Items.Add(_p2);
            opts.Items.Add(new ToolStripSeparator());
            var speed = new ToolStripComboBox { DropDownStyle = ComboBoxStyle.DropDownList, AutoSize = false, Width = 110, ToolTipText = "Velocita' dell'anteprima animata" };
            speed.Items.AddRange(new object[] { "lenta", "normale", "veloce", "ferma" });
            speed.SelectedIndex = 1;
            speed.SelectedIndexChanged += (s, e) => _prev.SetSpeed(speed.SelectedIndex);
            opts.Items.Add(new ToolStripLabel("Anteprima:"));
            opts.Items.Add(speed);

            _canvas.Location = new Point(8, 8);
            _canvas.Stroke += (s, e) => Push();
            _canvas.Edited += (s, e) => Commit();
            _canvas.Picked += (s, c) => { if (c.Value) _pal.Primary = c.Key; else _pal.Secondary = c.Key; };
            _canvas.Hover += (s, p) => _hint.Text = p.X < 0 || _px == null ? HintText() :
                string.Format("x {0}, y {1}   colore {2}{3}", p.X, p.Y, _px[p.Y * 16 + p.X] == 0 ? "trasparente" : _px[p.Y * 16 + p.X].ToString(),
                              SwSpriteSet.AutoBlack(_px, p.X, p.Y) ? "  (nel gioco nero: l'altro pixel del byte e' opaco)" : "");
            _canvas.ColorFor = left => left ? _pal.Primary : _pal.Secondary;
            _canvas.Marked = (x, y) => _px != null && SwSpriteSet.AutoBlack(_px, x, y);
            _pal.Location = new Point(8, _canvas.Bottom + 10);
            _pal.Primary = 1; _pal.Secondary = 0;
            _prev.Location = new Point(_canvas.Right + 16, 8);

            var work = new Panel { Dock = DockStyle.Fill, AutoScroll = true };
            work.Controls.Add(_canvas);
            work.Controls.Add(_pal);
            work.Controls.Add(_prev);
            work.Controls.Add(new Label
            {
                Location = new Point(8, _pal.Bottom + 8), Size = new Size(16 * PixelCanvas.Z + 280, 110),
                Text = "Sinistro = colore primario, destro = secondario (di serie T = trasparente). Ctrl+clic = contagocce.\r\n" +
                       "Il motore scrive byte interi (2 pixel affiancati, colonne 0-1, 2-3...): in un byte con un solo pixel opaco l'altro diventa nero " +
                       "(segnato con un punto). L'anteprima mostra il frame come nel gioco.\r\n" +
                       "'Salva tutto' (Ctrl+S) rigenera src/swfr10..13.inc e swtab.inc, scrive assets/swsprite_edits.json (gen_swsprites.py lo riapplica) " +
                       "e aggiorna dist/manor.rom se e' stata compilata con i frame di prima; altrimenti Gioco > Compila.\r\n" +
                       "Solo MSX2+/turbo R (V9958): sul V9938 il gioco usa ancora gli sprite hardware (assets/sprites.bin)."
            });

            var right = new Panel { Dock = DockStyle.Fill };
            right.Controls.Add(work);
            right.Controls.Add(opts);
            right.Controls.Add(ops);
            right.Controls.Add(tools);
            right.Controls.Add(_title);
            right.Controls.Add(_hint);

            var split = new SplitContainer { Dock = DockStyle.Fill, FixedPanel = FixedPanel.Panel2, Orientation = Orientation.Vertical };
            split.Panel1.Controls.Add(_list);
            split.Panel2.Controls.Add(right);
            Controls.Add(split);
            Controls.Add(new Label
            {
                Dock = DockStyle.Top, Height = 40, Padding = new Padding(6),
                Text = "Sprite software (V9958): eroe, giocatore 2, soldato, medico, poliziotto, colonnello e oggetti. Scegli un frame dall'elenco e ridisegnalo a destra;\r\n" +
                       "l'anteprima anima i frame dello stesso movimento. I frame sono codice Z80 compilato: piu' pixel opachi = piu' spazio nei segmenti 10-13."
            });
            HandleCreated += (s, e) => BeginInvoke((Action)(() => { try { split.SplitterDistance = Math.Max(200, split.Width - 860); } catch { } }));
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

        SwSpriteSet S { get { return _p.Sprites; } }

        string HintText()
        {
            if (_p == null || !S.Loaded) return "";
            return _f == null ? "Scegli un frame dall'elenco." : "16x16 pixel, 16 colori (palette del gioco), T = trasparente";
        }

        public void SetProject(Project p)
        {
            _p = p;
            _pal.SetPalette(p.Tiles.Pal);
            _canvas.Pal = p.Tiles.Pal;
            _prev.Pal = p.Tiles.Pal;
            _prev.Sky = p.Tiles.Sky;
            _list.BeginUpdate();
            _list.Items.Clear();
            _list.Groups.Clear();
            _imgs.Images.Clear();
            var groups = new Dictionary<string, ListViewGroup>();
            foreach (var f in S.Frames)
            {
                ListViewGroup g;
                if (!groups.TryGetValue(f.Group, out g)) { g = new ListViewGroup(f.Group); groups[f.Group] = g; _list.Groups.Add(g); }
                _imgs.Images.Add(Thumb(f));
                _list.Items.Add(new ListViewItem(new[] { f.Index.ToString(), f.Name, f.Description, S.IsEdited(f) ? "sì" : "" }, f.Index) { Tag = f, Group = g });
            }
            _list.EndUpdate();
            _f = null; _px = null;
            _undo.Clear(); _redo.Clear();
            _canvas.Px = null;
            _prev.Show(null, null);
            _canvas.Enabled = _export.Enabled = S.Loaded;
            _title.Text = S.Loaded ? "Nessun frame scelto" : "Sprite software non letti: " + string.Join("; ", S.Errors) + " (rigenerarli con tools/gen_swsprites.py)";
            _hint.Text = HintText();
            _canvas.Invalidate();
            UpdateButtons();
            if (_list.Items.Count > 0) { _list.Items[0].Selected = true; _list.Items[0].EnsureVisible(); }
        }

        Bitmap Thumb(SwFrame f)
        {
            var b = new Bitmap(32, 32);
            using (var g = Graphics.FromImage(b))
            using (var img = S.Image(f, _p.Tiles.Pal))
            {
                g.Clear(_p.Tiles.Sky);
                g.InterpolationMode = InterpolationMode.NearestNeighbor;
                g.PixelOffsetMode = PixelOffsetMode.Half;
                g.DrawImage(img, new Rectangle(0, 0, 32, 32));
            }
            return b;
        }

        void Open(SwFrame f)
        {
            if (_p == null || !S.Loaded || f == _f) return;
            _f = f;
            _px = (byte[])f.Px.Clone();
            _undo.Clear(); _redo.Clear();
            _canvas.Px = _px;
            string p2 = S.Player2Of(f.Name), mir = S.MirrorOf(f.Name);
            _title.Text = string.Format("Frame {0}  {1}  -  {2}: {3}", f.Index, f.Name, f.Group, f.Description);
            _p2.Visible = p2 != null;
            _bMirror.Text = mir != null ? "Copia specchiato in " + mir : "Copia specchiato nell'altro verso";
            _prev.Show(S, f);
            _hint.Text = HintText();
            _canvas.Invalidate();
            UpdateButtons();
        }

        void Push() { _undo.Push((byte[])_px.Clone()); _redo.Clear(); }

        /// <summary>I pixel della copia passano al frame (e, se richiesto, al frame del giocatore 2).</summary>
        void Commit()
        {
            S.SetPixels(_f, _px);
            string p2 = S.Player2Of(_f.Name);
            if (p2 != null && _p2.Checked)
                S.SetPixels(S[p2], _px.Select(v => SwSpriteSet.P2Map.ContainsKey(v) ? SwSpriteSet.P2Map[v] : v).ToArray());
            AfterChange(_f.Name, p2);
        }

        void AfterChange(params string[] names)
        {
            foreach (var n in names.Where(n => n != null))
            {
                var f = S[n];
                _imgs.Images[f.Index] = Thumb(f);
                _list.Items[f.Index].SubItems[3].Text = S.IsEdited(f) ? "sì" : "";
            }
            _list.Invalidate();
            _canvas.Invalidate();
            _prev.Invalidate();
            UpdateButtons();
            _p.RefreshSprites();
            if (Changed != null) Changed(this, EventArgs.Empty);
        }

        void Undo() { if (_undo.Count == 0) return; _redo.Push((byte[])_px.Clone()); Array.Copy(_undo.Pop(), _px, _px.Length); Commit(); }
        void Redo() { if (_redo.Count == 0) return; _undo.Push((byte[])_px.Clone()); Array.Copy(_redo.Pop(), _px, _px.Length); Commit(); }

        void Transform(Func<int, int, Point> f)
        {
            Push();
            var src = (byte[])_px.Clone();
            for (int y = 0; y < 16; y++)
                for (int x = 0; x < 16; x++) { var q = f(x, y); _px[y * 16 + x] = src[q.Y * 16 + q.X]; }
            Commit();
        }

        void Original()
        {
            if (_f.Orig.SequenceEqual(_px)) return;
            Push();
            Array.Copy(_f.Orig, _px, _px.Length);
            Commit();
        }

        /// <summary>Il frame, specchiato, va nel frame dell'altro verso (e nel suo gemello del giocatore 2).</summary>
        void MirrorToOther()
        {
            string m = S.MirrorOf(_f.Name);
            if (m == null) { _hint.Text = "Questo frame non ha un gemello nell'altro verso."; return; }
            var mir = new byte[256];
            for (int y = 0; y < 16; y++)
                for (int x = 0; x < 16; x++) mir[y * 16 + x] = _px[y * 16 + 15 - x];
            var other = S[m];
            S.SetPixels(other, mir);
            string p2 = S.Player2Of(m);
            if (p2 != null && _p2.Checked)
                S.SetPixels(S[p2], mir.Select(v => SwSpriteSet.P2Map.ContainsKey(v) ? SwSpriteSet.P2Map[v] : v).ToArray());
            AfterChange(m, p2);
            _hint.Text = "Copiato specchiato in " + m + (p2 != null && _p2.Checked ? " (e " + p2 + ")" : "") + ".";
        }

        void CopyFrame()
        {
            var data = new DataObject();
            data.SetData(TilesTab.ClipFormat, false, Convert.ToBase64String(_px));
            data.SetImage(S.Image(new SwFrame { Px = _px }, _p.Tiles.Pal));
            try { Clipboard.SetDataObject(data, true); }
            catch (Exception ex) { MessageBox.Show(this, "Appunti non disponibili: " + ex.Message, "Copia", MessageBoxButtons.OK, MessageBoxIcon.Warning); return; }
            _hint.Text = "Frame " + _f.Name + " copiato negli appunti.";
        }

        void Paste(bool over)
        {
            string from;
            var src = TilesTab.ClipPixels(_p.Tiles.Pal, out from);
            if (src == null) { _hint.Text = "Negli appunti non ci sono pixel ne' un'immagine."; return; }
            Push();
            for (int i = 0; i < 256; i++)
                if (!over || src[i] != 0) _px[i] = src[i];
            Commit();
            _hint.Text = "Incollato in " + _f.Name + ": " + from + (over ? " (senza i trasparenti)" : "") + ". Ctrl+Z annulla.";
        }

        void UpdateButtons()
        {
            bool on = _px != null;
            _bUndo.Enabled = on && _undo.Count > 0;
            _bRedo.Enabled = on && _redo.Count > 0;
            _bOrig.Enabled = on && !_f.Orig.SequenceEqual(_px);
            _bPaste.Enabled = _bPasteOver.Enabled = on;
            _bMirror.Enabled = on && S.MirrorOf(_f.Name) != null;
        }

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (_px != null)
            {
                if (!_list.Focused && keyData == (Keys.Control | Keys.Z)) { Undo(); return true; }
                if (!_list.Focused && (keyData == (Keys.Control | Keys.Y) || keyData == (Keys.Control | Keys.Shift | Keys.Z))) { Redo(); return true; }
                if (keyData == (Keys.Control | Keys.C)) { CopyFrame(); return true; }
                if (keyData == (Keys.Control | Keys.V)) { Paste(false); return true; }
                if (keyData == (Keys.Control | Keys.Shift | Keys.V)) { Paste(true); return true; }
            }
            return base.ProcessCmdKey(ref msg, keyData);
        }

        public void RefreshMarks()
        {
            if (_p == null) return;
            foreach (ListViewItem it in _list.Items) it.SubItems[3].Text = S.IsEdited((SwFrame)it.Tag) ? "sì" : "";
            UpdateButtons();
        }

        public void SelectForSnapshot(string name)
        {
            var f = _p != null ? S[name] : null;
            if (f == null) return;
            _list.Items[f.Index].Selected = true;
            _list.Items[f.Index].EnsureVisible();
        }
    }

    /// <summary>Anteprima: il frame come nel gioco (1x, 2x, 4x sul colore del cielo), l'animazione del suo movimento e la
    /// striscia dei suoi frame; per boss e piattaforma anche la figura intera (4 quarti / 2 meta').</summary>
    public class SpritePreview : Control
    {
        public Color[] Pal;
        public Color Sky = Color.Black;
        SwSpriteSet _s;
        SwFrame _f;
        int _tick;
        readonly Timer _timer = new Timer { Interval = 160 };

        public SpritePreview()
        {
            DoubleBuffered = true;
            Size = new Size(400, 420);
            _timer.Tick += (s, e) => { _tick++; Invalidate(); };
            _timer.Start();
        }

        public void Show(SwSpriteSet s, SwFrame f) { _s = s; _f = f; _tick = 0; Invalidate(); }

        public void SetSpeed(int k)
        {
            if (k == 3) { _timer.Stop(); return; }
            _timer.Interval = new[] { 320, 160, 80 }[k];
            _timer.Start();
        }

        protected override void Dispose(bool disposing) { if (disposing) _timer.Dispose(); base.Dispose(disposing); }

        void Frame(Graphics g, SwFrame f, int ox, int oy, int z)
        {
            var px = SwSpriteSet.Pad(f.Px);
            for (int y = 0; y < 16; y++)
                for (int x = 0; x < 16; x++)
                {
                    int v = px[y * 16 + x];
                    if (v != 0) using (var b = new SolidBrush(Pal[v & 15])) g.FillRectangle(b, ox + x * z, oy + y * z, z, z);
                }
        }

        void Box(Graphics g, Rectangle r)
        {
            using (var b = new SolidBrush(Sky)) g.FillRectangle(b, r);
            g.DrawRectangle(Pens.Gray, r.X - 1, r.Y - 1, r.Width + 1, r.Height + 1);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            var g = e.Graphics;
            g.Clear(BackColor);
            if (_s == null || _f == null || Pal == null) return;
            var anim = _s.AnimOf(_f);

            // il frame come nel gioco
            g.DrawString("Come nel gioco (1x, 2x, 4x)", Font, Brushes.Black, 0, 0);
            Box(g, new Rectangle(0, 16, 16, 16)); Frame(g, _f, 0, 16, 1);
            Box(g, new Rectangle(24, 16, 32, 32)); Frame(g, _f, 24, 16, 2);
            Box(g, new Rectangle(64, 16, 64, 64)); Frame(g, _f, 64, 16, 4);

            // animazione del movimento
            int y0 = 96;
            if (_f.Anim == "bsr" || _f.Anim == "bsl" || _f.Anim == "pl")
            {
                // figura intera: boss 32x32 (4 quarti), piattaforma 32x16 (2 meta')
                g.DrawString(_f.Anim == "pl" ? "Piattaforma intera (2x)" : "Colonnello intero (2x)", Font, Brushes.Black, 0, y0);
                int h = _f.Anim == "pl" ? 1 : 2;
                Box(g, new Rectangle(0, y0 + 16, 64, 32 * h));
                for (int q = 0; q < anim.Count && q < 4; q++) Frame(g, anim[q], (q & 1) * 32, y0 + 16 + (q >> 1) * 32, 2);
                if (_f.Anim != "pl")
                {
                    g.DrawString("(scala 2x2 nel gioco: e' il poliziotto ingrandito)", Font, Brushes.DimGray, 72, y0 + 16);
                }
                y0 += 16 + 32 * h + 12;
            }
            else
            {
                g.DrawString("Animazione (" + anim.Count + " frame)", Font, Brushes.Black, 0, y0);
                var cur = anim[_tick % anim.Count];
                Box(g, new Rectangle(0, y0 + 16, 64, 64));
                Frame(g, cur, 0, y0 + 16, 4);
                g.DrawString(cur.Name, Font, Brushes.DimGray, 72, y0 + 16);
                y0 += 16 + 64 + 12;
            }

            // striscia dei frame del movimento (il frame in modifica e' cerchiato)
            g.DrawString("Frame del movimento", Font, Brushes.Black, 0, y0);
            for (int i = 0; i < anim.Count; i++)
            {
                int x = (i % 8) * 44, y = y0 + 16 + (i / 8) * 44;
                Box(g, new Rectangle(x, y, 32, 32));
                Frame(g, anim[i], x, y, 2);
                if (anim[i] == _f) using (var pen = new Pen(Color.OrangeRed, 2)) g.DrawRectangle(pen, x - 3, y - 3, 37, 37);
            }
        }
    }
}
