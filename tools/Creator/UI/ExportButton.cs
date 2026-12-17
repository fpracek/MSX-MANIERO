using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    /// <summary>Pulsante "Esporta PNG" delle schede Tile e Sprite: la figura scelta, tutte in un foglio o un file per figura.
    /// Scala, trasparenza e ultima cartella restano nelle impostazioni locali.</summary>
    public class ExportButton : ToolStripDropDownButton
    {
        readonly string _what;                          // "tile" o "sprite": nomi dei file e chiavi delle impostazioni
        readonly Func<List<PngItem>> _items;
        readonly Func<int> _current;
        readonly Func<Color[]> _pal;
        readonly Action<string> _say;
        readonly ToolStripMenuItem _one, _trans;
        readonly List<ToolStripMenuItem> _scales = new List<ToolStripMenuItem>();
        int _scale = 1;

        /// <param name="askTransparent">true = voce "Colore 0 trasparente" (tile); false = sempre trasparente (sprite)</param>
        public ExportButton(string what, bool askTransparent, Func<List<PngItem>> items, Func<int> current, Func<Color[]> pal, Action<string> say) : base("Esporta PNG")
        {
            _what = what; _items = items; _current = current; _pal = pal; _say = say;
            ToolTipText = "Salva " + (what == "tile" ? "i tile" : "gli sprite") + " come immagini PNG con la palette del gioco (anche le modifiche non salvate)";
            _one = new ToolStripMenuItem("Solo " + (what == "tile" ? "questo tile..." : "questo frame..."), null, (s, e) => One());
            DropDownItems.Add(_one);
            DropDownItems.Add(new ToolStripMenuItem("Tutti in un foglio (16 per riga)...", null, (s, e) => Sheet()));
            DropDownItems.Add(new ToolStripMenuItem("Tutti, un file per ciascuno...", null, (s, e) => Each()));
            DropDownItems.Add(new ToolStripSeparator());
            int.TryParse(Project.GetSetting("export_scale", "1"), out _scale);
            if (!PngExport.Scales.Contains(_scale)) _scale = 1;
            var sc = new ToolStripMenuItem("Ingrandimento");
            foreach (int z in PngExport.Scales)
            {
                int zz = z;
                var m = new ToolStripMenuItem(z + "x  (" + 16 * z + "x" + 16 * z + " pixel)", null, (s, e) => SetScale(zz)) { Tag = z };
                _scales.Add(m);
                sc.DropDownItems.Add(m);
            }
            DropDownItems.Add(sc);
            if (askTransparent)
            {
                _trans = new ToolStripMenuItem("Colore 0 (cielo) trasparente") { CheckOnClick = true, Checked = Project.GetSetting("export_trans0", "0") == "1" };
                _trans.CheckedChanged += (s, e) => Store("export_trans0", _trans.Checked ? "1" : "0");
                DropDownItems.Add(_trans);
            }
            DropDownOpening += (s, e) => { _one.Enabled = _current() >= 0; foreach (var m in _scales) m.Checked = (int)m.Tag == _scale; };
        }

        bool Transparent { get { return _trans == null || _trans.Checked; } }

        void SetScale(int z) { _scale = z; Store("export_scale", z.ToString()); }

        static void Store(string k, string v) { try { Project.SetSetting(k, v); } catch { } }

        static string LastDir
        {
            get { string d = Project.GetSetting("export_dir", ""); return Directory.Exists(d) ? d : Environment.GetFolderPath(Environment.SpecialFolder.MyPictures); }
        }

        Form Owner_ { get { return Owner != null ? Owner.FindForm() : null; } }

        string AskFile(string name)
        {
            using (var d = new SaveFileDialog { Filter = "PNG|*.png", FileName = name + ".png", InitialDirectory = LastDir, Title = "Esporta PNG" })
            {
                if (d.ShowDialog(Owner_) != DialogResult.OK) return null;
                Store("export_dir", Path.GetDirectoryName(d.FileName));
                return d.FileName;
            }
        }

        void Run(Action a, string done)
        {
            try { a(); _say(done); }
            catch (Exception ex) { MessageBox.Show(Owner_, "Esportazione non riuscita:\n" + ex.Message, "Esporta PNG", MessageBoxButtons.OK, MessageBoxIcon.Error); }
        }

        void One()
        {
            int i = _current();
            var all = _items();
            if (i < 0 || i >= all.Count) return;
            string f = AskFile(all[i].Name);
            if (f != null) Run(() => PngExport.SaveOne(all[i], _pal(), Transparent, _scale, f), "Esportato in " + f);
        }

        void Sheet()
        {
            var all = _items();
            string f = AskFile(_what == "tile" ? "tile_foglio" : "sprite_foglio");
            if (f != null) Run(() => PngExport.SaveSheet(all, _pal(), Transparent, _scale, f), all.Count + " figure esportate in " + f);
        }

        void Each()
        {
            var all = _items();
            string dir;
            using (var d = new FolderBrowserDialog { Description = "Cartella dove salvare i " + all.Count + " file PNG", SelectedPath = LastDir })
            {
                if (d.ShowDialog(Owner_) != DialogResult.OK) return;
                dir = d.SelectedPath;
            }
            Store("export_dir", dir);
            int old = all.Count(x => File.Exists(Path.Combine(dir, x.Name + ".png")));
            if (old > 0 && MessageBox.Show(Owner_, old + " file esistono gia' in\n" + dir + "\n\nSovrascriverli?", "Esporta PNG", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return;
            Run(() => PngExport.SaveEach(all, _pal(), Transparent, _scale, dir), all.Count + " file esportati in " + dir);
        }
    }
}
