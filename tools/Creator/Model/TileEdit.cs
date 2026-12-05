using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Web.Script.Serialization;

namespace IlManiero.Creator.Model
{
    /// <summary>
    /// Tile Studio: modifica dei pixel dei tile del gioco.
    /// I pixel (indici 0..15 della palette, 0 = cielo) si leggono da assets/tiles.bin (128 byte per tile, pixel sinistro nel
    /// nibble alto) e la palette da assets/palette.bin (formato registro MSX2). Il salvataggio riscrive tiles.bin, tiles.png,
    /// tiles_seg.bin / tiles_seg2.bin / tiles_seg3.bin (segmenti 5, 7, 8 della ROM) e aggiorna gli stessi segmenti delle ROM
    /// gia' compilate (dist/manor.rom, src/editor.rom, src/editor_test.rom), senza ricompilare.
    /// I tile modificati si annotano in assets/tile_edits.json, che tools/gen_tiles.py riapplica: rigenerare il tileset non
    /// cancella le modifiche.
    /// </summary>
    public partial class TileSet
    {
        public const int Bytes = 128, SegSize = 8192, Colors = 16;
        public static readonly int[] TileSegments = { 5, 7, 8 };
        static readonly string[] SegFiles = { "tiles_seg.bin", "tiles_seg2.bin", "tiles_seg3.bin" };

        /// <summary>Pixel di ogni tile: 256 indici di palette (riga per riga).</summary>
        public byte[][] Pix = new byte[MaxIds][];
        /// <summary>Palette del gioco (16 colori, 3 bit per canale come l'MSX2).</summary>
        public Color[] Pal = new Color[Colors];
        /// <summary>Pixel originali (prima di ogni modifica del Tile Studio) dei tile modificati.</summary>
        public readonly Dictionary<int, byte[]> Orig = new Dictionary<int, byte[]>();
        /// <summary>Ci sono modifiche ai tile non ancora salvate.</summary>
        public bool Dirty;
        /// <summary>I pixel vengono da tiles.bin (se manca, da tiles.png: si puo' guardare ma non salvare).</summary>
        public bool Editable;

        public static string EditsFile(string root) { return Path.Combine(root, "assets", "tile_edits.json"); }

        void LoadPixels(string root)
        {
            string palf = Path.Combine(root, "assets", "palette.bin");
            if (File.Exists(palf) && new FileInfo(palf).Length >= Colors * 2)
            {
                var pb = File.ReadAllBytes(palf);
                for (int i = 0; i < Colors; i++)
                {
                    int r = (pb[i * 2] >> 4) & 7, b = pb[i * 2] & 7, g = pb[i * 2 + 1] & 7;
                    Pal[i] = Color.FromArgb(r * 255 / 7, g * 255 / 7, b * 255 / 7);
                }
            }
            else
                for (int i = 0; i < Colors; i++) Pal[i] = Color.FromArgb(i * 17, i * 17, i * 17);

            string binf = Path.Combine(root, "assets", "tiles.bin");
            byte[] bin = File.Exists(binf) ? File.ReadAllBytes(binf) : new byte[0];
            Editable = bin.Length >= Count * Bytes && Count > 0;
            for (int id = 0; id < MaxIds; id++)
            {
                var px = new byte[Size * Size];
                if (id < Count && Editable)
                    for (int k = 0; k < Bytes; k++)
                    {
                        px[k * 2] = (byte)(bin[id * Bytes + k] >> 4);
                        px[k * 2 + 1] = (byte)(bin[id * Bytes + k] & 15);
                    }
                else if (id < Count)
                    for (int y = 0; y < Size; y++)
                        for (int x = 0; x < Size; x++) px[y * Size + x] = Nearest(Images[id].GetPixel(x, y));
                Pix[id] = px;
            }
            if (Editable) Sky = Pal[0];

            string ef = EditsFile(root);
            if (File.Exists(ef))
            {
                try
                {
                    var d = new JavaScriptSerializer().Deserialize<Dictionary<string, object>>(File.ReadAllText(ef));
                    object list;
                    if (d.TryGetValue("tiles", out list) && list is System.Collections.ArrayList)
                        foreach (Dictionary<string, object> e in (System.Collections.ArrayList)list)
                        {
                            int id = Convert.ToInt32(e["id"]);
                            object o;
                            if (id >= 0 && id < Count && e.TryGetValue("orig", out o)) Orig[id] = FromRows(o);
                        }
                }
                catch { }
            }
        }

        byte Nearest(Color c)
        {
            int best = 0, bd = int.MaxValue;
            for (int i = 0; i < Colors; i++)
            {
                int dr = c.R - Pal[i].R, dg = c.G - Pal[i].G, db = c.B - Pal[i].B, dd = dr * dr + dg * dg + db * db;
                if (dd < bd) { bd = dd; best = i; }
            }
            return (byte)best;
        }

