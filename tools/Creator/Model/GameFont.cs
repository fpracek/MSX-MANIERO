using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

namespace IlManiero.Creator.Model
{
    /// <summary>
    /// Un font del gioco (glifi 8x8) letto e riscritto direttamente dal suo .inc in src/:
    ///  - textfont (tools/gen_textfont.py): testo di menu e messaggi, ASCII 32-126, 1 bit per pixel (8 byte per glifo);
    ///  - arcfont  (tools/gen_arcfont.py):  font arcade della schermata iniziale, ASCII 32-127, 1 bit per pixel (colore = rampa per riga);
    ///  - hudfont  (tools/gen_hudfont.py):  HUD, ASCII 32-95 + 4 icone, SCREEN 5 (4 bit per pixel, 32 byte per glifo; l'indice 15
    ///    delle lettere si ricolora con lo schema dell'HUD).
    /// Pixel: indici 0..15 (nei font a 1 bit 0 = spento, 1 = acceso).
    /// </summary>
    public class GameFont
    {
        public const int N = 8;
        public string Key, Title, Generator, Path_;
        public bool Color;                              // true = 4 bit per pixel (hudfont)
        public int First = 32;                          // codice ASCII del glifo 0
        public byte[][] Px;                             // un array di 64 pixel per glifo
        public readonly Dictionary<int, byte[]> Orig = new Dictionary<int, byte[]>();
        public bool Dirty;
        public int Count { get { return Px.Length; } }
        public int BytesPerGlyph { get { return Color ? 32 : 8; } }

        List<string> _lines;                            // righe del file
        string _eol = "\n";
        int[] _glyphLine;                               // riga del file di ogni glifo
        bool[] _hex;                                    // valori scritti come 0xNN (altrimenti decimali)
        public byte[] Saved;                            // byte del font come sono ora sul disco (per trovarli nelle ROM)

        static readonly Regex DbLine = new Regex(@"^(\s*db\s+)([^;]*?)(\s*;.*)?$", RegexOptions.IgnoreCase);

        public static GameFont Load(string file, string key, string title, string generator, bool color)
        {
            var f = new GameFont { Key = key, Title = title, Generator = generator, Path_ = file, Color = color };
            string text = File.ReadAllText(file, Encoding.UTF8);
            if (text.Contains("\r\n")) f._eol = "\r\n";
            f._lines = text.Replace("\r\n", "\n").Split('\n').ToList();
            int start = f._lines.FindIndex(l => l.Trim() == key + ":");
            if (start < 0) throw new InvalidDataException(System.IO.Path.GetFileName(file) + ": manca l'etichetta " + key + ":");
            var px = new List<byte[]>(); var lines = new List<int>(); var hex = new List<bool>();
            for (int i = start + 1; i < f._lines.Count; i++)
            {
                var m = DbLine.Match(f._lines[i]);
                if (!m.Success) break;
                var vals = m.Groups[2].Value.Split(',').Select(s => s.Trim()).ToArray();
                if (vals.Length != f.BytesPerGlyph)
                    throw new InvalidDataException(string.Format("{0} riga {1}: servono {2} byte per glifo", System.IO.Path.GetFileName(file), i + 1, f.BytesPerGlyph));
                var b = vals.Select(ParseByte).ToArray();
                px.Add(f.Decode(b));
                lines.Add(i);
                hex.Add(vals[0].StartsWith("0x", StringComparison.OrdinalIgnoreCase));
            }
            if (px.Count == 0) throw new InvalidDataException(System.IO.Path.GetFileName(file) + ": nessun glifo dopo " + key + ":");
            f.Px = px.ToArray(); f._glyphLine = lines.ToArray(); f._hex = hex.ToArray();
            f.Saved = f.Encode();
            return f;
        }

        static byte ParseByte(string s)
        {
            s = s.Trim();
            if (s.StartsWith("0x", StringComparison.OrdinalIgnoreCase)) return Convert.ToByte(s.Substring(2), 16);
            if (s.StartsWith("#") || s.StartsWith("$")) return Convert.ToByte(s.Substring(1), 16);
            return (byte)int.Parse(s);
        }

