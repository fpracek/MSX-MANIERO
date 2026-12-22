using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

namespace IlManiero.Creator.Model
{
    /// <summary>Un frame degli sprite software (16x16, indici della palette del gioco, 0 = trasparente).</summary>
    public class SwFrame
    {
        public int Index;
        public string Name = "";
        /// <summary>Pixel attuali (come disegnati: il contorno nero automatico si aggiunge alla compilazione).</summary>
        public byte[] Px = new byte[256];
        /// <summary>Pixel originali, prima di ogni modifica del Creator (quelli generati da tools/gen_swsprites.py).</summary>
        public byte[] Orig;
        /// <summary>Pixel come sono oggi in src/swfr*.inc (gia' completati col nero).</summary>
        public byte[] Disk;
        public string Group = "Altri";
        public string Description = "";
        /// <summary>Chiave dell'animazione (frame che si alternano: h1r, gob_l, coin...).</summary>
        public string Anim = "";
        public override string ToString() { return Index + "  " + Name; }
    }

    /// <summary>
    /// Sprite software del motore V9958 (docs/SWSPRITES.md): eroe, giocatore 2, nemici, proiettile, moneta, piattaforme, boss.
    /// Ogni frame e' codice Z80 compilato (src/swfr10..13.inc e swfr33..35.inc, segmenti ROM 10-13 e 33-35) che scrive in VRAM solo i byte opachi;
    /// la tabella id -> (segmento, indirizzo) e' in src/swtab.inc (swf_adr, swf_seg, nel segmento 3).
    /// I pixel si leggono decodificando quel codice; il salvataggio lo rigenera come tools/gen_swsprites.py, riscrive
    /// swtab.inc e, se le ROM compilate contengono i frame di prima, ne aggiorna i segmenti dei frame e la tabella (niente
    /// ricompilazione). Le modifiche restano in assets/swsprite_edits.json, che gen_swsprites.py riapplica.
    /// </summary>
    public class SwSpriteSet
    {
        public const int SegMax = 8120, SegSize = 8192, Org = 0x8000;
        /// <summary>Segmenti ROM dei frame, riempiti in ordine (SEGS di tools/gen_swsprites.py).</summary>
        public static readonly int[] Segs = { 10, 11, 12, 13, 33, 34, 35 };
        static int SegCount { get { return Segs.Length; } }
        /// <summary>Giocatore 2: stesso eroe con gli abiti rossi (P2_MAP di gen_swsprites.py).</summary>
        public static readonly Dictionary<byte, byte> P2Map = new Dictionary<byte, byte> { { 14, 12 }, { 13, 5 } };

        public readonly List<SwFrame> Frames = new List<SwFrame>();
        public readonly List<string> Errors = new List<string>();
        public bool Dirty;
        public bool Loaded { get { return Frames.Count > 0 && Errors.Count == 0; } }
        string _nl = "\r\n";

        public static string EditsFile(string root) { return Path.Combine(root, "assets", "swsprite_edits.json"); }
        static string IncPath(string root, int k) { return Path.Combine(Project.SrcDir(root), "swfr" + Segs[k] + ".inc"); }
        static string TabPath(string root) { return Path.Combine(Project.SrcDir(root), "swtab.inc"); }

        public SwFrame this[string name] { get { return Frames.FirstOrDefault(f => f.Name == name); } }

        // ------------------------------------------------------------------ lettura
        public static SwSpriteSet Load(string root)
        {
            var s = new SwSpriteSet();
            try { s.LoadInc(root); }
            catch (Exception ex) { s.Errors.Add(ex.Message); s.Frames.Clear(); }
            return s;
        }

