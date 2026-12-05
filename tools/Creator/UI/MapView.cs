using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Linq;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    public enum MapTool { Pencil, Rect, Fill, Picker, Eraser, Enemies, Start }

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
        public bool ShowGrid = true, ShowClasses, ShowSprites = true, ShowRoute, ShowScreens = true;
        public List<Step> Route;
        public EnemyRec Selected;
        public EnemyRec NewEnemy = new EnemyRec();     // valori dei nemici nuovi
        public bool NewEnemyIsBat;
        public Point Mark = new Point(-1, -1);          // cella evidenziata (verifica)

        readonly Stack<Level.Snap> _undo = new Stack<Level.Snap>(), _redo = new Stack<Level.Snap>();
        Point _down = new Point(-1, -1), _hover = new Point(-1, -1);
        bool _painting, _dragging, _dragMoved;
        int _paintButton;

        public event EventHandler Edited, SelectionChanged;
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
        /// <summary>Scrive un tile tenendo coerenti nemici (record) e partenza (tile START = intestazione).</summary>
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
            {
                for (int i = 0; i < _l.Tiles.Length; i++) if (_l.Tiles[i] == ts.Start) _l.Tiles[i] = 0;
                _l.StartX = c; _l.StartY = r;
            }
            _l[c, r] = t;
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
                    if (_p.Tiles.IsEnemy(_l[cell.X, cell.Y])) SetCell(cell.X, cell.Y, 0);
                    SetCell(cell.X, cell.Y, _p.Tiles.Start);
                    Changed();
                    break;
                case MapTool.Enemies:
                    EnemyDown(cell, e.Button);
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
                if (t == ts.Start) return;
                PushUndo();
                SetCell(cell.X, cell.Y, NewEnemyIsBat ? ts.Bat : ts.Goblin);
                Selected = _l.EnemyAt(cell.X, cell.Y);
                Changed();
            }
            Raise(SelectionChanged);
        }

        int CountEnemies() { return _l.Tiles.Count(x => _p.Tiles.IsEnemy(x)); }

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
                        if (ShowSprites && (ts.IsEnemy(t) || t == ts.Start))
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
                    using (var pen = new Pen(Color.FromArgb(160, 255, 255, 0)) { DashStyle = DashStyle.Dot })
                        g.DrawEllipse(pen, cx - en.Detect * cs, cy - en.Detect * cs, 2 * en.Detect * cs, 2 * en.Detect * cs);
                    using (var pen = new Pen(Color.Yellow, 2)) g.DrawRectangle(pen, rc.X + 1, rc.Y + 1, cs - 2, cs - 2);
                }
            }

            // partenza (intestazione)
            if (_l.Inside(_l.StartX, _l.StartY))
                using (var pen = new Pen(Color.Lime, 2))
                    g.DrawRectangle(pen, _l.StartX * cs + 1, _l.StartY * cs + 1, cs - 2, cs - 2);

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

            // anteprima del pennello / rettangolo
            if (_hover.X >= 0 && _l.Inside(_hover.X, _hover.Y))
            {
                Rectangle rc;
                if (_painting && Tool == MapTool.Rect) { var n = Norm(_down, _hover); rc = new Rectangle(n.X * cs, n.Y * cs, n.Width * cs, n.Height * cs); }
                else if (Tool == MapTool.Pencil) rc = new Rectangle(_hover.X * cs, _hover.Y * cs, Brush.GetLength(1) * cs, Brush.GetLength(0) * cs);
                else rc = new Rectangle(_hover.X * cs, _hover.Y * cs, cs, cs);
                if (Tool == MapTool.Pencil && !_painting)
                {
                    var ia = new System.Drawing.Imaging.ImageAttributes();
                    var cm = new System.Drawing.Imaging.ColorMatrix { Matrix33 = 0.6f };
                    ia.SetColorMatrix(cm);
                    for (int y = 0; y < Brush.GetLength(0); y++)
                        for (int x = 0; x < Brush.GetLength(1); x++)
                        {
                            int t = Brush[y, x];
                            if (t <= 0 || t >= TileSet.MaxIds) continue;
                            g.DrawImage(ts.Images[t], new Rectangle(rc.X + x * cs, rc.Y + y * cs, cs, cs), 0, 0, 16, 16, GraphicsUnit.Pixel, ia);
                        }
                }
                using (var pen = new Pen(PickingStart ? Color.Lime : Color.White, 1) { DashStyle = DashStyle.Dash })
                    g.DrawRectangle(pen, rc.X, rc.Y, rc.Width - 1, rc.Height - 1);
            }
        }
    }
}