        byte[] Decode(byte[] b)
        {
            var px = new byte[N * N];
            if (Color)
                for (int k = 0; k < 32; k++) { px[k * 2] = (byte)(b[k] >> 4); px[k * 2 + 1] = (byte)(b[k] & 15); }
            else
                for (int y = 0; y < N; y++)
                    for (int x = 0; x < N; x++) px[y * N + x] = (byte)((b[y] >> (7 - x)) & 1);
            return px;
        }

        public byte[] EncodeGlyph(int g)
        {
            var px = Px[g];
            var b = new byte[BytesPerGlyph];
            if (Color)
                for (int k = 0; k < 32; k++) b[k] = (byte)(((px[k * 2] & 15) << 4) | (px[k * 2 + 1] & 15));
            else
                for (int y = 0; y < N; y++)
                {
                    int v = 0;
                    for (int x = 0; x < N; x++) v = (v << 1) | (px[y * N + x] != 0 ? 1 : 0);
                    b[y] = (byte)v;
                }
            return b;
        }

        /// <summary>I byte del font come li compila sjasmplus (tutti i glifi di seguito).</summary>
        public byte[] Encode() { return Enumerable.Range(0, Count).SelectMany(EncodeGlyph).ToArray(); }

        /// <summary>Il .inc con i valori attuali: cambiano solo i numeri delle righe db (rientro e commenti restano).</summary>
        public string Render()
        {
            var lines = _lines.ToList();
            for (int g = 0; g < Count; g++)
            {
                var m = DbLine.Match(lines[_glyphLine[g]]);
                var vals = EncodeGlyph(g).Select(v => _hex[g] ? "0x" + v.ToString("X2") : v.ToString());
                lines[_glyphLine[g]] = m.Groups[1].Value + string.Join(",", vals) + m.Groups[3].Value;
            }
            return string.Join(_eol, lines);
        }

        public int MaxColor { get { return Color ? 15 : 1; } }

        /// <summary>Nome del glifo: il carattere, o l'icona dell'HUD.</summary>
        public string GlyphName(int g)
        {
            if (Key == "hudfont" && g >= 64)
                return new[] { "icona cuore", "icona chiave", "icona munizioni vuote", "icona munizioni piene" }.ElementAtOrDefault(g - 64) ?? "icona " + (g - 64);
            int c = First + g;
            if (Key == "hudfont" && "#$%&@".IndexOf((char)c) >= 0)        // WHIP_HUD di tools/gen_hudfont.py
                return (char)c + " (frusta nell'HUD, pezzo " + ("#$%&@".IndexOf((char)c) + 1) + " di 5)";
            if (c == 32) return "spazio";
            if (c == 127) return "DEL (127)";
            if (Key == "arcfont" && c == '{') return "{ (cuore)";
            if (Key == "arcfont" && c == '}') return "} (copyright)";
            return ((char)c).ToString();
        }

        /// <summary>Glifo con cui il gioco stampa un carattere (-1 = nessuno).</summary>
        public int GlyphFor(char ch)
        {
            if (Key == "hudfont") ch = char.ToUpperInvariant(ch);
            int g = ch - First;
            if (Key == "hudfont" && g >= 64) return -1;
            return g >= 0 && g < Count ? g : -1;
        }

        public bool IsEdited(int g) { byte[] o; return Orig.TryGetValue(g, out o) && !o.SequenceEqual(Px[g]); }
        public IEnumerable<int> EditedGlyphs { get { return Orig.Keys.Where(IsEdited).OrderBy(g => g); } }

        public void SetPixels(int g, byte[] px)
        {
            if (g < 0 || g >= Count || px == null || px.Length != N * N || px.SequenceEqual(Px[g])) return;
            if (!Orig.ContainsKey(g)) Orig[g] = (byte[])Px[g].Clone();
            Px[g] = px.Select(v => (byte)Math.Min((int)v, MaxColor)).ToArray();
            Dirty = true;
        }

