using System;
using System.Drawing;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;

namespace IlManiero.Creator.Model
{
    public enum Comportamento { Pattuglia = 0, Dormiglione = 1, Inseguitore = 2, Pauroso = 3, Sentinella = 4, Scalatore = 5, Capo = 6, Seguace = 7 }
    public enum Velocita { Lenta = 1, Normale = 2, Veloce = 3 }
    public enum SpriteNemico { DelTipo = 0, Soldato = 1, Medico = 2, Poliziotto = 3 }
    public enum Tema { Prato = 0, Caverna = 1, Castello = 2 }

    /// <summary>
    /// Record da 8 byte delle proprieta' di un nemico (docs/LEVEL.md). Il nemico vero e' il tile marcatore
    /// (goblin o pipistrello) nella mappa: il record si aggancia al marcatore che sta nella stessa cella.
    /// </summary>
    public class EnemyRec
    {
        public int Col, Row;
        public int Ai;          // 0 pattuglia, 1 dormiglione, 2 inseguitore, 3 pauroso, 4 sentinella, 5 scalatore, 6 capo, 7 seguace
        public int Speed = 1;   // 1 = un passo ogni 2 fotogrammi, 2 = un passo, 3 = due passi
        public int Range;       // raggio di pattuglia in tile, 0 = illimitato (pipistrello: durata dell'andata)
        public int Hp = 1;      // 1-3
        public int Detect = 6;  // 1-15 tile
        public int Sprite;      // 0 = del tipo, 1 soldato, 2 medico, 3 poliziotto

        /// <summary>Comportamento speciale (EP_BONUS, src/props.asm): il record non e' un nemico ma la posizione scelta della
        /// moneta bonus (Col, Row; gli altri campi non contano). Occupa uno dei 16 posti dei record.</summary>
        public const int BonusAi = 0xFF;
        public bool IsBonus { get { return Ai == BonusAi; } }
        public static EnemyRec NewBonus(int c, int r) { return new EnemyRec { Col = c, Row = r, Ai = BonusAi, Speed = 0, Range = 0, Hp = 0, Detect = 0, Sprite = 0 }; }

        public EnemyRec Clone() { return (EnemyRec)MemberwiseClone(); }

        public byte[] ToBytes()
        {
            return new[] { (byte)Col, (byte)Row, (byte)Ai, (byte)Speed, (byte)Range, (byte)Hp, (byte)Detect, (byte)Sprite };
        }

        public static EnemyRec FromBytes(byte[] b, int o)
        {
            return new EnemyRec { Col = b[o], Row = b[o + 1], Ai = b[o + 2], Speed = b[o + 3], Range = b[o + 4], Hp = b[o + 5], Detect = b[o + 6], Sprite = b[o + 7] };
        }

        public bool SameValues(EnemyRec o)
        {
            return o != null && Ai == o.Ai && Speed == o.Speed && Range == o.Range && Hp == o.Hp && Detect == o.Detect && Sprite == o.Sprite;
        }
    }

    /// <summary>
    /// Un livello nel formato v1 del gioco (docs/LEVEL.md), file assets/levels/*.lvl:
    ///   normale = 128 x 12 tile (quello dell'editor del gioco e del server),
    ///   alto    = 64 x 32 tile (docs/TALL.md, campagna: 32 colonne usate, scorrimento verticale).
    /// Tile da 16x16 px, id 0..127 (RLE a 7 bit).
    /// </summary>
    public class Level
    {
        public const int NormalW = 128, NormalH = 12, TallW = 64, TallH = 32;
        public const int MaxEnemies = 16;          // EP_MAX (props.asm) e lista ENL (tall.asm)
        public const int ServerMaxSize = 4096;     // MAX_SIZE di net/server/levelserver.py
        public const int TitleLen = 16;

        public string FilePath;                    // null = livello solo in memoria (es. voce della campagna)
        public int W = NormalW, H = NormalH;
        public byte[] Tiles = new byte[NormalW * NormalH];
        public int StartX, StartY;
        public int Theme;
        public string Title = "";
        public List<EnemyRec> Ents = new List<EnemyRec>();
        public bool Dirty;

