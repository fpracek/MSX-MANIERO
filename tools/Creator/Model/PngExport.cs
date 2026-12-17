using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;

namespace IlManiero.Creator.Model
{
    /// <summary>Un'immagine 16x16 da esportare: nome del file (senza estensione) e indici della palette del gioco.</summary>
    public class PngItem
    {
        public string Name;
        public byte[] Px;
    }

    /// <summary>
    /// Esportazione in PNG di tile e sprite: un'immagine per file, oppure tutte in un foglio (16 per riga, in ordine di id).
    /// I PNG sono indicizzati a 16 colori con la palette del gioco, nello stesso ordine; il colore 0 puo' essere trasparente.
    /// Si esportano i pixel in memoria, quindi anche le modifiche non ancora salvate.
    /// </summary>
    public static class PngExport
    {
        public const int Size = 16, PerRow = 16;
        public static readonly int[] Scales = { 1, 2, 4, 8 };

        public static List<PngItem> Tiles(TileSet t)
        {
            return Enumerable.Range(0, t.Count).Select(i => new PngItem { Name = FileName(i, 3, t.Info[i].Key), Px = t.Pix[i] }).ToList();
        }

        /// <summary>Frame come li disegna il gioco (con i pixel neri aggiunti dal motore).</summary>
        public static List<PngItem> Sprites(SwSpriteSet s)
        {
            return s.Frames.Select(f => new PngItem { Name = FileName(f.Index, 2, f.Name), Px = SwSpriteSet.Pad(f.Px) }).ToList();
        }

        static string FileName(int id, int digits, string name)
        {
            var bad = Path.GetInvalidFileNameChars();
            name = new string((name ?? "").Select(c => bad.Contains(c) ? '_' : c).ToArray());
            return id.ToString("D" + digits) + (name.Length > 0 ? "_" + name : "");
        }

        /// <summary>Immagine indicizzata a 4 bit con le figure in fila, cols per riga, ingrandite scale volte.</summary>
        public static Bitmap Render(IList<PngItem> items, Color[] pal, bool transparent0, int scale, int cols)
        {
            if (items.Count == 0) throw new ArgumentException("niente da esportare");
            int rows = (items.Count + cols - 1) / cols, w = cols * Size, h = rows * Size;
            var bmp = new Bitmap(w * scale, h * scale, PixelFormat.Format4bppIndexed);
            var p = bmp.Palette;
            for (int i = 0; i < p.Entries.Length; i++) p.Entries[i] = i < pal.Length ? Color.FromArgb(i == 0 && transparent0 ? 0 : 255, pal[i]) : Color.Black;
            bmp.Palette = p;
            var bd = bmp.LockBits(new Rectangle(0, 0, bmp.Width, bmp.Height), ImageLockMode.WriteOnly, PixelFormat.Format4bppIndexed);
            try
            {
                var line = new byte[Math.Abs(bd.Stride)];
                for (int y = 0; y < bmp.Height; y++)
                {
                    Array.Clear(line, 0, line.Length);
                    int sy = y / scale;
                    for (int x = 0; x < bmp.Width; x++)
                    {
                        int sx = x / scale, id = (sy / Size) * cols + sx / Size;
                        if (id >= items.Count) break;
                        int v = items[id].Px[(sy % Size) * Size + sx % Size] & 15;
                        line[x >> 1] |= (byte)((x & 1) == 0 ? v << 4 : v);
                    }
                    Marshal.Copy(line, 0, bd.Scan0 + y * bd.Stride, line.Length);
                }
            }
            finally { bmp.UnlockBits(bd); }
            return bmp;
        }

        public static void SaveOne(PngItem item, Color[] pal, bool transparent0, int scale, string path)
        {
            using (var b = Render(new[] { item }, pal, transparent0, scale, 1)) b.Save(path, ImageFormat.Png);
        }

        public static void SaveSheet(IList<PngItem> items, Color[] pal, bool transparent0, int scale, string path)
        {
            using (var b = Render(items, pal, transparent0, scale, PerRow)) b.Save(path, ImageFormat.Png);
        }

        public static void SaveEach(IList<PngItem> items, Color[] pal, bool transparent0, int scale, string dir)
        {
            Directory.CreateDirectory(dir);
            foreach (var i in items) SaveOne(i, pal, transparent0, scale, Path.Combine(dir, i.Name + ".png"));
        }

        /// <summary>Tutto in una cartella (riga di comando --export): tiles.png, sprite.png e le cartelle tile e sprite.</summary>
        public static string SaveAll(Project p, string dir, int scale)
        {
            Directory.CreateDirectory(dir);
            var log = new List<string>();
            if (p.Tiles.Editable)
            {
                var t = Tiles(p.Tiles);
                SaveSheet(t, p.Tiles.Pal, false, scale, Path.Combine(dir, "tiles.png"));
                SaveEach(t, p.Tiles.Pal, false, scale, Path.Combine(dir, "tile"));
                log.Add(t.Count + " tile");
            }
            else throw new InvalidDataException("assets/tiles.bin manca: tile non esportabili");
            if (p.Sprites.Loaded)
            {
                var s = Sprites(p.Sprites);
                SaveSheet(s, p.Tiles.Pal, true, scale, Path.Combine(dir, "sprite.png"));
                SaveEach(s, p.Tiles.Pal, true, scale, Path.Combine(dir, "sprite"));
                log.Add(s.Count + " sprite");
            }
            else throw new InvalidDataException("sprite non letti: " + string.Join("; ", p.Sprites.Errors));
            return "Esportati " + string.Join(" e ", log) + " in " + dir + " (scala " + scale + "x)";
        }
    }
}