        static byte[] FromRows(object rows)
        {
            var px = new byte[Size * Size];
            var list = ((System.Collections.ArrayList)rows).Cast<object>().Select(Convert.ToString).ToList();
            if (list.Count != Size) throw new InvalidDataException("tile_edits.json: servono 16 righe");
            for (int y = 0; y < Size; y++)
            {
                if (list[y].Length != Size) throw new InvalidDataException("tile_edits.json: servono 16 pixel per riga");
                for (int x = 0; x < Size; x++) px[y * Size + x] = (byte)Convert.ToInt32(list[y][x].ToString(), 16);
            }
            return px;
        }

        static string Rows(byte[] px)
        {
            var sb = new StringBuilder("[");
            for (int y = 0; y < Size; y++)
            {
                sb.Append(y == 0 ? "\"" : ", \"");
                for (int x = 0; x < Size; x++) sb.Append("0123456789abcdef"[px[y * Size + x] & 15]);
                sb.Append('"');
            }
            return sb.Append(']').ToString();
        }

        /// <summary>Un tile e' stato cambiato rispetto all'originale (quello generato da tools/gen_tiles.py).</summary>
        public bool IsEdited(int id) { byte[] o; return Orig.TryGetValue(id, out o) && !o.SequenceEqual(Pix[id]); }

        public IEnumerable<int> EditedIds { get { return Orig.Keys.Where(IsEdited).OrderBy(i => i); } }

        /// <summary>Nuovi pixel di un tile: aggiorna subito immagini e foglio (mappa e tavolozza li vedono), da salvare.</summary>
        public void SetPixels(int id, byte[] px)
        {
            if (id < 0 || id >= Count || px == null || px.Length != Size * Size) return;
            if (px.SequenceEqual(Pix[id])) return;
            if (!Orig.ContainsKey(id)) Orig[id] = (byte[])Pix[id].Clone();
            Pix[id] = (byte[])px.Clone();
            Render(id);
            Dirty = true;
        }

        /// <summary>Ridisegna Images[id] e la sua cella del foglio dai pixel.</summary>
        public void Render(int id)
        {
            var img = Images[id];
            for (int y = 0; y < Size; y++)
                for (int x = 0; x < Size; x++)
                {
                    var c = Pal[Pix[id][y * Size + x] & 15];
                    img.SetPixel(x, y, c);
                    Sheet.SetPixel((id % PerRow) * Size + x, (id / PerRow) * Size + y, c);
                }
        }

        /// <summary>Dati SCREEN 5 dei tile 0..Count-1 (128 byte per tile).</summary>
        public byte[] Encode()
        {
            var data = new byte[Count * Bytes];
            for (int id = 0; id < Count; id++)
                for (int k = 0; k < Bytes; k++)
                    data[id * Bytes + k] = (byte)((Pix[id][k * 2] << 4) | (Pix[id][k * 2 + 1] & 15));
            return data;
        }

        /// <summary>I tre segmenti della ROM (8 KB = 64 tile ciascuno, riempiti con 0xFF come tools/gen_tiles.py).</summary>
        public byte[][] Segments()
        {
            var data = Encode();
            var segs = new byte[SegFiles.Length][];
            for (int k = 0; k < segs.Length; k++)
            {
                segs[k] = Enumerable.Repeat((byte)0xFF, SegSize).ToArray();
                int off = k * SegSize, n = Math.Max(0, Math.Min(SegSize, data.Length - off));
                if (n > 0) Array.Copy(data, off, segs[k], 0, n);
            }
            return segs;
        }

