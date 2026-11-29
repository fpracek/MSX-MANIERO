using System;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    /// <summary>Scheda "Campagna": ordine dei livelli del segmento 6 (assets/campaign.bin), spazio usato, salvataggio.</summary>
    public class CampaignTab : TabPage
    {
        Project _p;
        readonly ListBox _list = new ListBox { Dock = DockStyle.Fill, Font = new Font("Consolas", 10f), IntegralHeight = false };
        readonly ComboBox _add = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Width = 320 };
        readonly Label _info = new Label { Dock = DockStyle.Top, Height = 60, Padding = new Padding(6) };
        readonly PictureBox _preview = new PictureBox { Dock = DockStyle.Fill, SizeMode = PictureBoxSizeMode.Zoom, BackColor = Color.Black };

        public event EventHandler Changed;

        public CampaignTab()
        {
            Text = "Campagna";
            var bar = new FlowLayoutPanel { Dock = DockStyle.Top, AutoSize = true, Padding = new Padding(4) };
            bar.Controls.Add(new Label { Text = "Aggiungi:", AutoSize = true, Margin = new Padding(3, 7, 3, 3) });
            bar.Controls.Add(_add);
            bar.Controls.Add(Btn("Aggiungi", AddLevel));
            bar.Controls.Add(Btn("Su", () => MoveEntry(-1)));
            bar.Controls.Add(Btn("Giu'", () => MoveEntry(1)));
            bar.Controls.Add(Btn("Togli", Remove));
            bar.Controls.Add(Btn("Estrai in .lvl", Extract));
            bar.Controls.Add(Btn("Salva campagna", () => Save(true)));

            var split = new SplitContainer { Dock = DockStyle.Fill };
            split.HandleCreated += (s, e) => split.SplitterDistance = 420;
            split.Panel1.Controls.Add(_list);
            split.Panel2.Controls.Add(_preview);
            Controls.Add(split);
            Controls.Add(_info);
            Controls.Add(bar);
            _list.SelectedIndexChanged += (s, e) => ShowPreview();
        }

        static Button Btn(string t, Action a) { var b = new Button { Text = t, AutoSize = true }; b.Click += (s, e) => a(); return b; }

        public void SetProject(Project p) { _p = p; RefreshAll(); }

        public void RefreshAll()
        {
            if (_p == null) return;
            int sel = _list.SelectedIndex;
            _list.Items.Clear();
            int i = 1;
            foreach (var e in _p.Campaign.Entries)
            {
                bool stale = e.Level != null && e.Level.Dirty;
                _list.Items.Add((i++).ToString().PadLeft(2) + "  " + e.Label + (stale ? "   (modificato, non salvato)" : ""));
            }
            if (sel < 0 && _list.Items.Count > 0) sel = 0;
            if (sel >= 0 && sel < _list.Items.Count) _list.SelectedIndex = sel;
            _add.Items.Clear();
            foreach (var l in _p.Levels) _add.Items.Add(new LevelItem { L = l });
            if (_add.Items.Count > 0) _add.SelectedIndex = 0;
            var c = _p.Campaign;
            _info.Text = string.Format("{0} livelli, {1} byte su {2} del segmento 6 ({3}).   cp_n in campaign.asm = {4}{5}\r\n" +
                                       "Salvando, se il numero di livelli e' quello della ROM compilata si aggiorna anche il segmento 6 di dist/maniero.rom (si gioca subito); " +
                                       "altrimenti si aggiorna cp_n in editor/campaign.asm e la ROM va ricompilata (sh editor/build.sh)." +
                                       (c.NeedsRebuild ? "  ->  dist/maniero.rom ha un altro numero di livelli: ricompilare." : ""),
                c.Entries.Count, c.UsedBytes, Campaign.SegSize, c.UsedBytes > Campaign.SegSize ? "TROPPI" : (Campaign.SegSize - c.UsedBytes) + " liberi",
                c.CompiledCount, c.Dirty ? ".   (modifiche non salvate)" : ".");
            _info.ForeColor = c.UsedBytes > Campaign.SegSize ? Color.Firebrick : SystemColors.ControlText;
            ShowPreview();
        }

        class LevelItem { public Level L; public override string ToString() { return L.Name + "  -  " + L.Title + (L.Tall ? "  [alto]" : ""); } }

        void ShowPreview()
        {
            var old = _preview.Image;
            _preview.Image = null;
            if (old != null) old.Dispose();
            int i = _list.SelectedIndex;
            if (i < 0 || i >= _p.Campaign.Entries.Count) return;
            try
            {
                var l = Level.Decode(_p.Campaign.Entries[i].Blob);
                _preview.Image = _p.RenderLevel(l, Math.Max(16, l.Tall ? 32 : l.UsedWidth()), 1, true);
            }
            catch { }
        }

        void Touch() { _p.Campaign.Dirty = true; RefreshAll(); if (Changed != null) Changed(this, EventArgs.Empty); }

        void AddLevel()
        {
            var it = _add.SelectedItem as LevelItem;
            if (it == null) return;
            if (_p.Campaign.Entries.Count >= Campaign.MaxLevels) { MessageBox.Show(this, "Al massimo " + Campaign.MaxLevels + " livelli.", Text); return; }
            if (it.L.Dirty && MessageBox.Show(this, "Il livello ha modifiche non salvate: salvarlo prima?", Text, MessageBoxButtons.YesNo) == DialogResult.Yes)
                _p.SaveLevel(it.L);
            _p.Campaign.Add(it.L);
            Touch();
            _list.SelectedIndex = _list.Items.Count - 1;
        }

        void MoveEntry(int d)
        {
            int i = _list.SelectedIndex, j = i + d;
            var en = _p.Campaign.Entries;
            if (i < 0 || j < 0 || j >= en.Count) return;
            var t = en[i]; en[i] = en[j]; en[j] = t;
            Touch();
            _list.SelectedIndex = j;
        }

        void Remove()
        {
            int i = _list.SelectedIndex;
            if (i < 0) return;
            _p.Campaign.Entries.RemoveAt(i);
            Touch();
        }

        void Extract()
        {
            int i = _list.SelectedIndex;
            if (i < 0) return;
            var e = _p.Campaign.Entries[i];
            if (e.Level != null) { MessageBox.Show(this, "La voce e' gia' il file " + e.Level.FilePath, Text); return; }
            string n = _p.NextFreeName("campagna_");
            var l = Level.Decode(e.Blob);
            l.FilePath = Path.Combine(_p.LevelsDir, n + ".lvl");
            _p.Levels.Add(l);
            _p.SaveLevel(l);
            e.Level = l;
            RefreshAll();
            if (Changed != null) Changed(this, EventArgs.Empty);
        }

        /// <summary>Salva la campagna (chiamato anche da Salva tutto, senza messaggi se ok = false).</summary>
        public bool Save(bool verbose)
        {
            if (_p == null || (!verbose && !_p.Campaign.Dirty)) return true;
            try
            {
                var stale = _p.Campaign.Entries.Where(e => e.Level != null && e.Level.Dirty).ToList();
                if (stale.Count > 0 && verbose &&
                    MessageBox.Show(this, "Alcuni livelli della campagna hanno modifiche non salvate (" + string.Join(", ", stale.Select(e => e.Level.Name)) +
                                          ").\nSalvarli prima? (No = la campagna usa la versione su disco)", Text, MessageBoxButtons.YesNo) == DialogResult.Yes)
                    foreach (var e in stale) _p.SaveLevel(e.Level);
                string msg = _p.Campaign.Save();
                RefreshAll();
                if (verbose) MessageBox.Show(this, msg, "Campagna salvata", MessageBoxButtons.OK, MessageBoxIcon.Information);
                if (Changed != null) Changed(this, EventArgs.Empty);
                return true;
            }
            catch (Exception ex) { MessageBox.Show(this, ex.Message, "Campagna", MessageBoxButtons.OK, MessageBoxIcon.Error); return false; }
        }
    }
}
