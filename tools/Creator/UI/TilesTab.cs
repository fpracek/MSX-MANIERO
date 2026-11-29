using System.Drawing;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    /// <summary>Scheda "Tile" (sola lettura): catalogo dei tile del gioco con classe di collisione e descrizione.
    /// Il tileset si cambia con tools/gen_tiles.py (e tools/gen_maniero.py per l'arte del Maniero).</summary>
    public class TilesTab : TabPage
    {
        readonly ListView _list = new ListView { Dock = DockStyle.Fill, View = View.Details, FullRowSelect = true, GridLines = true };
        readonly ImageList _imgs = new ImageList { ImageSize = new Size(32, 32), ColorDepth = ColorDepth.Depth32Bit };

        public TilesTab()
        {
            Text = "Tile";
            _list.SmallImageList = _imgs;
            _list.Columns.Add("id", 70);
            _list.Columns.Add("T_", 90);
            _list.Columns.Add("nome", 170);
            _list.Columns.Add("classe", 100);
            _list.Columns.Add("categoria", 100);
            _list.Columns.Add("descrizione", 520);
            Controls.Add(_list);
            Controls.Add(new Label
            {
                Dock = DockStyle.Top, Height = 40, Padding = new Padding(6),
                Text = "Tile del gioco (assets/tiles.png, tileset.inc, catalog.json), sola lettura: si rigenerano con tools/gen_tiles.py.\r\n" +
                       "Classi: Solido e Colpibile = muro/pavimento, Piattaforma = si attraversa da sotto, Scalabile = scala, Marcatore = partenza, nemici, uscita (logica del motore)."
            });
        }

        public void SetProject(Project p)
        {
            _list.BeginUpdate();
            _list.Items.Clear();
            _imgs.Images.Clear();
            for (int i = 0; i < p.Tiles.Count; i++)
            {
                var b = new Bitmap(32, 32);
                using (var g = Graphics.FromImage(b))
                {
                    g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.NearestNeighbor;
                    g.PixelOffsetMode = System.Drawing.Drawing2D.PixelOffsetMode.Half;
                    g.DrawImage(p.Tiles.Images[i], new Rectangle(0, 0, 32, 32));
                }
                _imgs.Images.Add(b);
                var t = p.Tiles.Info[i];
                _list.Items.Add(new ListViewItem(new[] { t.Id.ToString(), t.Key, t.Name, t.Class.ToString(), t.Category, t.Description }, i));
            }
            _list.EndUpdate();
        }
    }
}