        void LoadInc(string root)
        {
            string tabf = TabPath(root);
            if (!File.Exists(tabf)) throw new FileNotFoundException("manca " + tabf + " (tools/gen_swsprites.py)");
            string tab = File.ReadAllText(tabf);
            _nl = tab.Contains("\r\n") ? "\r\n" : "\n";
            var m = Regex.Match(tab, @"^swf_adr:\s*dw\s*(.+)$", RegexOptions.Multiline);
            if (!m.Success) throw new InvalidDataException("swtab.inc: manca swf_adr");
            var names = m.Groups[1].Value.Trim().Split(',').Select(x => x.Trim()).ToList();

            // codice dei frame: ogni run = spostamento dell'indirizzo VRAM + n OUTI dalla tabella dati
            var runs = new Dictionary<string, List<int[]>>();
            var data = new Dictionary<string, byte[]>();
            for (int k = 0; k < SegCount; k++)
            {
                string f = IncPath(root, k);
                if (!File.Exists(f)) continue;
                string cur = null;
                foreach (var raw in File.ReadAllLines(f))
                {
                    string l = raw.Trim();
                    Match mm;
                    if ((mm = Regex.Match(l, @"^(\w+)_d:\s*db\s*(.*)$")).Success)
                    {
                        data[mm.Groups[1].Value] = mm.Groups[2].Value.Trim().Length == 0 ? new byte[0] :
                            mm.Groups[2].Value.Split(',').Select(v => (byte)int.Parse(v.Trim())).ToArray();
                        cur = null;
                    }
                    else if ((mm = Regex.Match(l, @"^(\w+):$")).Success)
                    {
                        cur = mm.Groups[1].Value;
                        if (cur.StartsWith("swfr", StringComparison.Ordinal) && cur.EndsWith("_end", StringComparison.Ordinal)) cur = null;
                        else runs[cur] = new List<int[]>();
                    }
                    else if (cur != null && (mm = Regex.Match(l, @"^ld a,e : add a,(\d+) : .*adc a,(\d+)")).Success)
                        runs[cur].Add(new[] { int.Parse(mm.Groups[1].Value) + 256 * int.Parse(mm.Groups[2].Value), 0 });
                    else if (cur != null && l.StartsWith("outi", StringComparison.Ordinal) && runs[cur].Count > 0)
                        runs[cur][runs[cur].Count - 1][1] += Regex.Matches(l, @"\bouti\b").Count;
                }
            }

            for (int i = 0; i < names.Count; i++)
            {
                string n = names[i];
                if (!runs.ContainsKey(n) || !data.ContainsKey(n)) throw new InvalidDataException("frame " + n + " non trovato in src/swfr*.inc");
                var px = new byte[256];
                int pos = 0, at = 0;
                var d = data[n];
                foreach (var r in runs[n])
                {
                    pos += r[0];
                    int y = pos / 128, b = pos % 128;
                    if (y > 15 || b + r[1] > 8 || at + r[1] > d.Length) throw new InvalidDataException("frame " + n + ": codice non riconosciuto");
                    for (int j = 0; j < r[1]; j++, at++)
                    {
                        px[y * 16 + (b + j) * 2] = (byte)(d[at] >> 4);
                        px[y * 16 + (b + j) * 2 + 1] = (byte)(d[at] & 15);
                    }
                }
                var fr = new SwFrame { Index = i, Name = n, Px = px, Disk = (byte[])px.Clone() };
                Describe(fr);
                Frames.Add(fr);
            }

            // pixel originali e disegno esatto (senza il contorno automatico) dalle modifiche gia' salvate
            string ef = EditsFile(root);
            if (File.Exists(ef))
            {
                var j = new JavaScriptSerializer().Deserialize<Dictionary<string, object>>(File.ReadAllText(ef));
                object list;
                if (j.TryGetValue("frames", out list) && list is System.Collections.ArrayList)
                    foreach (Dictionary<string, object> e in (System.Collections.ArrayList)list)
                    {
                        var fr = this[Convert.ToString(e["name"])];
                        if (fr == null) continue;
                        object o;
                        if (e.TryGetValue("orig", out o)) fr.Orig = FromRows(o);
                        if (e.TryGetValue("pixels", out o))
                        {
                            var p = FromRows(o);
                            if (Pad(p).SequenceEqual(fr.Disk)) fr.Px = p;
                        }
                    }
            }
            foreach (var fr in Frames) if (fr.Orig == null) fr.Orig = (byte[])fr.Px.Clone();
        }

