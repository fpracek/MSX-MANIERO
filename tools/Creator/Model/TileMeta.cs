using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace IlManiero.Creator.Model
{
    /// <summary>Chiave T_, nome, categoria e descrizione di un tile.</summary>
    public class TileMeta
    {
        public string Key = "", Name = "", Category = "", Description = "";
        public TileMeta Clone() { return (TileMeta)MemberwiseClone(); }
    }

    /// <summary>Una riga di codice che nomina la chiave di un tile.</summary>
    public class KeyRef
    {
        public string File;          // relativo alla radice del progetto
        public int Line;             // da 1
        public string Text;
    }

    /// <summary>
    /// Testi e chiave dei tile (scheda "Tile"). Nome, categoria e descrizione si cambiano con SetText e si salvano con Save;
    /// la chiave T_ si cambia con RenameKey, che rinomina anche il codice che la usa (src/*.asm, *.inc, test Tcl, tools/*.py).
    /// Le modifiche vanno in assets/tile_edits.json ("meta" / "orig_meta") e tools/gen_tiles.py le riapplica.
    /// Il Creator stesso continua a trovare i tile con la chiave originale (alias in T): il suo codice non va toccato.
    /// </summary>
    public partial class TileSet
    {
        /// <summary>Testi e chiave originali (quelli di tools/gen_tiles.py) dei tile a cui sono stati cambiati.</summary>
        public readonly Dictionary<int, TileMeta> OrigMeta = new Dictionary<int, TileMeta>();
        public const int NameMax = 23;           // tilenames.inc: 24 byte per nome, zero finale compreso

        public TileMeta Meta(int id) { var t = Info[id]; return new TileMeta { Key = t.Key, Name = t.Name, Category = t.Category, Description = t.Description }; }

        public bool IsKeyEdited(int id) { TileMeta o; return OrigMeta.TryGetValue(id, out o) && o.Key != Info[id].Key; }
        public bool IsTextEdited(int id)
        {
            TileMeta o;
            if (!OrigMeta.TryGetValue(id, out o)) return false;
            var t = Info[id];
            return o.Name != t.Name || o.Category != t.Category || o.Description != t.Description;
        }
        public bool IsMetaEdited(int id) { return IsKeyEdited(id) || IsTextEdited(id); }

        /// <summary>Chiave originale del tile (quella che usa il codice del Creator).</summary>
        public string OrigKey(int id) { TileMeta o; return OrigMeta.TryGetValue(id, out o) ? o.Key : Info[id].Key; }

        void RememberMeta(int id) { if (!OrigMeta.ContainsKey(id)) OrigMeta[id] = Meta(id); }

        /// <summary>null se il nome va bene per tilenames.inc (lo mostra l'editor del gioco), altrimenti il problema.</summary>
        public static string NameProblem(string n)
        {
            if (string.IsNullOrEmpty(n)) return "Il nome non puo' essere vuoto.";
            if (n.Length > NameMax) return "Il nome puo' avere al massimo " + NameMax + " caratteri (ne ha " + n.Length + ").";
            var bad = n.Where(c => c < 32 || c > 126 || c == '"').Distinct().ToList();
            if (bad.Count > 0) return "Il nome lo mostra anche l'editor del gioco: solo caratteri ASCII senza accenti e senza virgolette (non va: " + string.Join(" ", bad) + ").";
            return null;
        }

        static string LineProblem(string what, string v)
        {
            return v != null && (v.Contains('\n') || v.Contains('\r') || v.Contains('\t')) ? what + ": niente a capo ne' tabulazioni." : null;
        }

        /// <summary>Nuovi nome, categoria e descrizione (da salvare). Restituisce null o il problema (e allora non cambia nulla).</summary>
        public string SetText(int id, string name, string category, string description)
        {
            if (id < 0 || id >= Count) return "Tile inesistente.";
            name = (name ?? "").Trim(); category = (category ?? "").Trim(); description = (description ?? "").Trim();
            string p = NameProblem(name) ?? LineProblem("Categoria", category) ?? LineProblem("Descrizione", description);
            if (p != null) return p;
            if (category.Length == 0) return "La categoria non puo' essere vuota.";
            var t = Info[id];
            if (t.Name == name && t.Category == category && t.Description == description) return null;
            RememberMeta(id);
            t.Name = name; t.Category = category; t.Description = description;
            Dirty = true;
            return null;
        }

        /// <summary>null se la chiave va bene come simbolo T_xxx, altrimenti il problema.</summary>
        public static string KeyFormatProblem(string k)
        {
            if (string.IsNullOrEmpty(k)) return "La chiave non puo' essere vuota.";
            if (!Regex.IsMatch(k, "^[A-Z][A-Z0-9_]{0,15}$")) return "La chiave: lettere maiuscole, cifre e _, prima una lettera, al massimo 16 caratteri.";
            if (k == "COUNT") return "COUNT e' riservata (T_COUNT = numero dei tile).";
            return null;
        }

        /// <summary>null se il tile id puo' prendere la chiave k, altrimenti il problema (formato, chiave di un altro tile,
        /// simbolo T_k gia' usato nel codice per altro).</summary>
        public string KeyProblem(string root, int id, string k)
        {
            string p = KeyFormatProblem(k);
            if (p != null) return p;
            int other;
            if (T.TryGetValue(k, out other) && other != id)
                return "La chiave " + k + " e' gia' del tile " + other + (Info[other].Key == k ? "" : " (e' la sua chiave originale, che il Creator usa ancora)") + ".";
            for (int i = 0; i < Count; i++)
                if (i != id && OrigKey(i) == k) return "La chiave " + k + " e' la chiave originale del tile " + i + ".";
            if (k != Info[id].Key && k != OrigKey(id))
            {
                var used = FindRefs(root, k);
                if (used.Count > 0) return "Il simbolo T_" + k + " compare gia' nel codice (" + used[0].File + ":" + used[0].Line + ").";
            }
            return null;
        }

        /// <summary>File di codice in cui si cercano le chiavi: src (asm, inc, Tcl), tools/*.py tranne gen_tiles.py (li' le chiavi
        /// sono le originali), docs/*.py. assets/ e' generato (tileset.inc lo riscrive Save), il Creator usa le chiavi originali.</summary>
        public static IEnumerable<string> CodeFiles(string root)
        {
            var list = new List<string>();
            string src = Path.Combine(root, "src");
            if (Directory.Exists(src))
                foreach (var pat in new[] { "*.asm", "*.inc", "*.tcl" })
                    list.AddRange(Directory.GetFiles(src, pat, SearchOption.AllDirectories));
            foreach (var d in new[] { "tools", "docs" })
            {
                string dir = Path.Combine(root, d);
                if (Directory.Exists(dir))
                    list.AddRange(Directory.GetFiles(dir, "*.py", SearchOption.TopDirectoryOnly)
                                           .Where(f => !Path.GetFileName(f).Equals("gen_tiles.py", StringComparison.OrdinalIgnoreCase)));
            }
            return list.OrderBy(f => f, StringComparer.OrdinalIgnoreCase);
        }

        static Regex RefRegex(string file, string key)
        {
            string k = Regex.Escape(key);
            return file.EndsWith(".py", StringComparison.OrdinalIgnoreCase)
                ? new Regex(@"\bT_" + k + @"\b|(?<=\[\s*)([""'])" + k + @"\1(?=\s*\])")
                : new Regex(@"\bT_" + k + @"\b");
        }

        /// <summary>Righe di codice che nominano la chiave: T_key (asm, Tcl, Python) e T["key"] (Python).</summary>
        public static List<KeyRef> FindRefs(string root, string key)
        {
            var r = new List<KeyRef>();
            if (string.IsNullOrEmpty(key)) return r;
            foreach (var f in CodeFiles(root))
            {
                var rx = RefRegex(f, key);
                Encoding enc; bool bom;
                string text = ReadText(f, out enc, out bom);
                if (text.IndexOf(key, StringComparison.Ordinal) < 0) continue;
                var lines = text.Split('\n');
                for (int i = 0; i < lines.Length; i++)
                    if (rx.IsMatch(lines[i]))
                        r.Add(new KeyRef { File = f.Substring(root.Length).TrimStart('\\', '/').Replace('\\', '/'), Line = i + 1, Text = lines[i].TrimEnd('\r').Trim() });
            }
            return r;
        }

        /// <summary>Testo del file: UTF-8 se lo e', altrimenti Latin-1 (cosi' si riscrive identico).</summary>
        static string ReadText(string f, out Encoding enc, out bool bom)
        {
            var b = File.ReadAllBytes(f);
            bom = b.Length >= 3 && b[0] == 0xEF && b[1] == 0xBB && b[2] == 0xBF;
            int skip = bom ? 3 : 0;
            try
            {
                enc = new UTF8Encoding(false, true);
                return enc.GetString(b, skip, b.Length - skip);
            }
            catch (DecoderFallbackException)
            {
                enc = Encoding.GetEncoding(28591);
                return enc.GetString(b, skip, b.Length - skip);
            }
        }

        /// <summary>Riferimenti del codice del Creator alla chiave originale (solo informativo: restano validi grazie all'alias).</summary>
        public static int CreatorRefs(string root, string origKey)
        {
            string dir = Path.Combine(root, "tools", "Creator");
            if (!Directory.Exists(dir) || string.IsNullOrEmpty(origKey)) return 0;
            string q = "\"" + origKey + "\"";
            return Directory.GetFiles(dir, "*.cs", SearchOption.AllDirectories)
                            .Where(f => f.IndexOf(Path.DirectorySeparatorChar + "obj" + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase) < 0)
                            .Sum(f => Regex.Matches(File.ReadAllText(f), Regex.Escape(q)).Count);
        }

        /// <summary>
        /// Rinomina la chiave del tile: sostituisce T_vecchia / T["vecchia"] nei file di codice (CodeFiles) e aggiorna il tileset
        /// in memoria (poi serve Save, che riscrive tileset.inc, catalog.json e tile_edits.json). Restituisce i file cambiati.
        /// </summary>
        public List<string> RenameKey(string root, int id, string newKey)
        {
            string p = KeyProblem(root, id, newKey);
            if (p != null) throw new InvalidOperationException(p);
            string old = Info[id].Key;
            var changed = new List<string>();
            if (old == newKey) return changed;
            // prima tutto in memoria, poi si scrive: un errore di lettura non lascia il codice a meta'
            var writes = new List<Tuple<string, byte[]>>();
            foreach (var f in CodeFiles(root))
            {
                Encoding enc; bool bom;
                string text = ReadText(f, out enc, out bom);
                if (text.IndexOf(old, StringComparison.Ordinal) < 0) continue;
                string nt = RefRegex(f, old).Replace(text, m => m.Value.StartsWith("T_", StringComparison.Ordinal) ? "T_" + newKey : m.Value.Substring(0, 1) + newKey + m.Value.Substring(m.Value.Length - 1));
                if (nt == text) continue;
                var body = enc.GetBytes(nt);
                writes.Add(Tuple.Create(f, bom ? new byte[] { 0xEF, 0xBB, 0xBF }.Concat(body).ToArray() : body));
            }
            foreach (var w in writes)
            {
                File.WriteAllBytes(w.Item1, w.Item2);
                changed.Add(w.Item1.Substring(root.Length).TrimStart('\\', '/').Replace('\\', '/'));
            }
            RememberMeta(id);
            if (T.ContainsKey(old) && T[old] == id && old != OrigMeta[id].Key) T.Remove(old);   // la chiave originale resta come alias
            T[newKey] = id;
            Info[id].Key = newKey;
            Dirty = true;
            return changed;
        }

        // ---- scrittura dei file generati (stesso formato di tools/gen_tiles.py)

        /// <summary>Riscrive le righe T_xxx equ id di tileset.inc con le chiavi attuali.</summary>
        string WriteKeys(string inc)
        {
            return Regex.Replace(inc, @"^T_(\w+)([ \t]+)equ[ \t]+(\d+)", m =>
            {
                int id = int.Parse(m.Groups[3].Value);
                if (m.Groups[1].Value == "COUNT" || id >= Count) return m.Value;
                return string.Format("T_{0,-7} equ {1}", Info[id].Key, id);
            }, RegexOptions.Multiline);
        }

        static string JsonStr(string s)
        {
            var sb = new StringBuilder("\"");
            foreach (char c in s ?? "")
            {
                if (c == '"') sb.Append("\\\"");
                else if (c == '\\') sb.Append("\\\\");
                else if (c == '\n') sb.Append("\\n");
                else if (c == '\r') sb.Append("\\r");
                else if (c == '\t') sb.Append("\\t");
                else if (c < 32) sb.AppendFormat("\\u{0:x4}", (int)c);
                else sb.Append(c);
            }
            return sb.Append('"').ToString();
        }

        /// <summary>catalog.json come lo scrive gen_tiles.py (json.dump indent=1, ensure_ascii=False).</summary>
        string CatalogJson()
        {
            var sb = new StringBuilder("[\n");
            for (int i = 0; i < Count; i++)
            {
                var t = Info[i];
                sb.Append(" {\n");
                sb.Append("  \"id\": " + i + ",\n");
                sb.Append("  \"key\": " + JsonStr(t.Key) + ",\n");
                sb.Append("  \"nome\": " + JsonStr(t.Name) + ",\n");
                sb.Append("  \"categoria\": " + JsonStr(t.Category) + ",\n");
                sb.Append("  \"classe\": " + JsonStr(ClassNames[(int)t.Class]) + ",\n");
                sb.Append("  \"descrizione\": " + JsonStr(t.Description) + "\n");
                sb.Append(i < Count - 1 ? " },\n" : " }\n");
            }
            return sb.Append("]").ToString();
        }

        /// <summary>tilenames.inc come lo scrive gen_tiles.py (24 byte per nome).</summary>
        string NamesInc()
        {
            var sb = new StringBuilder("; generato da tools/gen_tiles.py - nomi dei tile, 24 byte ciascuno\ntile_names:\n");
            for (int i = 0; i < Count; i++)
            {
                string n = Info[i].Name;
                sb.Append("        db \"" + n + "\"" + string.Concat(Enumerable.Repeat(",0", 24 - n.Length)) + "\n");
            }
            return sb.ToString();
        }

        /// <summary>Byte della tabella tile_names (Count x 24) letti da tilenames.inc (null se non si legge).</summary>
        static byte[] NamesBytes(string inc, int count)
        {
            var data = new List<byte>();
            foreach (Match m in Regex.Matches(inc, "^\\s*db \"([^\"]*)\"((?:,0)*)\\s*$", RegexOptions.Multiline))
            {
                var row = new byte[24];
                var nb = Encoding.ASCII.GetBytes(m.Groups[1].Value);
                if (nb.Length > 23) return null;
                Array.Copy(nb, row, nb.Length);
                data.AddRange(row);
            }
            return data.Count >= count * 24 ? data.Take(count * 24).ToArray() : null;
        }

        byte[] NamesBytes() { return NamesBytes(NamesInc(), Count); }

        /// <summary>Testi e chiave originali da tile_edits.json ("orig_meta"; i campi mancanti sono uguali a quelli attuali).</summary>
        void LoadOrigMeta(int id, Dictionary<string, object> e)
        {
            object o;
            if (!e.TryGetValue("orig_meta", out o) || !(o is Dictionary<string, object>)) return;
            var d = (Dictionary<string, object>)o;
            var m = Meta(id);
            if (d.TryGetValue("key", out o)) m.Key = Convert.ToString(o);
            if (d.TryGetValue("name", out o)) m.Name = Convert.ToString(o);
            if (d.TryGetValue("category", out o)) m.Category = Convert.ToString(o);
            if (d.TryGetValue("description", out o)) m.Description = Convert.ToString(o);
            OrigMeta[id] = m;
            if (m.Key.Length > 0 && !T.ContainsKey(m.Key)) T[m.Key] = id;     // alias: il codice del Creator usa la chiave originale
        }

        /// <summary>Parte "meta" / "orig_meta" del record di tile_edits.json (solo i campi cambiati), "" se non ci sono.</summary>
        string MetaJson(int id)
        {
            if (!IsMetaEdited(id)) return "";
            var o = OrigMeta[id]; var t = Info[id];
            var now = new List<string>(); var was = new List<string>();
            Action<string, string, string> add = (f, a, b) => { if (a != b) { now.Add(JsonStr(f) + ": " + JsonStr(a)); was.Add(JsonStr(f) + ": " + JsonStr(b)); } };
            add("key", t.Key, o.Key); add("name", t.Name, o.Name); add("category", t.Category, o.Category); add("description", t.Description, o.Description);
            return ",\n   \"meta\": {" + string.Join(", ", now) + "},\n   \"orig_meta\": {" + string.Join(", ", was) + "}";
        }
    }
}