        public bool Tall { get { return H > NormalH; } }
        public string Name { get { return FilePath == null ? "(" + Title + ")" : Path.GetFileNameWithoutExtension(FilePath); } }

        public int this[int c, int r]
        {
            get { return c < 0 || r < 0 || c >= W || r >= H ? 0xFF : Tiles[r * W + c]; }
            set { if (c >= 0 && r >= 0 && c < W && r < H) Tiles[r * W + c] = (byte)value; }
        }

        public bool Inside(int c, int r) { return c >= 0 && r >= 0 && c < W && r < H; }

        /// <summary>Cella da cui il gioco fa partire l'eroe (play_init / tall_init / rc_scan): il primo portale (PORTB, parte bassa)
        /// scorrendo la mappa riga per riga; senza portale il primo tile START. null se non c'e' nessuno dei due.</summary>
        public Point? EngineStart(TileSet ts)
        {
            foreach (int t in new[] { ts.PortB, ts.Start })
            {
                if (t < 0) continue;
                int i = Array.IndexOf(Tiles, (byte)t);
                if (i >= 0) return new Point(i % W, i / W);
            }
            return null;
        }

        /// <summary>L'intestazione (StartX/StartY) prende la partenza vista dal gioco.</summary>
        public void SyncStart(TileSet ts)
        {
            var s = EngineStart(ts);
            if (s != null) { StartX = s.Value.X; StartY = s.Value.Y; }
        }

        // ------------------------------------------------------------------ codec (tools/level.py)
        public static ushort Crc16(byte[] data, int len)
        {
            int crc = 0xFFFF;
            for (int i = 0; i < len; i++)
            {
                crc ^= data[i] << 8;
                for (int k = 0; k < 8; k++)
                    crc = (crc & 0x8000) != 0 ? ((crc << 1) ^ 0x1021) & 0xFFFF : (crc << 1) & 0xFFFF;
            }
            return (ushort)crc;
        }

        public static byte[] RleEncode(byte[] tiles)
        {
            var o = new List<byte>();
            int i = 0;
            while (i < tiles.Length)
            {
                byte t = tiles[i];
                if (t >= 0x80) throw new InvalidDataException("tile " + t + " oltre 127: il formato v1 non lo puo' salvare");
                int n = 1;
                while (i + n < tiles.Length && tiles[i + n] == t && n < 255) n++;
                if (n >= 3) { o.Add((byte)(0x80 | t)); o.Add((byte)n); }
                else for (int k = 0; k < n; k++) o.Add(t);
                i += n;
            }
            return o.ToArray();
        }

        public static byte[] RleDecode(byte[] data, int start, int end, int count)
        {
            var o = new byte[count];
            int n = 0, i = start;
            while (n < count)
            {
                if (i >= end) throw new InvalidDataException("mappa RLE troncata");
                byte b = data[i];
                if ((b & 0x80) != 0)
                {
                    int rep = data[i + 1];
                    for (int k = 0; k < rep && n < count; k++) o[n++] = (byte)(b & 0x7F);
                    i += 2;
                }
                else { o[n++] = b; i++; }
            }
            return o;
        }

        public byte[] Encode()
        {
            var hdr = new List<byte> { (byte)'L', (byte)'V', 1, (byte)W, (byte)H, (byte)StartX, (byte)StartY, (byte)Theme };
            var t = Encoding.ASCII.GetBytes(SanitizeTitle(Title));
            for (int i = 0; i < TitleLen; i++) hdr.Add(i < t.Length ? t[i] : (byte)0);
            hdr.Add((byte)Ents.Count);
            foreach (var e in Ents) hdr.AddRange(e.ToBytes());
            hdr.AddRange(RleEncode(Tiles));
            var body = hdr.ToArray();
            ushort crc = Crc16(body, body.Length);
            var blob = new byte[body.Length + 2];
            Array.Copy(body, blob, body.Length);
            blob[body.Length] = (byte)(crc & 0xFF);
            blob[body.Length + 1] = (byte)(crc >> 8);
            return blob;
        }