        /// <summary>Gruppo, descrizione e animazione dal nome del frame (FRAMES di tools/gen_swsprites.py).</summary>
        static void Describe(SwFrame f)
        {
            string n = f.Name;
            Match m;
            if ((m = Regex.Match(n, @"^h([12])([rl])_(\w+)$")).Success)
            {
                f.Group = m.Groups[1].Value == "1" ? "Eroe (giocatore 1)" : "Giocatore 2";
                f.Anim = "h" + m.Groups[1].Value + m.Groups[2].Value;
                var st = new Dictionary<string, string> { { "idle", "fermo" }, { "runa", "corsa A" }, { "runb", "corsa B" }, { "jump", "salto" } };
                f.Description = (st.ContainsKey(m.Groups[3].Value) ? st[m.Groups[3].Value] : m.Groups[3].Value) + Side(m.Groups[2].Value);
            }
            else if ((m = Regex.Match(n, @"^p([12])([rl])_(\w+)$")).Success)
            {
                f.Group = m.Groups[1].Value == "1" ? "Eroe (giocatore 1)" : "Giocatore 2";
                f.Anim = "p" + m.Groups[1].Value + m.Groups[2].Value;
                string k = m.Groups[3].Value;
                f.Description = "in divisa, " + (k == "idle" ? "fermo" : k == "runa" ? "corsa A" : k == "runb" ? "corsa B" : "salto") + Side(m.Groups[2].Value);
            }
            else if ((m = Regex.Match(n, @"^p([12])_climb_(\w)$")).Success)
            {
                f.Group = m.Groups[1].Value == "1" ? "Eroe (giocatore 1)" : "Giocatore 2";
                f.Anim = "p" + m.Groups[1].Value + "_climb";
                f.Description = "in divisa sulla scala, posa " + m.Groups[2].Value;
            }
            else if ((m = Regex.Match(n, @"^h([12])_climb_(\w)$")).Success)
            {
                f.Group = m.Groups[1].Value == "1" ? "Eroe (giocatore 1)" : "Giocatore 2";
                f.Anim = "h" + m.Groups[1].Value + "_climb";
                f.Description = "sulla scala, di schiena (" + (m.Groups[2].Value == "a" ? "mano sinistra su" : m.Groups[2].Value == "b" ? "mano destra su" : "mani alle spalle") + ")";
            }
            else if ((m = Regex.Match(n, @"^h([12])_die_(\w)$")).Success)
            {
                f.Group = m.Groups[1].Value == "1" ? "Eroe (giocatore 1)" : "Giocatore 2";
                f.Anim = "h" + m.Groups[1].Value + "_die";
                f.Description = "morte: " + (m.Groups[2].Value == "a" ? "colpito" : m.Groups[2].Value == "b" ? "si accascia" : "a terra");
            }
            else if ((m = Regex.Match(n, @"^(gob|bat|pol)_([rl])(\d)$")).Success)
            {
                f.Group = m.Groups[1].Value == "gob" ? "Soldato (goblin)" : m.Groups[1].Value == "bat" ? "Medico (pipistrello)" : "Poliziotto";
                f.Anim = m.Groups[1].Value + "_" + m.Groups[2].Value;
                f.Description = "passo " + (int.Parse(m.Groups[3].Value) + 1) + Side(m.Groups[2].Value);
            }
            else if ((m = Regex.Match(n, @"^(gob|bat|pol)_s([rl])(\d)$")).Success)
            {
                f.Group = m.Groups[1].Value == "gob" ? "Soldato (goblin)" : m.Groups[1].Value == "bat" ? "Medico (pipistrello)" : "Poliziotto";
                f.Anim = m.Groups[1].Value + "_s" + m.Groups[2].Value;
                f.Description = "stordito " + (m.Groups[3].Value == "0" ? "A" : "B") + Side(m.Groups[2].Value);
            }
            else if ((m = Regex.Match(n, @"^(gob|bat|pol)_d([rl])$")).Success)
            {
                f.Group = m.Groups[1].Value == "gob" ? "Soldato (goblin)" : m.Groups[1].Value == "bat" ? "Medico (pipistrello)" : "Poliziotto";
                f.Anim = n;
                f.Description = "abbattuto" + Side(m.Groups[2].Value);
            }
            else if ((m = Regex.Match(n, @"^puff(\d)$")).Success) { f.Group = "Oggetti"; f.Anim = "puff"; f.Description = "nemico abbattuto / morte dell'eroe: nuvola " + (int.Parse(m.Groups[1].Value) + 1); }
            else if ((m = Regex.Match(n, @"^tomb(\d)$")).Success) { f.Group = "Oggetti"; f.Anim = "tomb"; f.Description = "lapide che spunta da terra " + (int.Parse(m.Groups[1].Value) + 1); }
            else if ((m = Regex.Match(n, @"^bs([rl])(\d)$")).Success)
            {
                f.Group = "Colonnello (boss)";
                f.Anim = "bs" + m.Groups[1].Value;
                f.Description = new[] { "quarto in alto a sinistra", "quarto in alto a destra", "quarto in basso a sinistra", "quarto in basso a destra" }[int.Parse(m.Groups[2].Value) & 3] + Side(m.Groups[1].Value);
            }
            else if ((m = Regex.Match(n, @"^coin(\d)$")).Success) { f.Group = "Oggetti"; f.Anim = "coin"; f.Description = "moneta bonus che gira (" + (int.Parse(m.Groups[1].Value) + 1) + ")"; }
            else if (n == "bul") { f.Group = "Oggetti"; f.Anim = "bul"; f.Description = "proiettile"; }
            else if ((m = Regex.Match(n, @"^wh([ab])_([rl])$")).Success) { f.Group = "Oggetti"; f.Anim = "wh_" + m.Groups[2].Value; f.Description = "frusta, " + (m.Groups[1].Value == "a" ? "caricamento" : "tesa") + Side(m.Groups[2].Value); }
            else if (n == "plL" || n == "plR") { f.Group = "Oggetti"; f.Anim = "pl"; f.Description = "piattaforma mobile, meta' " + (n == "plL" ? "sinistra" : "destra"); }
            else f.Anim = n;
        }

