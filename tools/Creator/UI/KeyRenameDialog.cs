using System;
using System.Drawing;
using System.Linq;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    /// <summary>
    /// Rinomina della chiave T_ di un tile: mostra le righe di codice che la usano (verranno cambiate), controlla la nuova chiave
    /// (formato, chiavi degli altri tile, simboli gia' usati) e chiede se compilare la ROM dopo, per verifica.
    /// </summary>
    public class KeyRenameDialog : Form
    {
        readonly TileSet _ts;
        readonly string _root;
        readonly int _id;
        readonly TextBox _key = new TextBox { CharacterCasing = CharacterCasing.Upper, Width = 200, MaxLength = 16 };
        readonly Label _state = new Label { AutoSize = false, Dock = DockStyle.Fill, Height = 36 };
        readonly ListView _refs = new ListView { Dock = DockStyle.Fill, View = View.Details, FullRowSelect = true, GridLines = true };
        readonly CheckBox _build = new CheckBox { Text = "Dopo la rinomina compila la ROM per verificare che sia tutto a posto", AutoSize = true, Checked = true };
        readonly Button _ok = new Button { Text = "Rinomina", Width = 100, DialogResult = DialogResult.None };
        readonly Timer _timer = new Timer { Interval = 300 };

        public string NewKey { get { return _key.Text.Trim(); } }
        public bool BuildAfter { get { return _build.Checked && _build.Enabled; } }

        public KeyRenameDialog(TileSet ts, string root, int id, string suggest)
        {
            _ts = ts; _root = root; _id = id;
            string cur = ts.Info[id].Key, orig = ts.OrigKey(id);
            Text = "Rinomina la chiave del tile " + id;
            Size = new Size(860, 560);
            StartPosition = FormStartPosition.CenterParent;
            MinimizeBox = false; MaximizeBox = false; ShowInTaskbar = false;

            var refs = TileSet.FindRefs(root, cur);
            int creator = TileSet.CreatorRefs(root, orig);
            var head = new Label
            {
                Dock = DockStyle.Top, Height = 86, Padding = new Padding(8, 8, 8, 0),
                Text = "Tile " + id + " (" + ts.Info[id].Name + "): chiave attuale T_" + cur + (orig != cur ? ", originale T_" + orig : "") + ".\r\n" +
                       (refs.Count == 0 ? "Nessuna riga di codice usa T_" + cur + ": cambia solo il tileset." :
                        "Le " + refs.Count + " righe qui sotto (" + refs.Select(r => r.File).Distinct().Count() + " file) usano T_" + cur + " e verranno cambiate.") + "\r\n" +
                       (creator > 0 ? "Il codice del Creator usa \"" + orig + "\" in " + creator + " punti: continua a funzionare (la chiave originale resta come alias), non si tocca.\r\n" : "") +
                       "La rinomina salva subito i tile (anche le altre modifiche ai tile non ancora salvate)."
            };
            var row = new FlowLayoutPanel { Dock = DockStyle.Top, Height = 34, Padding = new Padding(8, 4, 8, 0) };
            row.Controls.Add(new Label { Text = "Nuova chiave:  T_", AutoSize = true, Margin = new Padding(0, 6, 0, 0) });
            row.Controls.Add(_key);
            _refs.Columns.Add("file", 200);
            _refs.Columns.Add("riga", 50);
            _refs.Columns.Add("testo", 560);
            foreach (var r in refs) _refs.Items.Add(new ListViewItem(new[] { r.File, r.Line.ToString(), r.Text }));

            var bottom = new TableLayoutPanel { Dock = DockStyle.Bottom, Height = 76, ColumnCount = 3, Padding = new Padding(8, 4, 8, 6) };
            bottom.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            bottom.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            bottom.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            var cancel = new Button { Text = "Annulla", Width = 90, DialogResult = DialogResult.Cancel };
            bottom.Controls.Add(_state, 0, 0);
            bottom.Controls.Add(_ok, 1, 0);
            bottom.Controls.Add(cancel, 2, 0);
            bottom.Controls.Add(_build, 0, 1);
            bottom.SetColumnSpan(_build, 3);
            if (GameBuild.FindSjasm() == null) { _build.Enabled = false; _build.Text += " (sjasmplus non trovato)"; }

            Controls.Add(_refs);
            Controls.Add(row);
            Controls.Add(head);
            Controls.Add(bottom);
            AcceptButton = _ok;
            CancelButton = cancel;

            _key.Text = suggest ?? cur;
            _key.TextChanged += (s, e) => { _ok.Enabled = false; _state.Text = "..."; _timer.Stop(); _timer.Start(); };
            _timer.Tick += (s, e) => { _timer.Stop(); Check(); };
            _ok.Click += (s, e) => { if (Check()) { DialogResult = DialogResult.OK; Close(); } };
            Shown += (s, e) => { _key.SelectAll(); _key.Focus(); Check(); };
            FormClosed += (s, e) => _timer.Dispose();
        }

        bool Check()
        {
            string k = NewKey;
            string p = k == _ts.Info[_id].Key ? "La chiave e' gia' questa." : _ts.KeyProblem(_root, _id, k);
            _state.Text = p ?? "T_" + _ts.Info[_id].Key + " diventera' T_" + k + ".";
            _state.ForeColor = p == null ? Color.DarkGreen : Color.DarkRed;
            _ok.Enabled = p == null;
            return p == null;
        }
    }
}
