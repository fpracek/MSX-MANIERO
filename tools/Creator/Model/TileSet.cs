using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

namespace IlManiero.Creator.Model
{
    /// <summary>Classi di collisione dei tile (C_* di assets/tileset.inc, usate dal motore).</summary>
    public enum TileClass { Vuoto = 0, Solido = 1, Piattaforma = 2, Pericolo = 3, Liquido = 4, Scalabile = 5, Colpibile = 6, Oggetto = 7, Marcatore = 8, Decorazione = 9 }

    public class TileInfo
    {
        public int Id;
        public string Key = "", Name = "", Category = "", Description = "";
        public TileClass Class;
        public override string ToString() { return Id + "  " + Name; }
    }

    /// <summary>
    /// Tileset del gioco: immagine assets/tiles.png (16 tile 16x16 per riga, colori della palette del gioco),
    /// costanti T_* e classi da assets/tileset.inc, nomi e descrizioni da assets/catalog.json (generati da tools/gen_tiles.py).
    /// I pixel si possono modificare (Tile Studio, scheda "Tile"): vedi SetPixels e Save.
    /// </summary>
    public partial class TileSet
    {
        /// <summary>MaxIds = tile che il Creator conserva (id su un byte); LevelIds = tile che si possono mettere nei livelli
        /// (id &lt; 128: nella mappa RLE il bit 7 segna una ripetizione). Quelli da 128 in su nascono solo in gioco (leva tirata,
        /// forzieri aperti) e si vedono/modificano solo nella scheda "Tile".</summary>
        public const int Size = 16, PerRow = 16, MaxIds = 256, LevelIds = 128;
        public readonly Dictionary<string, int> T = new Dictionary<string, int>();
        public readonly List<TileInfo> Info = new List<TileInfo>();
        public int Count;                      // T_COUNT
        public Bitmap Sheet;                   // tiles.png in 32 bit
        public Bitmap[] Images = new Bitmap[MaxIds];
        public Color Sky = Color.FromArgb(0, 0, 36);

        // tile con un ruolo nel motore
        public int Start, Goblin, Bat, PortT, PortB, DoorT, DoorB, Key, Coin, Spring, Ladder, Chkpt, Lever, Gate;

        public static TileSet Load(string root)
        {
            var ts = new TileSet();
            string inc = File.ReadAllText(Path.Combine(root, "assets", "tileset.inc"));
            foreach (Match m in Regex.Matches(inc, @"^T_(\w+)\s+equ\s+(\d+)", RegexOptions.Multiline))
                ts.T[m.Groups[1].Value] = int.Parse(m.Groups[2].Value);
            ts.Count = ts.T.ContainsKey("COUNT") ? ts.T["COUNT"] : 0;
            var classes = new List<int>();
            int at = inc.IndexOf("tile_class:", StringComparison.Ordinal);
            if (at >= 0)
            {
                string rest = inc.Substring(at);
                int end = rest.IndexOf("\n\n", StringComparison.Ordinal);
                if (end < 0) end = rest.IndexOf("\r\n\r\n", StringComparison.Ordinal);
                if (end > 0) rest = rest.Substring(0, end);
                foreach (Match m in Regex.Matches(rest, @"\bdb ([0-9, ]+)"))
                    foreach (var v in m.Groups[1].Value.Split(','))
                        if (v.Trim().Length > 0) classes.Add(int.Parse(v.Trim()));
            }
            for (int i = 0; i < MaxIds; i++)
                ts.Info.Add(new TileInfo { Id = i, Class = i < classes.Count ? (TileClass)classes[i] : TileClass.Vuoto, Name = i < ts.Count ? "Tile " + i : "(non esiste)" });
            foreach (var kv in ts.T)
                if (kv.Value < MaxIds && kv.Key != "COUNT") ts.Info[kv.Value].Key = kv.Key;

            string cat = Path.Combine(root, "assets", "catalog.json");
            if (File.Exists(cat))
            {
                var list = new JavaScriptSerializer { MaxJsonLength = int.MaxValue }.Deserialize<List<Dictionary<string, object>>>(File.ReadAllText(cat));
                foreach (var d in list)
                {
                    int id = Convert.ToInt32(d["id"]);
                    if (id < 0 || id >= MaxIds) continue;
                    object v;
                    if (d.TryGetValue("nome", out v)) ts.Info[id].Name = Convert.ToString(v);
                    if (d.TryGetValue("categoria", out v)) ts.Info[id].Category = Convert.ToString(v);
                    if (d.TryGetValue("descrizione", out v)) ts.Info[id].Description = Convert.ToString(v);
                }
            }

            using (var src = new Bitmap(Path.Combine(root, "assets", "tiles.png")))
            {
                ts.Sheet = new Bitmap(PerRow * Size, (MaxIds / PerRow) * Size, PixelFormat.Format32bppArgb);
                using (var g = Graphics.FromImage(ts.Sheet))
                {
                    g.Clear(Color.Black);
                    g.DrawImage(src, new Rectangle(0, 0, src.Width, src.Height));
                }
                if (src.Palette != null && src.Palette.Entries.Length > 0) ts.Sky = src.Palette.Entries[0];
            }
            for (int i = 0; i < MaxIds; i++)
            {
                ts.Images[i] = new Bitmap(Size, Size, PixelFormat.Format32bppArgb);
                using (var g = Graphics.FromImage(ts.Images[i]))
                    g.DrawImage(ts.Sheet, new Rectangle(0, 0, Size, Size), new Rectangle((i % PerRow) * Size, (i / PerRow) * Size, Size, Size), GraphicsUnit.Pixel);
            }

            ts.LoadPixels(root);                // anche le chiavi originali dei tile rinominati (alias in T)
            Func<string, int> t = k => ts.T.ContainsKey(k) ? ts.T[k] : -1;
            ts.Start = t("START"); ts.Goblin = t("GOBLIN"); ts.Bat = t("BAT");
            ts.PortT = t("PORTT"); ts.PortB = t("PORTB"); ts.DoorT = t("DOORT"); ts.DoorB = t("DOORB");
            ts.Key = t("KEY"); ts.Coin = t("COIN"); ts.Spring = t("SPRING"); ts.Ladder = t("LADDER"); ts.Chkpt = t("CHKPT");
            ts.Lever = t("LEVER"); ts.Gate = t("GATE");
            return ts;
        }

        public TileClass Cls(int t) { return t >= 0 && t < MaxIds ? Info[t].Class : TileClass.Vuoto; }
        public bool Exists(int t) { return t >= 0 && t < Count; }
        public bool IsEnemy(int t) { return t == Goblin || t == Bat; }
        /// <summary>Tile della partenza: il portale (PORTT sopra PORTB) o, nei livelli vecchi, il tile START. Non si copiano ne' si
        /// sovrascrivono con gli strumenti di selezione (la partenza e' una sola).</summary>
        public bool IsStartPart(int t) { return t == PortB || t == PortT || t == Start; }
        /// <summary>Oggetti da raccogliere controllati dal gioco (moneta, gemma, chiave, pozione: T_COIN..T_COIN+3).</summary>
        public bool IsPickup(int t) { return Coin >= 0 && t >= Coin && t <= Coin + 3; }
    }
}