        static string Side(string s) { return s == "r" ? ", verso destra" : ", verso sinistra"; }

        /// <summary>Frame dell'altro verso (stesso stato), specchiato: nome, o null se non c'e'.
        /// Nel boss i quarti si scambiano anche di colonna (0 &lt;-&gt; 1, 2 &lt;-&gt; 3).</summary>
        public string MirrorOf(string n)
        {
            Match m;
            string r = null;
            if ((m = Regex.Match(n, @"^([hp][12])([rl])(_\w+)$")).Success) r = m.Groups[1].Value + (m.Groups[2].Value == "r" ? "l" : "r") + m.Groups[3].Value;
            else if ((m = Regex.Match(n, @"^(gob|bat|pol)_([rl])(\d)$")).Success) r = m.Groups[1].Value + "_" + (m.Groups[2].Value == "r" ? "l" : "r") + m.Groups[3].Value;
            else if ((m = Regex.Match(n, @"^(gob|bat|pol)_s([rl])(\d)$")).Success) r = m.Groups[1].Value + "_s" + (m.Groups[2].Value == "r" ? "l" : "r") + m.Groups[3].Value;
            else if ((m = Regex.Match(n, @"^(gob|bat|pol)_d([rl])$")).Success) r = m.Groups[1].Value + "_d" + (m.Groups[2].Value == "r" ? "l" : "r");
            else if ((m = Regex.Match(n, @"^bs([rl])(\d)$")).Success) r = "bs" + (m.Groups[1].Value == "r" ? "l" : "r") + (int.Parse(m.Groups[2].Value) ^ 1);
            else if ((m = Regex.Match(n, @"^(wh[ab]_)([rl])$")).Success) r = m.Groups[1].Value + (m.Groups[2].Value == "r" ? "l" : "r");
            else if (n == "plL") r = "plR";
            else if (n == "plR") r = "plL";
            return r != null && this[r] != null ? r : null;
        }

        /// <summary>Frame del giocatore 2 che corrisponde a un frame del giocatore 1 (null se non e' un frame del giocatore 1).</summary>
        public string Player2Of(string n)
        {
            if (!n.StartsWith("h1", StringComparison.Ordinal)) return null;
            string r = "h2" + n.Substring(2);
            return this[r] != null ? r : null;
        }

        /// <summary>I frame della stessa animazione, nell'ordine della tabella.</summary>
        public List<SwFrame> AnimOf(SwFrame f) { return Frames.Where(x => x.Anim == f.Anim).ToList(); }

        static byte[] FromRows(object rows)
        {
            var list = ((System.Collections.ArrayList)rows).Cast<object>().Select(Convert.ToString).ToList();
            if (list.Count != 16 || list.Any(r => r.Length != 16)) throw new InvalidDataException("swsprite_edits.json: servono 16 righe di 16 cifre");
            var px = new byte[256];
            for (int y = 0; y < 16; y++)
                for (int x = 0; x < 16; x++) px[y * 16 + x] = (byte)Convert.ToInt32(list[y][x].ToString(), 16);
            return px;
        }