        public static string Rows(byte[] px)
        {
            var sb = new StringBuilder("[");
            for (int y = 0; y < N; y++)
            {
                sb.Append(y == 0 ? "\"" : ", \"");
                for (int x = 0; x < N; x++) sb.Append("0123456789abcdef"[px[y * N + x] & 15]);
                sb.Append('"');
            }
            return sb.Append(']').ToString();
        }

        public static byte[] FromRows(object rows)
        {
            var list = ((System.Collections.ArrayList)rows).Cast<object>().Select(Convert.ToString).ToList();
            if (list.Count != N || list.Any(r => r.Length != N)) throw new InvalidDataException("font_edits.json: servono 8 righe di 8 pixel");
            var px = new byte[N * N];
            for (int y = 0; y < N; y++)
                for (int x = 0; x < N; x++) px[y * N + x] = (byte)Convert.ToInt32(list[y][x].ToString(), 16);
            return px;
        }
    }

    /// <summary>
    /// I font del gioco (scheda "Font"). Salvataggio: il .inc di ogni font cambiato, assets/font_edits.json (glifi modificati,
    /// riapplicati dagli script gen_*font.py) e i byte del font dentro le ROM compilate, cercati con i valori di prima.
    /// </summary>
    public class FontSet
    {
        public readonly List<GameFont> Fonts = new List<GameFont>();
        public readonly List<string> Errors = new List<string>();
        public bool Dirty { get { return Fonts.Any(f => f.Dirty); } }

        public static string EditsFile(string root) { return Path.Combine(root, "assets", "font_edits.json"); }

        public static FontSet Load(string root)
        {
            var s = new FontSet();
            string src = Project.SrcDir(root);
            var defs = new[]
            {
                new { k = "textfont", t = "Testo (menu, messaggi)", g = "tools/gen_textfont.py", c = false },
                new { k = "arcfont",  t = "Arcade (schermata iniziale)", g = "tools/gen_arcfont.py", c = false },
                new { k = "hudfont",  t = "HUD (16 colori)", g = "tools/gen_hudfont.py", c = true },
            };
            foreach (var d in defs)
            {
                string f = Path.Combine(src, d.k + ".inc");
                if (!File.Exists(f)) { s.Errors.Add(d.k + ".inc mancante"); continue; }
                try { s.Fonts.Add(GameFont.Load(f, d.k, d.t, d.g, d.c)); }
                catch (Exception ex) { s.Errors.Add(ex.Message); }
            }
            string ef = EditsFile(root);
            if (File.Exists(ef))
            {
                try
                {
                    var j = new JavaScriptSerializer().Deserialize<Dictionary<string, object>>(File.ReadAllText(ef));
                    object fonts;
                    if (j.TryGetValue("fonts", out fonts) && fonts is Dictionary<string, object>)
                        foreach (var kv in (Dictionary<string, object>)fonts)
                        {
                            var font = s.Fonts.FirstOrDefault(f => f.Key == kv.Key);
                            if (font == null || !(kv.Value is System.Collections.ArrayList)) continue;
                            foreach (Dictionary<string, object> e in (System.Collections.ArrayList)kv.Value)
                            {
                                int g = Convert.ToInt32(e["glyph"]);
                                object o;
                                if (g >= 0 && g < font.Count && e.TryGetValue("orig", out o)) font.Orig[g] = GameFont.FromRows(o);
                            }
                        }
                }
                catch (Exception ex) { s.Errors.Add("font_edits.json: " + ex.Message); }
            }
            return s;
        }

        static List<int> FindAll(byte[] data, byte[] pat)
        {
            var r = new List<int>();
            for (int i = 0; i + pat.Length <= data.Length; i++)
            {
                if (data[i] != pat[0]) continue;
                int k = 1;
                while (k < pat.Length && data[i + k] == pat[k]) k++;
                if (k == pat.Length) r.Add(i);
            }
            return r;
        }