        public static Level Decode(byte[] blob)
        {
            if (blob.Length < 27 || blob[0] != 'L' || blob[1] != 'V' || blob[2] != 1)
                throw new InvalidDataException("non e' un livello v1 (intestazione 'LV' 1)");
            ushort crc = (ushort)(blob[blob.Length - 2] | (blob[blob.Length - 1] << 8));
            if (Crc16(blob, blob.Length - 2) != crc) throw new InvalidDataException("CRC errato");
            var l = new Level { W = blob[3], H = blob[4], StartX = blob[5], StartY = blob[6], Theme = blob[7] };
            int z = Array.IndexOf(blob, (byte)0, 8, TitleLen);
            l.Title = Encoding.ASCII.GetString(blob, 8, (z < 0 ? 24 : z) - 8);
            int n = blob[24];
            for (int i = 0; i < n; i++) l.Ents.Add(EnemyRec.FromBytes(blob, 25 + 8 * i));
            l.Tiles = RleDecode(blob, 25 + 8 * n, blob.Length - 2, l.W * l.H);
            return l;
        }

        public static Level Load(string path)
        {
            var l = Decode(File.ReadAllBytes(path));
            l.FilePath = path;
            return l;
        }

        public void Save()
        {
            File.WriteAllBytes(FilePath, Encode());
            Dirty = false;
        }

        public static string SanitizeTitle(string s)
        {
            var sb = new StringBuilder();
            foreach (char ch in s ?? "")
                if (ch >= 32 && ch < 127 && sb.Length < TitleLen) sb.Append(ch);
            return sb.ToString();
        }

        // ------------------------------------------------------------------ copie, annulla
        public Level Clone()
        {
            var l = (Level)MemberwiseClone();
            l.Tiles = (byte[])Tiles.Clone();
            l.Ents = Ents.Select(e => e.Clone()).ToList();
            return l;
        }

        public class Snap
        {
            public byte[] Tiles; public List<EnemyRec> Ents; public int StartX, StartY, Theme; public string Title;
        }

        public Snap Snapshot()
        {
            return new Snap { Tiles = (byte[])Tiles.Clone(), Ents = Ents.Select(e => e.Clone()).ToList(), StartX = StartX, StartY = StartY, Theme = Theme, Title = Title };
        }

        public void Restore(Snap s)
        {
            Tiles = (byte[])s.Tiles.Clone();
            Ents = s.Ents.Select(e => e.Clone()).ToList();
            StartX = s.StartX; StartY = s.StartY; Theme = s.Theme; Title = s.Title;
        }

        // ------------------------------------------------------------------ nemici
        public EnemyRec EnemyAt(int c, int r) { return Ents.FirstOrDefault(e => !e.IsBonus && e.Col == c && e.Row == r); }

        /// <summary>Record della moneta bonus posizionata a mano (null = automatica: la prima moneta, LevelCheck.BonusCoin).</summary>
        public EnemyRec BonusRec { get { return Ents.FirstOrDefault(e => e.IsBonus); } }

        /// <summary>Numero dei record dei nemici veri (senza quello della moneta bonus).</summary>
        public int EnemyRecCount { get { return Ents.Count(e => !e.IsBonus); } }

        /// <summary>Mette la moneta bonus in (c, r): sposta il record se c'e', altrimenti lo crea. False = 16 record gia' usati.</summary>
        public bool SetBonus(int c, int r)
        {
            var b = BonusRec;
            if (b == null)
            {
                if (Ents.Count >= MaxEnemies) return false;
                Ents.Add(EnemyRec.NewBonus(c, r));
            }
            else { b.Col = c; b.Row = r; }
            Dirty = true;
            return true;
        }

        /// <summary>Toglie la posizione manuale: la moneta bonus torna nella cella della prima moneta.</summary>
        public void ClearBonus() { if (Ents.RemoveAll(e => e.IsBonus) > 0) Dirty = true; }

        /// <summary>Ultima colonna non vuota + 1 (il motore limita la camera li').</summary>
        public int UsedWidth()
        {
            for (int c = W - 1; c >= 0; c--)
                for (int r = 0; r < H; r++)
                    if (Tiles[r * W + c] != 0) return c + 1;
            return 0;
        }
    }
}