        static string Rows(byte[] px)
        {
            var sb = new StringBuilder("[");
            for (int y = 0; y < 16; y++)
            {
                sb.Append(y == 0 ? "\"" : ", \"");
                for (int x = 0; x < 16; x++) sb.Append("0123456789abcdef"[px[y * 16 + x] & 15]);
                sb.Append('"');
            }
            return sb.Append(']').ToString();
        }

        // ------------------------------------------------------------------ modifica
        /// <summary>Come pad_rows di gen_swsprites.py: il motore scrive byte interi (2 pixel), quindi in un byte con un solo
        /// pixel opaco l'altro diventa nero (indice 1).</summary>
        public static byte[] Pad(byte[] px)
        {
            var o = (byte[])px.Clone();
            for (int i = 0; i < 256; i += 2)
                if ((o[i] == 0) != (o[i + 1] == 0))
                {
                    if (o[i] == 0) o[i] = 1; else o[i + 1] = 1;
                }
            return o;
        }

        /// <summary>Il pixel e' trasparente nel disegno ma il gioco lo dipinge di nero (byte mezzo opaco).</summary>
        public static bool AutoBlack(byte[] px, int x, int y) { int i = y * 16 + x; return px[i] == 0 && px[i ^ 1] != 0; }

        public bool IsEdited(SwFrame f) { return !Pad(f.Px).SequenceEqual(Pad(f.Orig)); }
        public IEnumerable<SwFrame> Edited { get { return Frames.Where(IsEdited); } }

        public void SetPixels(SwFrame f, byte[] px)
        {
            if (f == null || px == null || px.Length != 256 || px.SequenceEqual(f.Px)) return;
            f.Px = (byte[])px.Clone();
            Dirty = true;
        }

        /// <summary>Immagine 16x16 (trasparente = alfa 0), come la disegna il gioco (con il contorno automatico).</summary>
        public Bitmap Image(SwFrame f, Color[] pal)
        {
            var b = new Bitmap(16, 16, PixelFormat.Format32bppArgb);
            var px = Pad(f.Px);
            for (int y = 0; y < 16; y++)
                for (int x = 0; x < 16; x++)
                    if (px[y * 16 + x] != 0) b.SetPixel(x, y, pal[px[y * 16 + x] & 15]);
            return b;
        }

        // ------------------------------------------------------------------ compilazione (come tools/gen_swsprites.py)
        class Built
        {
            public List<string>[] Body = Enumerable.Range(0, SegCount).Select(_ => new List<string>()).ToArray();
            public byte[][] Seg = Enumerable.Range(0, SegCount).Select(_ => Enumerable.Repeat((byte)0xFF, SegSize).ToArray()).ToArray();
            public int[] Used = new int[SegCount];
            public int[] Adr, SegOf;
            /// <summary>swf_adr (dw) seguito da swf_seg (db), come stanno nella ROM.</summary>
            public byte[] Table;
        }

