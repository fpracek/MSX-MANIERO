using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    /// <summary>Foglio dei tile (assets/tiles.png): clic = un tile, trascinamento = blocco di tile come pennello.</summary>
    public class TilePalette : Control
    {
        TileSet _ts;
        const int Z = 2, C = 16 * Z;
        Point _a = new Point(1, 0), _b = new Point(1, 0);
        bool _drag;
        int _hover = -1;
        readonly ToolTip _tip = new ToolTip { InitialDelay = 300 };

        public event EventHandler<int[,]> BrushChosen;
        public event EventHandler<int> HoverTile;

        public TilePalette()
        {
            DoubleBuffered = true;
            Size = new Size(TileSet.PerRow * C + 1, (TileSet.LevelIds / TileSet.PerRow) * C + 1);
        }

        public void SetTiles(TileSet ts) { _ts = ts; Invalidate(); }

        /// <summary>Evidenzia un tile scelto altrove (contagocce).</summary>
        public void Select(int t)
        {
            _a = _b = new Point(t % TileSet.PerRow, t / TileSet.PerRow);
            Invalidate();
        }

        public void ClearSelection() { _a = _b = new Point(-1, -1); Invalidate(); }

        Point CellAt(Point p)
        {
            return new Point(Math.Max(0, Math.Min(TileSet.PerRow - 1, p.X / C)), Math.Max(0, Math.Min(TileSet.LevelIds / TileSet.PerRow - 1, p.Y / C)));
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (e.Button != MouseButtons.Left) return;
            _a = _b = CellAt(e.Location);
            _drag = true;
            Invalidate();
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            base.OnMouseMove(e);
            var c = CellAt(e.Location);
            if (_drag && c != _b) { _b = c; Invalidate(); }
            int t = c.Y * TileSet.PerRow + c.X;
            if (t != _hover && _ts != null)
            {
                _hover = t;
                var i = _ts.Info[t];
                _tip.SetToolTip(this, i.Id + "  " + i.Name + (i.Key.Length > 0 ? "  (T_" + i.Key + ")" : "") + "\nclasse: " + i.Class +
                                (i.Description.Length > 0 ? "\n" + i.Description : ""));
                if (HoverTile != null) HoverTile(this, t);
            }
        }

        protected override void OnMouseUp(MouseEventArgs e)
        {
            base.OnMouseUp(e);
            if (!_drag) return;
            _drag = false;
            int x0 = Math.Min(_a.X, _b.X), y0 = Math.Min(_a.Y, _b.Y), w = Math.Abs(_a.X - _b.X) + 1, h = Math.Abs(_a.Y - _b.Y) + 1;
            var brush = new int[h, w];
            for (int y = 0; y < h; y++)
                for (int x = 0; x < w; x++)
                {
                    int t = (y0 + y) * TileSet.PerRow + x0 + x;
                    brush[y, x] = _ts != null && _ts.Exists(t) ? t : 0;
                }
            if (BrushChosen != null) BrushChosen(this, brush);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            if (_ts == null) return;
            var g = e.Graphics;
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            int sh = (TileSet.LevelIds / TileSet.PerRow) * TileSet.Size;
            g.DrawImage(_ts.Sheet, new Rectangle(0, 0, _ts.Sheet.Width * Z, sh * Z), new Rectangle(0, 0, _ts.Sheet.Width, sh), GraphicsUnit.Pixel);
            using (var hatch = new HatchBrush(HatchStyle.BackwardDiagonal, Color.FromArgb(120, 120, 120), Color.FromArgb(50, 50, 50)))
                for (int t = _ts.Count; t < TileSet.LevelIds; t++)
                    g.FillRectangle(hatch, (t % TileSet.PerRow) * C, (t / TileSet.PerRow) * C, C, C);
            using (var pen = new Pen(Color.FromArgb(50, 255, 255, 255)))
            {
                for (int x = 0; x <= TileSet.PerRow; x++) g.DrawLine(pen, x * C, 0, x * C, Height);
                for (int y = 0; y <= TileSet.LevelIds / TileSet.PerRow; y++) g.DrawLine(pen, 0, y * C, Width, y * C);
            }
            if (_a.X >= 0)
            {
                int x0 = Math.Min(_a.X, _b.X), y0 = Math.Min(_a.Y, _b.Y), w = Math.Abs(_a.X - _b.X) + 1, h = Math.Abs(_a.Y - _b.Y) + 1;
                using (var pen = new Pen(Color.Yellow, 2))
                    g.DrawRectangle(pen, x0 * C + 1, y0 * C + 1, w * C - 2, h * C - 2);
            }
        }
    }
}