        /// <summary>
        /// Salva i tile: tiles.bin, tiles_seg*.bin, tiles.png, tile_edits.json e i segmenti 5/7/8 delle ROM compilate.
        /// Una ROM si aggiorna solo se i suoi segmenti dei tile sono uguali ai tiles_seg*.bin di prima del salvataggio
        /// (cioe' e' stata compilata con questo tileset); le altre vanno ricompilate (sh src/build.sh). Restituisce il resoconto.
        /// </summary>
        public string Save(string root)
        {
            if (!Editable) throw new InvalidOperationException("assets/tiles.bin manca o e' troppo corto: rigenerarlo con tools/gen_tiles.py");
            string assets = Path.Combine(root, "assets");
            var before = SegFiles.Select(f => { string p = Path.Combine(assets, f); return File.Exists(p) ? File.ReadAllBytes(p) : null; }).ToArray();
            var segs = Segments();

            File.WriteAllBytes(Path.Combine(assets, "tiles.bin"), Encode());
            for (int k = 0; k < SegFiles.Length; k++) File.WriteAllBytes(Path.Combine(assets, SegFiles[k]), segs[k]);
            SavePng(Path.Combine(assets, "tiles.png"));
            int edited = SaveEdits(root);

            var sb = new StringBuilder();
            sb.Append("Tile salvati (" + edited + " modificati rispetto a gen_tiles.py)");
            var done = new List<string>(); var stale = new List<string>();
            string src = Project.SrcDir(root);
            foreach (var rom in new[] { Project.GameRom(root), Path.Combine(src, "editor.rom"), Path.Combine(src, "editor_test.rom") }.Distinct())
            {
                if (!File.Exists(rom)) continue;
                var data = File.ReadAllBytes(rom);
                string rel = rom.Substring(root.Length).TrimStart('\\', '/');
                bool ok = data.Length >= (TileSegments.Max() + 1) * SegSize;
                for (int k = 0; ok && k < TileSegments.Length; k++)
                {
                    var cur = new byte[SegSize];
                    Array.Copy(data, TileSegments[k] * SegSize, cur, 0, SegSize);
                    if (before[k] == null || !cur.SequenceEqual(before[k])) ok = false;
                }
                if (!ok) { stale.Add(rel); continue; }
                for (int k = 0; k < TileSegments.Length; k++) Array.Copy(segs[k], 0, data, TileSegments[k] * SegSize, SegSize);
                File.WriteAllBytes(rom, data);
                done.Add(rel);
            }
            if (done.Count > 0) sb.Append("; aggiornate " + string.Join(", ", done));
            if (stale.Count > 0) sb.Append("; da ricompilare (sh src/build.sh): " + string.Join(", ", stale));
            Dirty = false;
            return sb.ToString();
        }

        /// <summary>assets/tile_edits.json: un record per tile modificato (pixel nuovi e originali, 16 righe di 16 cifre esadecimali).
        /// Senza tile modificati il file si cancella. Restituisce il numero di tile modificati.</summary>
        int SaveEdits(string root)
        {
            string f = EditsFile(root);
            var ids = EditedIds.ToList();
            foreach (var id in Orig.Keys.ToList()) if (!ids.Contains(id)) Orig.Remove(id);
            if (ids.Count == 0) { if (File.Exists(f)) File.Delete(f); return 0; }
            var sb = new StringBuilder();
            sb.Append("{\n \"info\": \"Tile modificati con il Creator (Tile Studio). tools/gen_tiles.py li riapplica dopo aver generato il tileset. " +
                      "Pixel = indici della palette (0 = cielo), una stringa per riga.\",\n \"tiles\": [\n");
            for (int i = 0; i < ids.Count; i++)
            {
                int id = ids[i];
                sb.AppendFormat("  {{\"id\": {0}, \"key\": \"{1}\", \"name\": \"{2}\",\n   \"pixels\": {3},\n   \"orig\": {4}}}{5}\n",
                    id, Info[id].Key, Info[id].Name.Replace("\\", "\\\\").Replace("\"", "\\\""), Rows(Pix[id]), Rows(Orig[id]), i < ids.Count - 1 ? "," : "");
            }
            sb.Append(" ]\n}\n");
            File.WriteAllText(f, sb.ToString(), new UTF8Encoding(false));
            return ids.Count;
        }

        /// <summary>tiles.png come lo scrive gen_tiles.py: indicizzato, 16 tile per riga, palette del gioco.</summary>
        public void SavePng(string path)
        {
            int rows = (Count + PerRow - 1) / PerRow;
            using (var bmp = new Bitmap(PerRow * Size, rows * Size, PixelFormat.Format8bppIndexed))
            {
                var pal = bmp.Palette;
                for (int i = 0; i < pal.Entries.Length; i++) pal.Entries[i] = i < Colors ? Pal[i] : Color.Black;
                bmp.Palette = pal;
                var bd = bmp.LockBits(new Rectangle(0, 0, bmp.Width, bmp.Height), ImageLockMode.WriteOnly, PixelFormat.Format8bppIndexed);
                var line = new byte[bd.Stride];
                for (int y = 0; y < bmp.Height; y++)
                {
                    Array.Clear(line, 0, line.Length);
                    for (int x = 0; x < bmp.Width; x++)
                    {
                        int id = (y / Size) * PerRow + x / Size;
                        if (id < Count) line[x] = Pix[id][(y % Size) * Size + x % Size];
                    }
                    Marshal.Copy(line, 0, bd.Scan0 + y * bd.Stride, line.Length);
                }
                bmp.UnlockBits(bd);
                bmp.Save(path, ImageFormat.Png);
            }
        }
    }
}