        /// <summary>Codice e dati di ogni frame, assegnati ai segmenti Segs (il primo in cui c'e' posto).</summary>
        static Built Build(IList<string> names, IList<byte[]> padded)
        {
            var b = new Built { Adr = new int[names.Count], SegOf = new int[names.Count] };
            for (int i = 0; i < names.Count; i++)
            {
                string n = names[i];
                var rows = padded[i];
                var runs = new List<Tuple<int, List<byte>>>();
                for (int y = 0; y < 16; y++)
                    for (int k = 0; k < 16;)
                    {
                        if (rows[y * 16 + k] == 0) { k += 2; continue; }
                        int s = k;
                        var d = new List<byte>();
                        while (k < 16 && rows[y * 16 + k] != 0) { d.Add((byte)((rows[y * 16 + k] << 4) | rows[y * 16 + k + 1])); k += 2; }
                        runs.Add(Tuple.Create(y * 128 + s / 2, d));
                    }
                if (runs.Count == 0) throw new InvalidOperationException("il frame " + n + " e' tutto trasparente: il gioco non lo puo' compilare");
                int nd = runs.Sum(r => r.Item2.Count);
                int size = 4 + runs.Sum(r => 12 + 2 * r.Item2.Count) + nd;
                int seg = Enumerable.Range(0, SegCount).FirstOrDefault(j => b.Used[j] + size <= SegMax);
                if (b.Used[seg] + size > SegMax) throw new InvalidOperationException("i frame non stanno nei segmenti " + string.Join(", ", Segs) + " (troppi pixel opachi): semplificare i disegni");
                int at = b.Used[seg], adr = Org + at, dataAdr = adr + size - nd;
                var code = new List<byte> { 0x21, (byte)dataAdr, (byte)(dataAdr >> 8) };
                var lines = new List<string> { n + ":", "        ld hl," + n + "_d" };
                int prev = 0;
                var data = new List<byte>();
                foreach (var r in runs)
                {
                    int delta = r.Item1 - prev;
                    prev = r.Item1;
                    lines.Add(string.Format("        ld a,e : add a,{0} : ld e,a : out (0x99),a : ld a,d : adc a,{1} : ld d,a : out (0x99),a", delta & 255, delta >> 8));
                    lines.Add("        " + string.Join(" : ", Enumerable.Repeat("outi", r.Item2.Count)));
                    code.AddRange(new byte[] { 0x7B, 0xC6, (byte)delta, 0x5F, 0xD3, 0x99, 0x7A, 0xCE, (byte)(delta >> 8), 0x57, 0xD3, 0x99 });
                    foreach (var _ in r.Item2) { code.Add(0xED); code.Add(0xA3); }
                    data.AddRange(r.Item2);
                }
                lines.Add("        ret");
                lines.Add(n + "_d:   db " + string.Join(",", data.Select(x => x.ToString())));
                code.Add(0xC9);
                code.AddRange(data);
                if (code.Count != size) throw new InvalidOperationException("errore interno: dimensione del frame " + n);
                code.CopyTo(b.Seg[seg], at);
                b.Body[seg].Add(string.Join("\n", lines));
                b.Used[seg] += size;
                b.Adr[i] = adr;
                b.SegOf[i] = seg;
            }
            var t = new List<byte>();
            foreach (var a in b.Adr) { t.Add((byte)a); t.Add((byte)(a >> 8)); }
            foreach (var s in b.SegOf) t.Add((byte)Segs[s]);
            b.Table = t.ToArray();
            return b;
        }

        Built BuildCurrent() { return Build(Frames.Select(f => f.Name).ToList(), Frames.Select(f => Pad(f.Px)).ToList()); }
        Built BuildDisk() { return Build(Frames.Select(f => f.Name).ToList(), Frames.Select(f => f.Disk).ToList()); }

        string IncText(Built b, int k)
        {
            string t = "; generato da tools/gen_swsprites.py - NON modificare a mano (segmento ROM " + Segs[k] + ", finestra 8000)\n" +
                       "        disp 0x8000\n" + string.Join("\n", b.Body[k]) + "\nswfr" + Segs[k] + "_end:\n        ent\n";
            return t.Replace("\n", _nl);
        }

        /// <summary>swtab.inc con le righe swf_adr e swf_seg nuove (il resto, costanti comprese, resta com'e').</summary>
        string TabText(string tab, Built b)
        {
            tab = Regex.Replace(tab, @"^swf_adr:.*?(?=\r?$)", "swf_adr: dw " + string.Join(",", Frames.Select(f => f.Name)), RegexOptions.Multiline);
            return Regex.Replace(tab, @"^swf_seg:.*?(?=\r?$)", "swf_seg: db " + string.Join(",", b.SegOf.Select(s => Segs[s].ToString())), RegexOptions.Multiline);
        }

        /// <summary>Per la verifica: i file .inc rigenerati dai pixel letti sono identici a quelli su disco.</summary>
        public bool RoundTrip(string root, out string detail)
        {
            var b = BuildDisk();
            var bad = new List<string>();
            for (int k = 0; k < SegCount; k++)
                if (File.Exists(IncPath(root, k)) && IncText(b, k) != File.ReadAllText(IncPath(root, k))) bad.Add("swfr" + Segs[k] + ".inc");
            string tab = File.ReadAllText(TabPath(root));
            if (TabText(tab, b) != tab) bad.Add("swtab.inc");
            detail = bad.Count == 0 ? "" : string.Join(", ", bad);
            return bad.Count == 0;
        }

        /// <summary>La ROM contiene i frame di src/swfr*.inc (segmenti Segs e una sola copia della tabella): -1 se no,
        /// altrimenti la posizione della tabella.</summary>
        public int RomMatches(byte[] rom) { return RomMatches(rom, BuildDisk()); }

