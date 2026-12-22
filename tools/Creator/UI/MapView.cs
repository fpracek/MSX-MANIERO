using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Linq;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    public enum MapTool { Pencil, Rect, Fill, Picker, Eraser, Select, Enemies, Start, Bonus }

    /// <summary>Blocco copiato dalla mappa: tile [riga, colonna] (-1 = cella da non toccare: la partenza) e nemici con le
    /// loro proprieta' (Col/Row relativi all'angolo in alto a sinistra del blocco).</summary>
    public class MapClip
    {
        public int[,] Tiles;
        public readonly List<EnemyRec> Ents = new List<EnemyRec>();
        public int W { get { return Tiles.GetLength(1); } }
        public int H { get { return Tiles.GetLength(0); } }
    }

    /// <summary>
    /// Editor della mappa di un livello (tile 16x16). Il pennello e' un blocco di tile scelto nel foglio a destra.
    /// I nemici sono i tile marcatore goblin/pipistrello con il loro record di proprieta' (stessa cella).
    /// </summary>
    public class MapView : Control
    {
        Project _p;
        Level _l;
        int _zoom = 2;

        public MapTool Tool = MapTool.Pencil;
        public int[,] Brush = { { 1 } };          // [riga, colonna]
        public bool ShowGrid = true, ShowClasses, ShowSprites = true, ShowRoute, ShowScreens = true, ShowPlatforms = true, ShowBonus = true;
        public List<Step> Route;
        public EnemyRec Selected;
        public EnemyRec NewEnemy = new EnemyRec();     // valori dei nemici nuovi
        public bool NewEnemyIsBat;
        public Point Mark = new Point(-1, -1);          // cella evidenziata (verifica)
        bool _showIds;
        /// <summary>Con Ctrl sinistro premuto: su ogni cella non vuota si scrive il numero del tile.</summary>
        public bool ShowIds { get { return _showIds; } set { if (_showIds != value) { _showIds = value; Invalidate(); } } }

        readonly Stack<Level.Snap> _undo = new Stack<Level.Snap>(), _redo = new Stack<Level.Snap>();
        Point _down = new Point(-1, -1), _hover = new Point(-1, -1);
        bool _painting, _dragging, _dragMoved;
        int _paintButton;

        /// <summary>Strumento Selezione: celle selezionate (vuoto = nessuna); Pasting = il blocco copiato segue il mouse.</summary>
        public Rectangle Sel = Rectangle.Empty;
        public bool Pasting;
        /// <summary>Appunti della mappa, comuni a tutti i livelli (si puo' copiare da un livello e incollare in un altro).</summary>
        public static MapClip Clip;
        bool _selecting;

        public event EventHandler Edited, SelectionChanged, ClipStateChanged, PasteRequested;
        /// <summary>Clic con la Matita su un nemico: si passa allo strumento Nemici (che lo seleziona) invece di coprirlo.</summary>
        public event EventHandler EnemyToolRequested;
        public event EventHandler<Point> HoverCell, CellPicked;
        public event EventHandler<int> TilePicked;

        /// <summary>"Prova da qui": il prossimo clic sceglie la cella di partenza (destro o Esc annulla).</summary>
        public bool PickingStart;

        public MapView()
        {
            DoubleBuffered = true;
            SetStyle(ControlStyles.ResizeRedraw | ControlStyles.Selectable, true);
            BackColor = Color.FromArgb(40, 40, 40);
        }

        public Level Level { get { return _l; } }

        public void SetLevel(Project p, Level l)
        {
            _p = p; _l = l;
            _undo.Clear(); _redo.Clear();
            Selected = null; Route = null; Mark = new Point(-1, -1);
            Sel = Rectangle.Empty; Pasting = false; _selecting = false;
            UpdateSize();
            Invalidate();
        }

        public int Zoom
        {
            get { return _zoom; }
            set { _zoom = Math.Max(1, Math.Min(4, value)); UpdateSize(); Invalidate(); }
        }

        int Cell { get { return 16 * _zoom; } }

        void UpdateSize()
        {
            if (_l == null) { Size = new Size(100, 100); return; }
            Size = new Size(_l.W * Cell + 1, _l.H * Cell + 1);
        }

        // ------------------------------------------------------------------ annulla
        public void PushUndo()
        {
            if (_l == null) return;
            _undo.Push(_l.Snapshot());
            _redo.Clear();
        }
        public bool CanUndo { get { return _undo.Count > 0; } }
        public bool CanRedo { get { return _redo.Count > 0; } }
        public void Undo() { if (_undo.Count == 0) return; _redo.Push(_l.Snapshot()); _l.Restore(_undo.Pop()); AfterUndo(); }
        public void Redo() { if (_redo.Count == 0) return; _undo.Push(_l.Snapshot()); _l.Restore(_redo.Pop()); AfterUndo(); }
        void AfterUndo() { Selected = null; _l.Dirty = true; Invalidate(); Raise(Edited); Raise(SelectionChanged); }
        void Raise(EventHandler h) { if (h != null) h(this, EventArgs.Empty); }

        // ------------------------------------------------------------------ modifica delle celle
        /// <summary>Sposta la partenza: il portale (PORTB nella cella, PORTT sopra) e l'intestazione. Gli altri portali e i tile START
        /// spariscono (la partenza e' una sola); i nemici nelle due celle si tolgono.</summary>
        public void SetStart(int c, int r)
        {
            if (!_l.Inside(c, r)) return;
            var ts = _p.Tiles;
            for (int i = 0; i < _l.Tiles.Length; i++)
                if (_l.Tiles[i] == ts.PortB || _l.Tiles[i] == ts.PortT || _l.Tiles[i] == ts.Start) _l.Tiles[i] = 0;
            if (r > 0) { SetCell(c, r - 1, 0); SetCell(c, r - 1, ts.PortT); }
            SetCell(c, r, 0);
            SetCell(c, r, ts.PortB);
        }

        /// <summary>Scrive un tile tenendo coerenti nemici (record) e partenza (portale o tile START = intestazione).</summary>
        public void SetCell(int c, int r, int t)
        {
            if (!_l.Inside(c, r)) return;
            int old = _l[c, r];
            if (old == t) return;
            var ts = _p.Tiles;
            if (ts.IsEnemy(old) && !ts.IsEnemy(t))
            {
                var e = _l.EnemyAt(c, r);
                if (e != null) { _l.Ents.Remove(e); if (Selected == e) Selected = null; }
            }
            if (t == ts.Start)
                for (int i = 0; i < _l.Tiles.Length; i++) if (_l.Tiles[i] == ts.Start) _l.Tiles[i] = 0;
            if (t == ts.PortB)                  // un portale nuovo e' la partenza: spariscono gli altri (tranne il PORTT appena sopra) e i tile START
            {
                int above = r > 0 ? (r - 1) * _l.W + c : -1;
                for (int i = 0; i < _l.Tiles.Length; i++)
                    if (_l.Tiles[i] == ts.PortB || _l.Tiles[i] == ts.Start || (_l.Tiles[i] == ts.PortT && i != above)) _l.Tiles[i] = 0;
            }
            _l[c, r] = t;
            if (ts.IsStartPart(t) || ts.IsStartPart(old)) _l.SyncStart(ts);   // l'intestazione segue il portale (o il tile START)
            if (ts.IsEnemy(t) && _l.EnemyAt(c, r) == null)
            {
                if (_l.Ents.Count < Level.MaxEnemies)
                {
                    var e = NewEnemy.Clone();
                    e.Col = c; e.Row = r;
                    _l.Ents.Add(e);
                }
            }
            _l.Dirty = true;
        }

        void PaintBrush(int c, int r, bool erase)
        {
            int bh = Brush.GetLength(0), bw = Brush.GetLength(1);
            for (int y = 0; y < bh; y++)
                for (int x = 0; x < bw; x++)
                    SetCell(c + x, r + y, erase ? 0 : Brush[y, x]);
        }

        void FillRect(Rectangle rc, bool erase)
        {
            int bh = Brush.GetLength(0), bw = Brush.GetLength(1);
            for (int r = rc.Top; r < rc.Bottom; r++)
                for (int c = rc.Left; c < rc.Right; c++)
                    SetCell(c, r, erase ? 0 : Brush[(r - rc.Top) % bh, (c - rc.Left) % bw]);
        }

        void Flood(int c, int r, int t)
        {
            int from = _l[c, r];
            if (from == t) return;
            var q = new Queue<Point>();
            q.Enqueue(new Point(c, r));
            var seen = new HashSet<int>();
            while (q.Count > 0)
            {
                var p = q.Dequeue();
                if (!_l.Inside(p.X, p.Y) || _l[p.X, p.Y] != from || !seen.Add(p.Y * _l.W + p.X)) continue;
                SetCell(p.X, p.Y, t);
                q.Enqueue(new Point(p.X + 1, p.Y)); q.Enqueue(new Point(p.X - 1, p.Y));
                q.Enqueue(new Point(p.X, p.Y + 1)); q.Enqueue(new Point(p.X, p.Y - 1));
            }
        }

        // ------------------------------------------------------------------ selezione, copia e incolla
        public bool HasSelection { get { return _l != null && !Sel.IsEmpty; } }

        public void ClearSelection()
        {
            if (Sel.IsEmpty && !Pasting && !_selecting) return;
            Sel = Rectangle.Empty; Pasting = false; _selecting = false;
            Invalidate();
            Raise(ClipStateChanged);
        }

        /// <summary>Copia le celle selezionate negli appunti (la partenza non si copia: ce n'e' una sola per livello).</summary>
        public bool CopySelection()
        {
            if (!HasSelection) return false;
            var ts = _p.Tiles;
            var clip = new MapClip { Tiles = new int[Sel.Height, Sel.Width] };
            for (int r = 0; r < Sel.Height; r++)
                for (int c = 0; c < Sel.Width; c++)
                {
                    int t = _l[Sel.X + c, Sel.Y + r];
                    clip.Tiles[r, c] = ts.IsStartPart(t) ? -1 : t;
                    if (!ts.IsEnemy(t)) continue;
                    var e = _l.EnemyAt(Sel.X + c, Sel.Y + r);
                    if (e == null) continue;
                    var k = e.Clone(); k.Col = c; k.Row = r;
                    clip.Ents.Add(k);
                }
            Clip = clip;
            Raise(ClipStateChanged);
            return true;
        }

        /// <summary>Svuota le celle selezionate (la partenza resta dov'e').</summary>
        public void DeleteSelection()
        {
            if (!HasSelection) return;
            PushUndo();
            for (int r = Sel.Top; r < Sel.Bottom; r++)
                for (int c = Sel.Left; c < Sel.Right; c++)
                    if (!_p.Tiles.IsStartPart(_l[c, r])) SetCell(c, r, 0);
            Changed();
        }

        public void CutSelection() { if (CopySelection()) DeleteSelection(); }

        /// <summary>Il blocco degli appunti segue il mouse: clic = lo posa, destro o Esc = annulla.</summary>
        public void BeginPaste()
        {
            if (Clip == null || _l == null) return;
            Pasting = true;
            Focus();
            Invalidate();
            Raise(ClipStateChanged);
        }

        public void CancelPaste() { if (!Pasting) return; Pasting = false; Invalidate(); Raise(ClipStateChanged); }

        void PasteAt(Point cell)
        {
            var ts = _p.Tiles;
            int skipped = 0;
            PushUndo();
            for (int r = 0; r < Clip.H; r++)
                for (int c = 0; c < Clip.W; c++)
                {
                    int t = Clip.Tiles[r, c], x = cell.X + c, y = cell.Y + r;
                    if (t < 0 || !_l.Inside(x, y) || ts.IsStartPart(_l[x, y])) continue;
                    if (!ts.IsEnemy(t)) { SetCell(x, y, t); continue; }
                    if (!ts.IsEnemy(_l[x, y]) && CountEnemies() >= Level.MaxEnemies) { skipped++; continue; }
                    SetCell(x, y, 0);                           // un nemico gia' presente lascia il posto (e il record) a quello copiato
                    SetCell(x, y, t);
                    var src = Clip.Ents.FirstOrDefault(e => e.Col == c && e.Row == r);
                    var dst = _l.EnemyAt(x, y);
                    if (src != null && dst != null)
                    {
                        _l.Ents.Remove(dst);
                        var n = src.Clone(); n.Col = x; n.Row = y;
                        _l.Ents.Add(n);
                    }
                }
            Sel = Rectangle.Intersect(new Rectangle(cell.X, cell.Y, Clip.W, Clip.H), new Rectangle(0, 0, _l.W, _l.H));
            Pasting = false;
            Changed();
            Raise(SelectionChanged);
            Raise(ClipStateChanged);
            if (skipped > 0)
                MessageBox.Show(this, skipped + " nemici non incollati: al massimo " + Level.MaxEnemies + " nemici per livello.", "Incolla",
                                MessageBoxButtons.OK, MessageBoxIcon.Information);
        }

        Point Clamp(Point c) { return new Point(Math.Max(0, Math.Min(_l.W - 1, c.X)), Math.Max(0, Math.Min(_l.H - 1, c.Y))); }

        Point CellAt(Point px) { return new Point(px.X / Cell, px.Y / Cell); }

        Rectangle Norm(Point a, Point b)
        {
            int x0 = Math.Min(a.X, b.X), y0 = Math.Min(a.Y, b.Y);
            return new Rectangle(x0, y0, Math.Abs(a.X - b.X) + 1, Math.Abs(a.Y - b.Y) + 1);
        }

        // ------------------------------------------------------------------ mouse
        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            Focus();
            if (_l == null) return;
            var cell = CellAt(e.Location);
            if (!_l.Inside(cell.X, cell.Y)) return;

            if (PickingStart)
            {
                PickingStart = false;
                Cursor = Cursors.Default;
                if (e.Button == MouseButtons.Left && CellPicked != null) CellPicked(this, cell);
                return;
            }

            if (Tool == MapTool.Select)
            {
                if (Pasting) { if (e.Button == MouseButtons.Left) PasteAt(cell); else CancelPaste(); return; }
                if (e.Button == MouseButtons.Right) { ClearSelection(); return; }
                _down = cell;
                _selecting = true;
                Sel = new Rectangle(cell.X, cell.Y, 1, 1);
                Invalidate();
                return;
            }

            if (Tool == MapTool.Pencil && e.Button == MouseButtons.Left && _p.Tiles.IsEnemy(_l[cell.X, cell.Y])) Raise(EnemyToolRequested);

            _down = cell;
            _paintButton = e.Button == MouseButtons.Right ? 2 : 1;
            switch (Tool)
            {
                case MapTool.Pencil:
                case MapTool.Eraser:
                    PushUndo();
                    _painting = true;
                    PaintBrushOrErase(cell);
                    break;
                case MapTool.Rect:
                    _painting = true;
                    break;
                case MapTool.Fill:
                    PushUndo();
                    Flood(cell.X, cell.Y, _paintButton == 2 ? 0 : Brush[0, 0]);
                    Changed();
                    break;
                case MapTool.Picker:
                    PickAt(cell);
                    break;
                case MapTool.Start:
                    if (e.Button != MouseButtons.Left) break;
                    PushUndo();
                    SetStart(cell.X, cell.Y);
                    Changed();
                    break;
                case MapTool.Enemies:
                    EnemyDown(cell, e.Button);
                    break;
                case MapTool.Bonus:
                    BonusDown(cell, e.Button);
                    break;
            }
            Invalidate();
        }

        void PaintBrushOrErase(Point cell)
        {
            if (Tool == MapTool.Eraser || _paintButton == 2) SetCell(cell.X, cell.Y, 0);
            else PaintBrush(cell.X, cell.Y, false);
            Changed();
        }

        void PickAt(Point cell)
        {
            int t = _l[cell.X, cell.Y];
            Brush = new[,] { { t } };
            if (TilePicked != null) TilePicked(this, t);
        }

        void EnemyDown(Point cell, MouseButtons b)
        {
            var ts = _p.Tiles;
            int t = _l[cell.X, cell.Y];
            if (b == MouseButtons.Right)
            {
                if (ts.IsEnemy(t)) { PushUndo(); SetCell(cell.X, cell.Y, 0); Changed(); }
                Selected = null;
                Raise(SelectionChanged);
                return;
            }
            if (ts.IsEnemy(t))
            {
                Selected = _l.EnemyAt(cell.X, cell.Y);
                if (Selected == null && _l.Ents.Count < Level.MaxEnemies)
                {
                    PushUndo();
                    Selected = NewEnemy.Clone(); Selected.Col = cell.X; Selected.Row = cell.Y;
                    _l.Ents.Add(Selected);
                    Changed();
                }
                _dragging = true; _dragMoved = false;
                PushUndo();
            }
            else
            {
                if (_l.Ents.Count >= Level.MaxEnemies || CountEnemies() >= Level.MaxEnemies)
                {
                    MessageBox.Show(this, "Al massimo " + Level.MaxEnemies + " nemici per livello.", "Nemici", MessageBoxButtons.OK, MessageBoxIcon.Information);
                    return;
                }
                if (ts.IsStartPart(t)) return;
                PushUndo();
                SetCell(cell.X, cell.Y, NewEnemyIsBat ? ts.Bat : ts.Goblin);
                Selected = _l.EnemyAt(cell.X, cell.Y);
                Changed();
            }
            Raise(SelectionChanged);
        }

        int CountEnemies() { return _l.Tiles.Count(x => _p.Tiles.IsEnemy(x)); }

        /// <summary>Strumento Moneta bonus: sinistro = la moneta bonus compare in questa cella (record EP_BONUS), destro = torna
        /// automatica (la prima moneta del livello).</summary>
        void BonusDown(Point cell, MouseButtons b)
        {
            if (b == MouseButtons.Right)
            {
                if (_l.BonusRec == null) return;
                PushUndo();
                _l.ClearBonus();
                Changed();
                return;
            }
            if (b != MouseButtons.Left) return;
            var ts = _p.Tiles;
            int t = _l[cell.X, cell.Y];
            if (ts.IsEnemy(t))
            {
                MessageBox.Show(this, "La moneta bonus non puo' stare sulla cella di un nemico.", "Moneta bonus", MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }
            if (!_l.Tall && cell.X > 126)
            {
                MessageBox.Show(this, "Nei livelli normali la colonna 127 non viene letta dal motore.", "Moneta bonus", MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }
            var cur = _l.BonusRec;
            if (cur != null && cur.Col == cell.X && cur.Row == cell.Y) return;
            if (cur == null && _l.Ents.Count >= Level.MaxEnemies)
            {
                MessageBox.Show(this, "Servono un posto libero tra i " + Level.MaxEnemies + " record del livello (nemici + moneta bonus): togli un nemico.",
                                "Moneta bonus", MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }
            PushUndo();
            _l.SetBonus(cell.X, cell.Y);
            Changed();
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            base.OnMouseMove(e);
            if (_l == null) return;
            var cell = CellAt(e.Location);
            if (cell != _hover)
            {
                _hover = cell;
                if (HoverCell != null && _l.Inside(cell.X, cell.Y)) HoverCell(this, cell);
                if (_painting && (Tool == MapTool.Pencil || Tool == MapTool.Eraser) && _l.Inside(cell.X, cell.Y))
                    PaintBrushOrErase(cell);
                if (_dragging && Selected != null && _l.Inside(cell.X, cell.Y) && (cell.X != Selected.Col || cell.Y != Selected.Row))
                    MoveSelected(cell);
                if (_selecting) Sel = Norm(_down, Clamp(cell));
                Invalidate();
            }
        }

        void MoveSelected(Point cell)
        {
            // il marcatore occupa la cella (nel gioco diventa vuota): si sposta solo su celle vuote
            if (_l[cell.X, cell.Y] != 0) return;
            int marker = _l[Selected.Col, Selected.Row];
            var rec = Selected;
            _l.Ents.Remove(rec);
            _l[rec.Col, rec.Row] = 0;
            rec.Col = cell.X; rec.Row = cell.Y;
            _l[cell.X, cell.Y] = marker;
            _l.Ents.Add(rec);
            Selected = rec;
            _dragMoved = true;
            _l.Dirty = true;
            Changed();
            Raise(SelectionChanged);
        }

        protected override void OnMouseUp(MouseEventArgs e)
        {
            base.OnMouseUp(e);
            if (_l == null) return;
            if (_painting && Tool == MapTool.Rect)
            {
                var cell = CellAt(e.Location);
                cell.X = Math.Max(0, Math.Min(_l.W - 1, cell.X));
                cell.Y = Math.Max(0, Math.Min(_l.H - 1, cell.Y));
                PushUndo();
                FillRect(Norm(_down, cell), _paintButton == 2);
                Changed();
            }
            if (_dragging && !_dragMoved && _undo.Count > 0) _undo.Pop();     // clic senza spostamento: niente da annullare
            if (_selecting) { _selecting = false; Raise(ClipStateChanged); }
            _painting = false; _dragging = false;
            Invalidate();
        }

        protected override void OnMouseLeave(EventArgs e) { base.OnMouseLeave(e); _hover = new Point(-1, -1); Invalidate(); }

        protected override void OnMouseWheel(MouseEventArgs e)
        {
            base.OnMouseWheel(e);
            var host = Parent as ScrollableControl;
            if (host != null)
            {
                int step = Math.Max(1, Cell);
                int delta = (int)(e.Delta / 120.0 * step * 2);
                int curX = -host.AutoScrollPosition.X;
                int curY = -host.AutoScrollPosition.Y;
                if ((ModifierKeys & Keys.Shift) != 0)
                    host.AutoScrollPosition = new Point(Math.Max(0, curX - delta), curY);
                else
                    host.AutoScrollPosition = new Point(curX, Math.Max(0, curY - delta));
            }
        }

        protected override bool IsInputKey(Keys k) { return k == Keys.Delete || k == Keys.Escape || base.IsInputKey(k); }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            base.OnKeyDown(e);
            if (e.KeyCode == Keys.Escape && PickingStart) { PickingStart = false; Cursor = Cursors.Default; Invalidate(); }
            if (e.KeyCode == Keys.Escape && Tool == MapTool.Select) { if (Pasting) CancelPaste(); else ClearSelection(); }
            if (e.Control && e.KeyCode == Keys.C) { CopySelection(); e.Handled = true; }
            if (e.Control && e.KeyCode == Keys.X) { CutSelection(); e.Handled = true; }
            if (e.Control && e.KeyCode == Keys.V) { Raise(PasteRequested); e.Handled = true; }
            if (e.KeyCode == Keys.Delete && Selected == null && HasSelection) DeleteSelection();
            if (e.KeyCode == Keys.Delete && Selected != null)
            {
                PushUndo();
                SetCell(Selected.Col, Selected.Row, 0);
                Selected = null;
                Changed();
                Raise(SelectionChanged);
            }
        }

        void Changed() { if (_l != null) _l.Dirty = true; Invalidate(); Raise(Edited); }

        /// <summary>Le proprieta' del nemico selezionato sono cambiate nel pannello (per esempio il tipo).</summary>
        public void SelectedTypeChanged(bool bat)
        {
            if (Selected == null) return;
            _l[Selected.Col, Selected.Row] = bat ? _p.Tiles.Bat : _p.Tiles.Goblin;
            Changed();
        }

        public void ScrollIntoView(int c, int r)
        {
            Mark = new Point(c, r);
            var host = Parent as ScrollableControl;
            if (host != null)
            {
                int x = c * Cell - host.ClientSize.Width / 2, y = r * Cell - host.ClientSize.Height / 2;
                host.AutoScrollPosition = new Point(Math.Max(0, x), Math.Max(0, y));
            }
            Invalidate();
        }

        // ------------------------------------------------------------------ disegno
        /// <summary>Piattaforme mobili: tavola alla partenza (piena), all'arrivo (tratteggiata) e freccia del percorso, calcolati come
        /// nel gioco (PlatformSim). Nei livelli normali il gioco non le crea: marcatore barrato.</summary>
        void DrawPlatforms(Graphics g, int cs)
        {
            var list = PlatformSim.Paths(_l, _p.Tiles);
            if (list.Count == 0) return;
            using (var f = new Font("Segoe UI", 7f + _zoom))
            using (var fill = new SolidBrush(Color.FromArgb(90, 0, 255, 255)))
            using (var solid = new Pen(Color.Cyan, 2))
            using (var dash = new Pen(Color.Cyan, 2) { DashStyle = DashStyle.Dash })
            using (var arrow = new Pen(Color.Cyan, 2) { CustomEndCap = new AdjustableArrowCap(4, 4), CustomStartCap = new AdjustableArrowCap(4, 4) })
            using (var bad = new Pen(Color.Red, 3))
                foreach (var p in list)
                {
                    var a = new Rectangle(p.Col * cs, p.Row * cs + cs / 2, 2 * cs, cs / 2);
                    if (!_l.Tall || p.Ignored)
                    {
                        g.DrawLine(bad, a.Left, p.Row * cs, a.Left + cs, (p.Row + 1) * cs);
                        g.DrawLine(bad, a.Left + cs, p.Row * cs, a.Left, (p.Row + 1) * cs);
                        g.DrawString(!_l.Tall ? "solo nei livelli alti" : "max 2 per livello", f, Brushes.Red, a.Left, p.Row * cs - f.Height);
                        continue;
                    }
                    var b = p.Vertical ? new Rectangle(a.X, a.Y + p.Cells * cs, a.Width, a.Height) : new Rectangle(a.X + p.Cells * cs, a.Y, a.Width, a.Height);
                    g.FillRectangle(fill, a);
                    g.DrawRectangle(solid, a);
                    if (p.Cells > 0)
                    {
                        g.DrawRectangle(dash, b);
                        var c0 = new Point(a.X + a.Width / 2, a.Y + a.Height / 2);
                        var c1 = new Point(b.X + b.Width / 2, b.Y + b.Height / 2);
                        g.DrawLine(arrow, c0, c1);
                    }
                    string txt = p.Cells == 0 ? "ferma (nessuna casella libera)" :
                                 p.Cells + (p.Vertical ? (p.Cells == 1 ? " riga" : " righe") : (p.Cells == 1 ? " casella" : " caselle")) +
                                 ((p.Vertical ? p.Cells >= PlatformPath.MaxV : p.Cells >= PlatformPath.MaxH) ? " (max)" : "");
                    g.DrawString(txt, f, p.Cells == 0 ? Brushes.Orange : Brushes.Cyan, b.Right + 2, b.Top - f.Height / 2);
                }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            if (_l == null || _p == null) return;
            var g = e.Graphics;
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            var ts = _p.Tiles;
            int cs = Cell;
            int c0 = Math.Max(0, e.ClipRectangle.Left / cs), c1 = Math.Min(_l.W - 1, e.ClipRectangle.Right / cs);
            int r0 = Math.Max(0, e.ClipRectangle.Top / cs), r1 = Math.Min(_l.H - 1, e.ClipRectangle.Bottom / cs);

            using (var sky = new SolidBrush(ts.Sky))
                g.FillRectangle(sky, c0 * cs, r0 * cs, (c1 - c0 + 1) * cs, (r1 - r0 + 1) * cs);

            using (var solid = new SolidBrush(Color.FromArgb(90, 60, 120, 255)))
            using (var hazard = new SolidBrush(Color.FromArgb(110, 255, 40, 40)))
            using (var liquid = new SolidBrush(Color.FromArgb(90, 0, 200, 255)))
            using (var climb = new SolidBrush(Color.FromArgb(90, 60, 255, 60)))
            using (var item = new Pen(Color.Gold, 2))
            using (var plat = new Pen(Color.Cyan, 3))
                for (int r = r0; r <= r1; r++)
                    for (int c = c0; c <= c1; c++)
                    {
                        int t = _l[c, r];
                        var rc = new Rectangle(c * cs, r * cs, cs, cs);
                        bool drawn = false;
                        if (ShowSprites && (ts.IsEnemy(t) || (t == ts.Start && c == _l.StartX && r == _l.StartY)))
                        {
                            var en = _l.EnemyAt(c, r);
                            var img = t == ts.Start ? _p.HeroSprite : _p.SpriteFor(t, en != null ? en.Sprite : 0);
                            if (img != null) { g.DrawImage(img, rc); drawn = true; }
                        }
                        if (!drawn && t != 0)
                        {
                            if (t < TileSet.MaxIds) g.DrawImage(ts.Images[t], rc);
                            if (!ts.Exists(t)) { g.DrawLine(Pens.Red, rc.Left, rc.Top, rc.Right, rc.Bottom); g.DrawLine(Pens.Red, rc.Right, rc.Top, rc.Left, rc.Bottom); }
                        }
                        if (ShowClasses)
                        {
                            switch (ts.Cls(t))
                            {
                                case TileClass.Solido: case TileClass.Colpibile: g.FillRectangle(solid, rc); break;
                                case TileClass.Pericolo: g.FillRectangle(hazard, rc); break;
                                case TileClass.Liquido: g.FillRectangle(liquid, rc); break;
                                case TileClass.Scalabile: g.FillRectangle(climb, rc); break;
                                case TileClass.Piattaforma: g.DrawLine(plat, rc.Left, rc.Top + 1, rc.Right, rc.Top + 1); break;
                                case TileClass.Oggetto: g.DrawRectangle(item, rc.X + 2, rc.Y + 2, cs - 5, cs - 5); break;
                            }
                        }
                        if (ts.IsEnemy(t) && ShowSprites && t == ts.Bat)
                            using (var f = new Font("Segoe UI", 6.5f * _zoom / 2 + 2))
                                g.DrawString("B", f, Brushes.White, rc.X, rc.Y - 2);
                    }

            if (ShowGrid && _zoom >= 2)
                using (var pen = new Pen(Color.FromArgb(40, 255, 255, 255)))
                {
                    for (int c = c0; c <= c1 + 1; c++) g.DrawLine(pen, c * cs, r0 * cs, c * cs, (r1 + 1) * cs);
                    for (int r = r0; r <= r1 + 1; r++) g.DrawLine(pen, c0 * cs, r * cs, (c1 + 1) * cs, r * cs);
                }

            if (ShowScreens)
                using (var pen = new Pen(Color.FromArgb(150, 255, 200, 0)) { DashStyle = DashStyle.Dash })
                {
                    // larghezza dello schermo = 16 colonne; nei livelli alti la parte di gioco visibile e' 11 righe
                    for (int c = 16; c < _l.W; c += 16) g.DrawLine(pen, c * cs, 0, c * cs, _l.H * cs);
                    int used = _l.UsedWidth();
                    if (used > 0 && used < _l.W)
                        using (var p2 = new Pen(Color.FromArgb(200, 255, 80, 80), 2))
                            g.DrawLine(p2, used * cs, 0, used * cs, _l.H * cs);
                }

            // nemici: riga rossa = escursione reale (simulata con le regole del motore: raggio, muri, bordi), per tutti i nemici;
            // i marcatori senza record usano i valori predefiniti del gioco (pattuglia, raggio illimitato)
            for (int r = 0; r < _l.H; r++)
                for (int c = 0; c < _l.W; c++)
                {
                    if (!ts.IsEnemy(_l[c, r])) continue;
                    var en = _l.EnemyAt(c, r) ?? new EnemyRec { Col = c, Row = r };
                    int xMin, xMax;
                    if (!EnemySim.Extent(_l, ts, en, out xMin, out xMax)) continue;
                    bool sel = Selected != null && Selected.Col == c && Selected.Row == r;
                    float z = cs / 16f;
                    int x0 = (int)(xMin * z), x1 = (int)((xMax + 16) * z), y = r * cs + cs - 1;
                    using (var pen = new Pen(sel ? Color.Red : Color.FromArgb(210, 230, 30, 30), sel ? 3 : 2))
                    {
                        g.DrawLine(pen, x0, y, x1, y);
                        g.DrawLine(pen, x0, y - 4, x0, y + 1);
                        g.DrawLine(pen, x1, y - 4, x1, y + 1);
                    }
                }

            // nemico selezionato: raggio impostato (se piu' largo dell'escursione reale, tratteggio arancione) e rilevamento
            foreach (var en in _l.Ents)
            {
                if (!_l.Inside(en.Col, en.Row)) continue;
                bool sel = en == Selected;
                var rc = new Rectangle(en.Col * cs, en.Row * cs, cs, cs);
                int cx = rc.X + cs / 2, cy = rc.Y + cs / 2;
                if (sel && en.Range > 0 && _l[en.Col, en.Row] != ts.Bat)
                    using (var pen = new Pen(Color.Orange, 1) { DashStyle = DashStyle.Dash })
                    {
                        int y = rc.Bottom - 5;
                        g.DrawLine(pen, cx - en.Range * cs, y, cx + en.Range * cs, y);
                    }
                if (sel)
                {
                    var det = new Rectangle(cx - en.Detect * cs, cy - en.Detect * cs, 2 * en.Detect * cs, 2 * en.Detect * cs);
                    using (var fill = new SolidBrush(Color.FromArgb(28, 255, 255, 0))) g.FillEllipse(fill, det);
                    using (var pen = new Pen(Color.Yellow, 2) { DashStyle = DashStyle.Dash }) g.DrawEllipse(pen, det);
                    using (var pen = new Pen(Color.Yellow, 2)) g.DrawRectangle(pen, rc.X + 1, rc.Y + 1, cs - 2, cs - 2);
                }
            }

            if (ShowPlatforms) DrawPlatforms(g, cs);

            // moneta bonus: compare nella cella della prima moneta trovata dal motore (LevelCheck.BonusCoin)
            if (ShowBonus)
            {
                var bc = LevelCheck.BonusCoin(_l, ts);
                bool manual = _l.BonusRec != null;
                if (manual && bc == null && _l.Inside(_l.BonusRec.Col, _l.BonusRec.Row))
                    bc = new Point(_l.BonusRec.Col, _l.BonusRec.Row);   // posizionata ma senza monete: si mostra lo stesso (la verifica avvisa)
                if (bc != null)
                {
                    var rb = new Rectangle(bc.Value.X * cs - cs / 4, bc.Value.Y * cs - cs / 4, cs + cs / 2, cs + cs / 2);
                    using (var pen = new Pen(Color.Gold, 3)) g.DrawEllipse(pen, rb);
                    using (var pen = new Pen(Color.FromArgb(160, 120, 60, 0), 1)) g.DrawEllipse(pen, rb.X + 2, rb.Y + 2, rb.Width - 4, rb.Height - 4);
                    using (var f = new Font("Arial", Math.Max(7f, cs / 3f), FontStyle.Bold))
                    {
                        string txt = manual ? "BONUS" : "BONUS (auto)";
                        var sz = g.MeasureString(txt, f);
                        float tx = bc.Value.X * cs + cs / 2f - sz.Width / 2, ty = rb.Bottom;
                        using (var bg = new SolidBrush(Color.FromArgb(170, 0, 0, 0))) g.FillRectangle(bg, tx, ty, sz.Width, sz.Height);
                        g.DrawString(txt, f, Brushes.Gold, tx, ty);
                    }
                }
            }

            // partenza (intestazione = portale): l'eroe disegnato davanti al portale e il riquadro verde
            if (_l.Inside(_l.StartX, _l.StartY))
            {
                var rs = new Rectangle(_l.StartX * cs, _l.StartY * cs, cs, cs);
                if (ShowSprites && _p.HeroSprite != null && _l[_l.StartX, _l.StartY] != ts.Start) g.DrawImage(_p.HeroSprite, rs);
                using (var pen = new Pen(Color.Lime, 2))
                    g.DrawRectangle(pen, rs.X + 1, rs.Y + 1, cs - 2, cs - 2);
            }

            if (ShowRoute && Route != null && Route.Count > 0)
                using (var pen = new Pen(Color.FromArgb(220, 255, 0, 255), 2) { DashStyle = DashStyle.Dash })
                {
                    var pts = new List<Point> { new Point(_l.StartX * cs + cs / 2, _l.StartY * cs + cs / 2) };
                    pts.AddRange(Route.Select(s => new Point(s.Col * cs + cs / 2, s.Row * cs + cs / 2)));
                    g.DrawLines(pen, pts.ToArray());
                }

            if (Mark.X >= 0)
                using (var pen = new Pen(Color.Red, 3))
                    g.DrawRectangle(pen, Mark.X * cs - 2, Mark.Y * cs - 2, cs + 4, cs + 4);

            // selezione
            if (Tool == MapTool.Select && !Sel.IsEmpty)
            {
                var rs = new Rectangle(Sel.X * cs, Sel.Y * cs, Sel.Width * cs, Sel.Height * cs);
                using (var fill = new SolidBrush(Color.FromArgb(50, 80, 160, 255))) g.FillRectangle(fill, rs);
                using (var pen = new Pen(Color.Yellow, 2) { DashStyle = DashStyle.Dash }) g.DrawRectangle(pen, rs.X + 1, rs.Y + 1, rs.Width - 2, rs.Height - 2);
            }

            // anteprima del pennello / rettangolo / blocco da incollare
            if (_hover.X >= 0 && _l.Inside(_hover.X, _hover.Y))
            {
                bool paste = Tool == MapTool.Select && Pasting && Clip != null;
                int[,] pv = paste ? Clip.Tiles : Tool == MapTool.Pencil && !_painting ? Brush : null;
                Rectangle rc;
                if (_painting && Tool == MapTool.Rect) { var n = Norm(_down, _hover); rc = new Rectangle(n.X * cs, n.Y * cs, n.Width * cs, n.Height * cs); }
                else if (Tool == MapTool.Pencil || paste) rc = new Rectangle(_hover.X * cs, _hover.Y * cs, (paste ? Clip.W : Brush.GetLength(1)) * cs, (paste ? Clip.H : Brush.GetLength(0)) * cs);
                else rc = new Rectangle(_hover.X * cs, _hover.Y * cs, cs, cs);
                if (pv != null)
                {
                    var ia = new System.Drawing.Imaging.ImageAttributes();
                    var cm = new System.Drawing.Imaging.ColorMatrix { Matrix33 = 0.6f };
                    ia.SetColorMatrix(cm);
                    for (int y = 0; y < pv.GetLength(0); y++)
                        for (int x = 0; x < pv.GetLength(1); x++)
                        {
                            int t = pv[y, x];
                            if (t <= 0 || t >= TileSet.MaxIds) continue;
                            g.DrawImage(ts.Images[t], new Rectangle(rc.X + x * cs, rc.Y + y * cs, cs, cs), 0, 0, 16, 16, GraphicsUnit.Pixel, ia);
                        }
                }
                using (var pen = new Pen(PickingStart ? Color.Lime : paste ? Color.Cyan : Color.White, 1) { DashStyle = DashStyle.Dash })
                    g.DrawRectangle(pen, rc.X, rc.Y, rc.Width - 1, rc.Height - 1);
            }

            if (_showIds) DrawIds(g, cs, c0, c1, r0, r1);
        }

        /// <summary>Numero del tile (id del tileset, quello scritto nel .lvl) al centro di ogni cella non vuota, anche dei marcatori
        /// disegnati con lo sprite (nemici, partenza).</summary>
        void DrawIds(Graphics g, int cs, int c0, int c1, int r0, int r1)
        {
            var old = g.TextRenderingHint;
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;
            using (var f = new Font("Segoe UI", Math.Max(6f, cs * 0.32f), FontStyle.Bold, GraphicsUnit.Pixel))
            using (var bg = new SolidBrush(Color.FromArgb(185, 0, 0, 0)))
            using (var sf = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center })
                for (int r = r0; r <= r1; r++)
                    for (int c = c0; c <= c1; c++)
                    {
                        int t = _l[c, r];
                        if (t == 0) continue;
                        string s = t.ToString();
                        var sz = g.MeasureString(s, f);
                        var box = new RectangleF(c * cs + (cs - sz.Width) / 2, r * cs + (cs - sz.Height) / 2, sz.Width, sz.Height);
                        g.FillRectangle(bg, box);
                        g.DrawString(s, f, _p.Tiles.Exists(t) ? Brushes.White : Brushes.Red, new RectangleF(c * cs, r * cs, cs, cs), sf);
                    }
            g.TextRenderingHint = old;
        }
    }
}
