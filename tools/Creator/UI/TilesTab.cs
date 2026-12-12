using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Linq;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    public enum PixTool { Matita, Linea, Rettangolo, Riempi, Contagocce }

    /// <summary>
    /// Scheda "Tile" (Tile Studio): catalogo dei tile del gioco e editor dei pixel. Le modifiche si vedono subito nella mappa;
    /// "Salva tutto" (Ctrl+S) scrive i file dei tile e aggiorna le ROM compilate (TileSet.Save).
    /// </summary>
    public class TilesTab : TabPage
    {
        Project _p;
        int _id = -1;
        byte[] _px;                                     // pixel del tile in modifica (copia)
        readonly Stack<byte[]> _undo = new Stack<byte[]>(), _redo = new Stack<byte[]>();
        readonly ListView _list = new ListView { Dock = DockStyle.Fill, View = View.Details, FullRowSelect = true, GridLines = true, HideSelection = false, MultiSelect = false };
        readonly ImageList _imgs = new ImageList { ImageSize = new Size(32, 32), ColorDepth = ColorDepth.Depth32Bit };
        readonly PixelCanvas _canvas = new PixelCanvas();
        readonly PaletteStrip _pal = new PaletteStrip();
        readonly TilePreview _prev = new TilePreview();
        readonly Label _title = new Label { AutoSize = false, Height = 22, Dock = DockStyle.Top, Font = new Font(SystemFonts.DefaultFont, FontStyle.Bold) };
        readonly ToolStripComboBox _cls = new ToolStripComboBox { DropDownStyle = ComboBoxStyle.DropDownList, AutoSize = false, Width = 130, ToolTipText = "Classe di collisione: come il motore tratta il tile" };
        readonly Label _clsInfo = new Label { AutoSize = false, Height = 36, Padding = new Padding(4, 2, 4, 2) };
        bool _loading;
        readonly Label _hint = new Label { AutoSize = false, Height = 20, Dock = DockStyle.Bottom };
        readonly Dictionary<PixTool, ToolStripButton> _toolBtn = new Dictionary<PixTool, ToolStripButton>();
        ToolStripButton _bUndo, _bRedo, _bOrig, _bPaste, _bPasteOver;
        public const string ClipFormat = "IlManiero.Creator.TilePixels";   // 256 byte, indici della palette del gioco

        /// <summary>Un tile e' cambiato (la mappa va ridisegnata, il titolo aggiornato).</summary>
        public event EventHandler Changed;

        public TilesTab()
        {
            Text = "Tile";
            _list.SmallImageList = _imgs;
            _list.Columns.Add("id", 70);
            _list.Columns.Add("T_", 90);
            _list.Columns.Add("nome", 170);
            _list.Columns.Add("classe", 100);
            _list.Columns.Add("categoria", 100);
            _list.Columns.Add("mod.", 50);
            _list.Columns.Add("descrizione", 420);
            _list.SelectedIndexChanged += (s, e) => { if (_list.SelectedIndices.Count > 0) Open(_list.SelectedIndices[0]); };

            // --- editor
            var tools = new ToolStrip { GripStyle = ToolStripGripStyle.Hidden, Dock = DockStyle.Top };
            foreach (PixTool t in Enum.GetValues(typeof(PixTool)))
            {
                var tt = t;
                var b = new ToolStripButton(t.ToString()) { CheckOnClick = false, ToolTipText = ToolTip(t) };
                b.Click += (s, e) => SetTool(tt);
                _toolBtn[t] = b;
                tools.Items.Add(b);
            }
            tools.Items.Add(new ToolStripSeparator());
            _bUndo = Btn(tools, "Annulla", "Annulla (Ctrl+Z)", Undo);
            _bRedo = Btn(tools, "Ripeti", "Ripeti (Ctrl+Y)", Redo);
            var ops = new ToolStrip { GripStyle = ToolStripGripStyle.Hidden, Dock = DockStyle.Top };
            Btn(ops, "Specchia ↔", "Specchia in orizzontale", () => Transform((x, y) => new Point(15 - x, y)));
            Btn(ops, "Specchia ↕", "Specchia in verticale", () => Transform((x, y) => new Point(x, 15 - y)));
            Btn(ops, "Ruota ↻", "Ruota di 90 gradi in senso orario", () => Transform((x, y) => new Point(y, 15 - x)));
            ops.Items.Add(new ToolStripSeparator());
            Btn(ops, "←", "Sposta di un pixel a sinistra (il bordo rientra dall'altra parte)", () => Transform((x, y) => new Point((x + 1) & 15, y)));
            Btn(ops, "→", "Sposta di un pixel a destra", () => Transform((x, y) => new Point((x + 15) & 15, y)));
            Btn(ops, "↑", "Sposta di un pixel in alto", () => Transform((x, y) => new Point(x, (y + 1) & 15)));
            Btn(ops, "↓", "Sposta di un pixel in basso", () => Transform((x, y) => new Point(x, (y + 15) & 15)));
            ops.Items.Add(new ToolStripSeparator());
            Btn(ops, "Svuota", "Riempie tutto il tile con il colore secondario", () => { Push(); for (int i = 0; i < _px.Length; i++) _px[i] = (byte)_pal.Secondary; Commit(); });
            _bOrig = Btn(ops, "Originale", "Ripristina pixel e classe del tile generato da tools/gen_tiles.py", Original);
            ops.Items.Add(new ToolStripSeparator());
            Btn(ops, "Copia", "Copia i pixel del tile (Ctrl+C); negli appunti c'e' anche l'immagine 16x16 per altri programmi", CopyTile);
            _bPaste = Btn(ops, "Incolla", "Incolla i pixel copiati, o un'immagine dagli appunti (Ctrl+V)", () => PasteTile(false));
            _bPasteOver = Btn(ops, "Incolla sopra", "Incolla senza i pixel di colore 0 (cielo): il tile sotto resta visibile (Ctrl+Maiusc+V)", () => PasteTile(true));

            _canvas.Location = new Point(8, 8);
            _canvas.Stroke += (s, e) => Push();
            _canvas.Edited += (s, e) => Commit();
            _canvas.Picked += (s, c) => { if (c.Value) _pal.Primary = c.Key; else _pal.Secondary = c.Key; };
            _canvas.Hover += (s, p) => _hint.Text = p.X < 0 ? HintText() : string.Format("x {0}, y {1}   colore {2}", p.X, p.Y, _px[p.Y * 16 + p.X]);
            _canvas.ColorFor = left => left ? _pal.Primary : _pal.Secondary;
            _pal.Location = new Point(8, _canvas.Bottom + 10);
            _prev.Location = new Point(_canvas.Right + 16, 8);

            var work = new Panel { Dock = DockStyle.Fill, AutoScroll = true };
            work.Controls.Add(_canvas);
            work.Controls.Add(_pal);
            work.Controls.Add(_prev);
            work.Controls.Add(new Label
            {
                Location = new Point(_canvas.Right + 16, _prev.Bottom + 10), Size = new Size(230, 270),
                Text = "Sinistro = colore primario, destro = secondario.\r\nCtrl+clic = contagocce.\r\nCtrl+C / Ctrl+V: copia e incolla il tile (Ctrl+Maiusc+V senza il colore 0).\r\nTavolozza: sinistro/destro sceglie il colore.\r\n" +
                       "Il colore 0 e' il cielo (sfondo del livello).\r\n\r\nLe modifiche si vedono subito nella mappa. 'Salva tutto' (Ctrl+S) scrive " +
                       "assets/tiles.*, tiles_seg*.bin, tileset.inc e catalog.json (classi), tile_edits.json e aggiorna le ROM compilate."
            });

            var right = new Panel { Dock = DockStyle.Fill };
            // classe di collisione
            var clsBar = new ToolStrip { GripStyle = ToolStripGripStyle.Hidden, Dock = DockStyle.Top };
            clsBar.Items.Add(new ToolStripLabel("Classe di collisione:"));
            foreach (TileClass c in Enum.GetValues(typeof(TileClass))) _cls.Items.Add(c);
            _cls.SelectedIndexChanged += (s, e) => ClassChosen();
            clsBar.Items.Add(_cls);
            _clsInfo.Dock = DockStyle.Top;

            right.Controls.Add(work);
            right.Controls.Add(ops);
            right.Controls.Add(tools);
            right.Controls.Add(_clsInfo);
            right.Controls.Add(clsBar);
            right.Controls.Add(_title);
            right.Controls.Add(_hint);

            var split = new SplitContainer { Dock = DockStyle.Fill, FixedPanel = FixedPanel.Panel2, Orientation = Orientation.Vertical };
            split.Panel1.Controls.Add(_list);
            split.Panel2.Controls.Add(right);
            Controls.Add(split);
            Controls.Add(new Label
            {
                Dock = DockStyle.Top, Height = 40, Padding = new Padding(6),
                Text = "Tile Studio: scegli un tile dall'elenco e ridisegnalo a destra. Le modifiche restano in assets/tile_edits.json e tools/gen_tiles.py le riapplica.\r\n" +
                       "Classi: Solido e Colpibile = muro/pavimento, Piattaforma = si attraversa da sotto, Scalabile = scala, Marcatore = partenza, nemici, uscita (logica del motore)."
            });
            HandleCreated += (s, e) => BeginInvoke((Action)(() => { try { split.SplitterDistance = Math.Max(200, split.Width - 680); } catch { } }));
            SetTool(PixTool.Matita);
            UpdateButtons();
        }

        static string ToolTip(PixTool t)
        {
            switch (t)
            {
                case PixTool.Linea: return "Linea: trascina dal primo all'ultimo pixel";
                case PixTool.Rettangolo: return "Rettangolo (contorno; con Maiusc pieno)";
                case PixTool.Riempi: return "Riempi l'area dello stesso colore";
                case PixTool.Contagocce: return "Prende il colore di un pixel";
                default: return "Matita";
            }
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

        string HintText() { return _id < 0 ? "Scegli un tile dall'elenco." : "16x16 pixel, 16 colori (palette del gioco)"; }

        public void SetProject(Project p)
        {
            _p = p;
            _pal.SetPalette(p.Tiles.Pal);
            _canvas.Pal = p.Tiles.Pal;
            _prev.Pal = p.Tiles.Pal;
            _list.BeginUpdate();
            _list.Items.Clear();
            _imgs.Images.Clear();
            for (int i = 0; i < p.Tiles.Count; i++)
            {
                _imgs.Images.Add(Thumb(i));
                var t = p.Tiles.Info[i];
                _list.Items.Add(new ListViewItem(new[] { t.Id.ToString(), t.Key, t.Name, t.Class.ToString(), t.Category, p.Tiles.IsEdited(i) ? "sì" : "", t.Description }, i));
            }
            _list.EndUpdate();
            _id = -1; _px = null;
            _undo.Clear(); _redo.Clear();
            _canvas.Px = null; _prev.Px = null;
            _canvas.Enabled = p.Tiles.Editable;
            _title.Text = p.Tiles.Editable ? "Nessun tile scelto" : "assets/tiles.bin manca: rigenerare il tileset con tools/gen_tiles.py";
            _hint.Text = HintText();
            _canvas.Invalidate(); _prev.Invalidate();
            UpdateButtons();
            if (p.Tiles.Count > 1 && p.Tiles.Editable) { _list.Items[1].Selected = true; _list.Items[1].EnsureVisible(); }
        }

        Bitmap Thumb(int i)
        {
            var b = new Bitmap(32, 32);
            using (var g = Graphics.FromImage(b))
            {
                g.InterpolationMode = InterpolationMode.NearestNeighbor;
                g.PixelOffsetMode = PixelOffsetMode.Half;
                g.DrawImage(_p.Tiles.Images[i], new Rectangle(0, 0, 32, 32));
            }
            return b;
        }

        void Open(int id)
        {
            if (_p == null || !_p.Tiles.Editable || id == _id) return;
            _id = id;
            _px = (byte[])_p.Tiles.Pix[id].Clone();
            _undo.Clear(); _redo.Clear();
            _canvas.Px = _px; _prev.Px = _px;
            var t = _p.Tiles.Info[id];
            _title.Text = string.Format("Tile {0}  {1}{2}", id, t.Name, t.Key.Length > 0 ? "  (T_" + t.Key + ")" : "");
            ShowClass();
            _hint.Text = HintText();
            _canvas.Invalidate(); _prev.Invalidate();
            UpdateButtons();
        }

        void Push()
        {
            _undo.Push((byte[])_px.Clone());
            _redo.Clear();
        }

        /// <summary>I pixel della copia passano al tileset (mappa e tavolozza si aggiornano).</summary>
        void Commit()
        {
            _p.Tiles.SetPixels(_id, _px);
            _imgs.Images[_id] = Thumb(_id);
            _list.Items[_id].SubItems[5].Text = _p.Tiles.IsEdited(_id) ? "sì" : "";
            _list.Invalidate();
            _canvas.Invalidate(); _prev.Invalidate();
            UpdateButtons();
            if (Changed != null) Changed(this, EventArgs.Empty);
        }

        void Undo() { if (_undo.Count == 0) return; _redo.Push((byte[])_px.Clone()); Array.Copy(_undo.Pop(), _px, _px.Length); Commit(); }
        void Redo() { if (_redo.Count == 0) return; _undo.Push((byte[])_px.Clone()); Array.Copy(_redo.Pop(), _px, _px.Length); Commit(); }

        /// <summary>Ogni pixel (x, y) del risultato prende il pixel f(x, y) del tile attuale.</summary>
        void Transform(Func<int, int, Point> f)
        {
            Push();
            var src = (byte[])_px.Clone();
            for (int y = 0; y < 16; y++)
                for (int x = 0; x < 16; x++) { var q = f(x, y); _px[y * 16 + x] = src[q.Y * 16 + q.X]; }
            Commit();
        }

        /// <summary>Appunti di Windows: i 256 indici di colore (formato privato, per incollare identico in un altro tile)
        /// e l'immagine 16x16 (per incollare in un programma di disegno).</summary>
        void CopyTile()
        {
            var data = new DataObject();
            data.SetData(ClipFormat, false, Convert.ToBase64String(_px));
            var bmp = new Bitmap(16, 16, System.Drawing.Imaging.PixelFormat.Format32bppArgb);
            for (int y = 0; y < 16; y++)
                for (int x = 0; x < 16; x++) bmp.SetPixel(x, y, _p.Tiles.Pal[_px[y * 16 + x] & 15]);
            data.SetImage(bmp);
            try { Clipboard.SetDataObject(data, true); }
            catch (Exception ex) { MessageBox.Show(this, "Appunti non disponibili: " + ex.Message, "Copia", MessageBoxButtons.OK, MessageBoxIcon.Warning); return; }
            _hint.Text = "Tile " + _id + " copiato negli appunti.";
            UpdateButtons();
        }

        /// <summary>Pixel dagli appunti: quelli copiati dal Creator, altrimenti un'immagine (ridotta a 16x16, colori portati
        /// al piu' vicino della palette, trasparente = colore 0).</summary>
        byte[] ClipPixels(out string from) { return ClipPixels(_p.Tiles.Pal, out from); }

        /// <summary>Pixel dagli appunti (anche per la scheda Sprite): trasparente o magenta = colore 0.</summary>
        public static byte[] ClipPixels(Color[] pal, out string from)
        {
            from = null;
            IDataObject data;
            try { data = Clipboard.GetDataObject(); } catch { return null; }
            if (data == null) return null;
            if (data.GetDataPresent(ClipFormat))
            {
                try
                {
                    var b = Convert.FromBase64String((string)data.GetData(ClipFormat));
                    if (b.Length == 256) { from = "tile copiato"; return b; }
                }
                catch { }
            }
            if (!data.GetDataPresent(DataFormats.Bitmap)) return null;
            var img = data.GetData(DataFormats.Bitmap) as Image;
            if (img == null) return null;
            using (var src = new Bitmap(16, 16, System.Drawing.Imaging.PixelFormat.Format32bppArgb))
            {
                using (var g = Graphics.FromImage(src))
                {
                    g.InterpolationMode = InterpolationMode.NearestNeighbor;
                    g.PixelOffsetMode = PixelOffsetMode.Half;
                    g.DrawImage(img, new Rectangle(0, 0, 16, 16));
                }
                var px = new byte[256];
                for (int y = 0; y < 16; y++)
                    for (int x = 0; x < 16; x++)
                    {
                        var c = src.GetPixel(x, y);
                        if (c.A < 128 || (c.R == 255 && c.G == 0 && c.B == 255)) continue;
                        int best = 0, bd = int.MaxValue;
                        for (int i = 0; i < 16; i++)
                        {
                            int dr = c.R - pal[i].R, dg = c.G - pal[i].G, db = c.B - pal[i].B, d = dr * dr + dg * dg + db * db;
                            if (d < bd) { bd = d; best = i; }
                        }
                        px[y * 16 + x] = (byte)best;
                    }
                from = string.Format("immagine {0}x{1} dagli appunti", img.Width, img.Height);
                return px;
            }
        }

        void PasteTile(bool over)
        {
            string from;
            var src = ClipPixels(out from);
            if (src == null) { _hint.Text = "Negli appunti non c'e' un tile ne' un'immagine."; return; }
            Push();
            for (int i = 0; i < 256; i++)
                if (!over || src[i] != 0) _px[i] = src[i];
            Commit();
            _hint.Text = "Incollato nel tile " + _id + ": " + from + (over ? " (senza il colore 0)" : "") + ". Ctrl+Z annulla.";
        }

        void ShowClass()
        {
            _loading = true;
            _cls.SelectedIndex = _id >= 0 ? (int)_p.Tiles.Info[_id].Class : -1;
            _loading = false;
            _clsInfo.Text = _id >= 0 ? ClassEffect(_id) : "";
            _clsInfo.ForeColor = _id >= 0 && Special(_id) ? Color.DarkRed : SystemColors.ControlText;
        }

        void ClassChosen()
        {
            if (_loading || _id < 0 || _cls.SelectedIndex < 0) return;
            _p.Tiles.SetClass(_id, (TileClass)_cls.SelectedIndex);
            _list.Items[_id].SubItems[3].Text = _p.Tiles.Info[_id].Class.ToString();
            _list.Items[_id].SubItems[5].Text = _p.Tiles.IsEdited(_id) ? "sì" : "";
            ShowClass();
            UpdateButtons();
            if (Changed != null) Changed(this, EventArgs.Empty);
        }

        /// <summary>Tile con un ruolo fisso nel motore (cambiarne la classe ne cambia il comportamento speciale).</summary>
        bool Special(int id)
        {
            var t = _p.Tiles;
            return id == t.Start || id == t.Goblin || id == t.Bat || id == t.PortT || id == t.PortB || id == t.DoorT || id == t.DoorB ||
                   id == t.Spring || id == t.Chkpt || id == t.Ladder || t.IsPickup(id) ||
                   new[] { "BREAK", "RUNE", "RUNEU", "CRUMB" }.Any(k => t.T.ContainsKey(k) && t.T[k] == id);
        }

        /// <summary>Che cosa fa il motore (src/play.asm, blocks.asm, enemy.asm) con la classe del tile.</summary>
        string ClassEffect(int id)
        {
            var t = _p.Tiles;
            string s;
            switch (t.Info[id].Class)
            {
                case TileClass.Vuoto: s = "Si attraversa."; break;
                case TileClass.Solido: s = "Ferma eroe e nemici: muro, pavimento, soffitto."; break;
                case TileClass.Piattaforma: s = "Ci si sale saltando da sotto e ci si appoggia sopra; di lato si attraversa."; break;
                case TileClass.Pericolo: s = "Uccide al contatto."; break;
                case TileClass.Liquido: s = "L'eroe nuota (il punto centrale della figura e' nel tile)."; break;
                case TileClass.Scalabile: s = "Ci si arrampica con su/giu'."; break;
                case TileClass.Colpibile: s = "Solido; colpito da sotto reagisce solo se e' BREAK (si rompe), RUNE (si consuma) o CRUMB (crolla)."; break;
                case TileClass.Oggetto: s = "Si raccoglie e sparisce: KEY = chiave, GEM = 5 monete, gli altri 1 moneta."; break;
                case TileClass.Marcatore: s = "Effetto solo per i tile del motore (portale e porta = uscita, molla, checkpoint, partenza, nemici); per gli altri si attraversa."; break;
                default: s = "Solo grafica: si attraversa."; break;
            }
            if (t.IsClassEdited(id)) s += "  (originale: " + t.OrigClass[id] + ")";
            if (Special(id)) s += "  Attenzione: tile con un ruolo nel motore.";
            return s;
        }

        void Original()
        {
            if (_p.Tiles.IsClassEdited(_id))
            {
                _p.Tiles.SetClass(_id, _p.Tiles.OrigClass[_id]);
                _list.Items[_id].SubItems[3].Text = _p.Tiles.Info[_id].Class.ToString();
                ShowClass();
            }
            byte[] o;
            if (_p.Tiles.Orig.TryGetValue(_id, out o) && !o.SequenceEqual(_px))
            {
                Push();
                Array.Copy(o, _px, _px.Length);
            }
            Commit();
        }

        void UpdateButtons()
        {
            bool on = _px != null;
            _bUndo.Enabled = on && _undo.Count > 0;
            _bRedo.Enabled = on && _redo.Count > 0;
            _bOrig.Enabled = on && _p != null && _p.Tiles.IsEdited(_id);
            _bPaste.Enabled = _bPasteOver.Enabled = on;
        }

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (_px != null && !_list.Focused)
            {
                if (keyData == (Keys.Control | Keys.Z)) { Undo(); return true; }
                if (keyData == (Keys.Control | Keys.Y) || keyData == (Keys.Control | Keys.Shift | Keys.Z)) { Redo(); return true; }
            }
            // copia/incolla anche con l'elenco attivo: si copia il tile scelto e si incolla in quello scelto
            if (_px != null)
            {
                if (keyData == (Keys.Control | Keys.C)) { CopyTile(); return true; }
                if (keyData == (Keys.Control | Keys.V)) { PasteTile(false); return true; }
                if (keyData == (Keys.Control | Keys.Shift | Keys.V)) { PasteTile(true); return true; }
            }
            return base.ProcessCmdKey(ref msg, keyData);
        }

        /// <summary>Dopo il salvataggio o dopo una modifica fatta altrove: colonna "mod." e pulsanti.</summary>
        public void RefreshMarks()
        {
            if (_p == null) return;
            for (int i = 0; i < _list.Items.Count; i++) _list.Items[i].SubItems[5].Text = _p.Tiles.IsEdited(i) ? "sì" : "";
            UpdateButtons();
        }
    }

    /// <summary>Griglia 16x16 ingrandita dove si disegnano i pixel.</summary>
    public class PixelCanvas : Control
    {
        public const int Z = 24;
        public byte[] Px;
        public Color[] Pal;
        public PixTool Tool;
        public Func<bool, int> ColorFor;                // true = tasto sinistro
        /// <summary>Colore 0 = trasparente (sprite): si disegna a scacchi.</summary>
        public bool Transparent0;
        /// <summary>Pixel da segnare con un punto (sprite: trasparenti che il gioco dipinge di nero).</summary>
        public Func<int, int, bool> Marked;
        public event EventHandler Stroke;               // inizio di un tratto (per l'annulla)
        public event EventHandler Edited;
        public event EventHandler<KeyValuePair<int, bool>> Picked;
        public event EventHandler<Point> Hover;
        Point _a, _b, _hov = new Point(-1, -1);
        bool _down, _left;
        byte[] _base;                                   // pixel all'inizio del tratto (linea/rettangolo)

        public PixelCanvas()
        {
            DoubleBuffered = true;
            Size = new Size(16 * Z + 1, 16 * Z + 1);
            Cursor = Cursors.Cross;
        }

        Point Cell(Point p) { return new Point(Math.Max(0, Math.Min(15, p.X / Z)), Math.Max(0, Math.Min(15, p.Y / Z))); }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (Px == null || (e.Button != MouseButtons.Left && e.Button != MouseButtons.Right)) return;
            Focus();
            _left = e.Button == MouseButtons.Left;
            var c = Cell(e.Location);
            var tool = (ModifierKeys & Keys.Control) != 0 ? PixTool.Contagocce : Tool;
            if (tool == PixTool.Contagocce)
            {
                if (Picked != null) Picked(this, new KeyValuePair<int, bool>(Px[c.Y * 16 + c.X], _left));
                return;
            }
            int col = ColorFor(_left);
            if (tool == PixTool.Riempi)
            {
                if (Px[c.Y * 16 + c.X] == col) return;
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
            if (c != _hov) { _hov = c; if (Hover != null && Px != null) Hover(this, c); Invalidate(); }
            if (!_down || c == _b) return;
            if (Tool == PixTool.Matita) { _a = _b; _b = c; _base = null; }   // matita: segmento dall'ultimo punto (niente buchi)
            else _b = c;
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
            if (Hover != null && Px != null) Hover(this, _hov);
            Invalidate();
        }

        void Draw()
        {
            byte col = (byte)ColorFor(_left);
            if (_base != null && Tool != PixTool.Matita) Array.Copy(_base, Px, Px.Length);
            switch (Tool)
            {
                case PixTool.Rettangolo:
                    int x0 = Math.Min(_a.X, _b.X), x1 = Math.Max(_a.X, _b.X), y0 = Math.Min(_a.Y, _b.Y), y1 = Math.Max(_a.Y, _b.Y);
                    bool full = (ModifierKeys & Keys.Shift) != 0;
                    for (int y = y0; y <= y1; y++)
                        for (int x = x0; x <= x1; x++)
                            if (full || x == x0 || x == x1 || y == y0 || y == y1) Px[y * 16 + x] = col;
                    break;
                default:                                // matita e linea: Bresenham da _a a _b
                    int dx = Math.Abs(_b.X - _a.X), dy = -Math.Abs(_b.Y - _a.Y), sx = _a.X < _b.X ? 1 : -1, sy = _a.Y < _b.Y ? 1 : -1, err = dx + dy;
                    int px = _a.X, py = _a.Y;
                    while (true)
                    {
                        Px[py * 16 + px] = col;
                        if (px == _b.X && py == _b.Y) break;
                        int e2 = 2 * err;
                        if (e2 >= dy) { err += dy; px += sx; }
                        if (e2 <= dx) { err += dx; py += sy; }
                    }
                    break;
            }
            Invalidate();
        }

        static void Checker(Graphics g, Rectangle r) { PixDraw.Checker(g, r); }

        void Fill(Point s, byte col)
        {
            byte from = Px[s.Y * 16 + s.X];
            var q = new Queue<Point>();
            q.Enqueue(s);
            while (q.Count > 0)
            {
                var p = q.Dequeue();
                if (p.X < 0 || p.X > 15 || p.Y < 0 || p.Y > 15 || Px[p.Y * 16 + p.X] != from) continue;
                Px[p.Y * 16 + p.X] = col;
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
            if (Px == null || Pal == null) return;
            for (int y = 0; y < 16; y++)
                for (int x = 0; x < 16; x++)
                {
                    if (Transparent0 && Px[y * 16 + x] == 0)
                    {
                        Checker(g, new Rectangle(x * Z, y * Z, Z, Z));
                        if (Marked != null && Marked(x, y))
                            using (var b = new SolidBrush(Color.FromArgb(200, 0, 0, 0))) g.FillEllipse(b, x * Z + Z / 3, y * Z + Z / 3, Z / 3, Z / 3);
                        continue;
                    }
                    using (var b = new SolidBrush(Pal[Px[y * 16 + x] & 15])) g.FillRectangle(b, x * Z, y * Z, Z, Z);
                }
            using (var thin = new Pen(Color.FromArgb(60, 255, 255, 255)))
            using (var half = new Pen(Color.FromArgb(140, 255, 255, 255)))
                for (int i = 0; i <= 16; i++)
                {
                    var pen = i % 8 == 0 ? half : thin;
                    g.DrawLine(pen, i * Z, 0, i * Z, 16 * Z);
                    g.DrawLine(pen, 0, i * Z, 16 * Z, i * Z);
                }
            if (_hov.X >= 0)
                using (var pen = new Pen(Color.Yellow, 2)) g.DrawRectangle(pen, _hov.X * Z + 1, _hov.Y * Z + 1, Z - 2, Z - 2);
        }
    }

    public static class PixDraw
    {
        /// <summary>Scacchiera grigia (pixel trasparente).</summary>
        public static void Checker(Graphics g, Rectangle r)
        {
            int h = Math.Max(1, r.Width / 2);
            g.FillRectangle(Brushes.Gainsboro, r);
            g.FillRectangle(Brushes.DarkGray, r.X, r.Y, h, h);
            g.FillRectangle(Brushes.DarkGray, r.X + h, r.Y + h, r.Width - h, r.Height - h);
        }
    }

    /// <summary>I 16 colori della palette del gioco: sinistro = primario (P), destro = secondario (S).</summary>
    public class PaletteStrip : Control
    {
        const int W = 24, H = 32;
        Color[] _pal = new Color[16];
        int _p = 1, _s = 0;
        /// <summary>Colore 0 = trasparente (sprite): a scacchi, con la scritta T.</summary>
        public bool Transparent0;

        public PaletteStrip()
        {
            DoubleBuffered = true;
            Size = new Size(16 * W + 1, H + 18);
        }

        public void SetPalette(Color[] pal) { _pal = pal; Invalidate(); }
        public int Primary { get { return _p; } set { _p = value & 15; Invalidate(); } }
        public int Secondary { get { return _s; } set { _s = value & 15; Invalidate(); } }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            int i = Math.Max(0, Math.Min(15, e.X / W));
            if (e.Button == MouseButtons.Left) Primary = i;
            else if (e.Button == MouseButtons.Right) Secondary = i;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            var g = e.Graphics;
            g.Clear(BackColor);
            for (int i = 0; i < 16; i++)
            {
                var c = _pal[i];
                if (i == 0 && Transparent0) PixDraw.Checker(g, new Rectangle(0, 0, W, H));
                else using (var b = new SolidBrush(c)) g.FillRectangle(b, i * W, 0, W, H);
                g.DrawRectangle(Pens.Gray, i * W, 0, W, H);
                var txt = i == 0 && Transparent0 ? Brushes.Black : c.GetBrightness() > 0.5f ? Brushes.Black : Brushes.White;
                string mark = i == _p && i == _s ? "PS" : i == _p ? "P" : i == _s ? "S" : "";
                if (mark.Length > 0) g.DrawString(mark, Font, txt, i * W + 3, 2);
                g.DrawString(i == 0 && Transparent0 ? "T" : i.ToString(), Font, Brushes.Black, i * W + 4, H + 2);
            }
            using (var pen = new Pen(Color.Yellow, 2)) g.DrawRectangle(pen, _p * W + 1, 1, W - 2, H - 2);
            using (var pen = new Pen(Color.Cyan, 1) { DashStyle = DashStyle.Dash }) g.DrawRectangle(pen, _s * W + 3, 3, W - 6, H - 6);
        }
    }

    /// <summary>Anteprima: il tile a grandezza 1x e 2x e ripetuto 3x3 (per vedere come si raccorda con se stesso).</summary>
    public class TilePreview : Control
    {
        public byte[] Px;
        public Color[] Pal;

        public TilePreview()
        {
            DoubleBuffered = true;
            Size = new Size(16 * 3 * 4 + 1, 16 * 3 * 4 + 64);
        }

        void DrawTile(Graphics g, int ox, int oy, int z)
        {
            for (int y = 0; y < 16; y++)
                for (int x = 0; x < 16; x++)
                    using (var b = new SolidBrush(Pal[Px[y * 16 + x] & 15])) g.FillRectangle(b, ox + x * z, oy + y * z, z, z);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            var g = e.Graphics;
            g.Clear(BackColor);
            if (Px == null || Pal == null) return;
            for (int ty = 0; ty < 3; ty++)
                for (int tx = 0; tx < 3; tx++) DrawTile(g, tx * 64, ty * 64, 4);
            DrawTile(g, 0, 3 * 64 + 8, 1);
            DrawTile(g, 24, 3 * 64 + 8, 2);
            g.DrawString("1x   2x", Font, Brushes.Black, 64, 3 * 64 + 12);
        }
    }
}