        static int RomMatches(byte[] rom, Built b)
        {
            if (rom.Length < (Segs.Max() + 1) * SegSize) return -1;
            for (int k = 0; k < SegCount; k++)
                for (int i = 0; i < SegSize; i++)
                    if (rom[Segs[k] * SegSize + i] != b.Seg[k][i]) return -1;
            int hit = -1;
            for (int i = 0; i + b.Table.Length <= rom.Length; i++)
            {
                if (rom[i] != b.Table[0]) continue;
                int j = 1;
                while (j < b.Table.Length && rom[i + j] == b.Table[j]) j++;
                if (j < b.Table.Length) continue;
                if (hit >= 0) return -1;
                hit = i;
            }
            return hit;
        }

        /// <summary>Byte dei segmenti Segs per i pixel attuali (per la verifica).</summary>
        public byte[][] Segments() { return BuildCurrent().Seg; }

        /// <summary>
        /// Salva: src/swfr*.inc, src/swtab.inc, assets/swsprite_edits.json e, nelle ROM compilate con i frame di prima
        /// (dist/manor.rom, src/editor.rom, src/editor_test.rom), i segmenti dei frame e la tabella swf_adr/swf_seg.
        /// Restituisce il resoconto.
        /// </summary>
        public string Save(string root)
        {
            if (!Loaded) throw new InvalidOperationException("sprite software non letti: " + string.Join("; ", Errors));
            var oldB = BuildDisk();
            var newB = BuildCurrent();                       // eccezione se non stanno nei segmenti: non si scrive nulla
            for (int k = 0; k < SegCount; k++) File.WriteAllText(IncPath(root, k), IncText(newB, k), Encoding.ASCII);
            File.WriteAllText(TabPath(root), TabText(File.ReadAllText(TabPath(root)), newB), Encoding.ASCII);
            int edited = SaveEdits(root);

            var done = new List<string>(); var stale = new List<string>();
            string src = Project.SrcDir(root);
            foreach (var rom in new[] { Project.GameRom(root), Path.Combine(src, "editor.rom"), Path.Combine(src, "editor_test.rom") }.Distinct())
            {
                if (!File.Exists(rom)) continue;
                var data = File.ReadAllBytes(rom);
                string rel = rom.Substring(root.Length).TrimStart('\\', '/');
                int at = RomMatches(data, oldB);
                if (at < 0) { stale.Add(rel); continue; }
                for (int k = 0; k < SegCount; k++) Array.Copy(newB.Seg[k], 0, data, Segs[k] * SegSize, SegSize);
                Array.Copy(newB.Table, 0, data, at, newB.Table.Length);
                File.WriteAllBytes(rom, data);
                done.Add(rel);
            }
            foreach (var f in Frames) f.Disk = Pad(f.Px);
            Dirty = false;
            var sb = new StringBuilder("Sprite salvati (" + edited + " frame modificati rispetto a gen_swsprites.py; byte per segmento: " + string.Join("/", newB.Used) + ")");
            if (done.Count > 0) sb.Append("; aggiornate " + string.Join(", ", done));
            if (stale.Count > 0) sb.Append("; da ricompilare (Gioco > Compila): " + string.Join(", ", stale));
            return sb.ToString();
        }

        int SaveEdits(string root)
        {
            string f = EditsFile(root);
            var list = Edited.ToList();
            if (list.Count == 0) { if (File.Exists(f)) File.Delete(f); return 0; }
            var sb = new StringBuilder();
            sb.Append("{\n \"info\": \"Frame degli sprite software modificati con il Creator. tools/gen_swsprites.py li riapplica (per nome) dopo aver letto " +
                      "sprite.png. pixels/orig = indici della palette del gioco (0 = trasparente), una stringa per riga; il contorno nero dei byte mezzi opachi " +
                      "si aggiunge alla compilazione.\",\n \"frames\": [\n");
            for (int i = 0; i < list.Count; i++)
                sb.AppendFormat("  {{\"name\": \"{0}\", \"id\": {1},\n   \"pixels\": {2},\n   \"orig\": {3}}}{4}\n",
                    list[i].Name, list[i].Index, Rows(list[i].Px), Rows(list[i].Orig), i < list.Count - 1 ? "," : "");
            sb.Append(" ]\n}\n");
            File.WriteAllText(f, sb.ToString(), new UTF8Encoding(false));
            return list.Count;
        }
    }
}