        /// <summary>Salva i font cambiati e aggiorna le ROM compilate che li contengono (resoconto per la barra di stato).</summary>
        public string Save(string root)
        {
            var changed = Fonts.Where(f => f.Dirty).ToList();
            if (changed.Count == 0) return null;
            var done = new List<string>(); var stale = new List<string>();
            var roms = new[] { Project.GameRom(root), Path.Combine(Project.SrcDir(root), "editor.rom"), Path.Combine(Project.SrcDir(root), "editor_test.rom") }
                       .Distinct().Where(File.Exists).ToList();
            var romData = roms.ToDictionary(r => r, File.ReadAllBytes);
            var romTouched = new HashSet<string>();
            foreach (var f in changed)
            {
                var now = f.Encode();
                File.WriteAllText(f.Path_, f.Render(), new UTF8Encoding(false));
                if (!now.SequenceEqual(f.Saved))
                    foreach (var r in roms)
                    {
                        var data = romData[r];
                        var hits = FindAll(data, f.Saved);
                        string rel = Path.GetFileName(r);
                        if (hits.Count == 0) { if (!stale.Contains(rel)) stale.Add(rel); continue; }
                        foreach (var at in hits) Array.Copy(now, 0, data, at, now.Length);
                        romTouched.Add(r);
                    }
                f.Saved = now;
                f.Dirty = false;
            }
            foreach (var r in romTouched) { File.WriteAllBytes(r, romData[r]); if (!stale.Contains(Path.GetFileName(r))) done.Add(Path.GetFileName(r)); }
            int n = SaveEdits(root);
            var sb = new StringBuilder("Font salvati: " + string.Join(", ", changed.Select(f => f.Key + ".inc")) + " (" + n + " glifi modificati in font_edits.json)");
            if (done.Count > 0) sb.Append("; aggiornate " + string.Join(", ", done));
            if (stale.Count > 0) sb.Append("; da ricompilare (F7): " + string.Join(", ", stale));
            return sb.ToString();
        }

        /// <summary>assets/font_edits.json: glifi modificati (pixel nuovi e originali); senza modifiche il file si cancella.</summary>
        int SaveEdits(string root)
        {
            string file = EditsFile(root);
            foreach (var f in Fonts)
                foreach (var g in f.Orig.Keys.ToList()) if (!f.IsEdited(g)) f.Orig.Remove(g);
            int total = Fonts.Sum(f => f.EditedGlyphs.Count());
            if (total == 0) { if (File.Exists(file)) File.Delete(file); return 0; }
            var sb = new StringBuilder();
            sb.Append("{\n \"info\": \"Glifi dei font modificati con il Creator (scheda Font). tools/gen_textfont.py, gen_arcfont.py e gen_hudfont.py li riapplicano. " +
                      "glyph = indice nel font (carattere = 32 + glyph); pixels/orig = una stringa per riga, una cifra esadecimale per pixel (font a 1 bit: 0/1; hudfont: indice della palette).\",\n \"fonts\": {\n");
            var used = Fonts.Where(f => f.EditedGlyphs.Any()).ToList();
            for (int i = 0; i < used.Count; i++)
            {
                var f = used[i];
                sb.Append("  \"" + f.Key + "\": [\n");
                var gl = f.EditedGlyphs.ToList();
                for (int k = 0; k < gl.Count; k++)
                {
                    int g = gl[k];
                    string name = f.GlyphName(g).Replace("\\", "\\\\").Replace("\"", "\\\"");
                    sb.AppendFormat("   {{\"glyph\": {0}, \"char\": \"{1}\",\n    \"pixels\": {2},\n    \"orig\": {3}}}{4}\n",
                                    g, name, GameFont.Rows(f.Px[g]), GameFont.Rows(f.Orig[g]), k < gl.Count - 1 ? "," : "");
                }
                sb.Append("  ]" + (i < used.Count - 1 ? "," : "") + "\n");
            }
            sb.Append(" }\n}\n");
            File.WriteAllText(file, sb.ToString(), new UTF8Encoding(false));
            return total;
        }
    }
}
