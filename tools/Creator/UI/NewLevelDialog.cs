using System;
using System.Drawing;
using System.IO;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    /// <summary>Nuovo livello: nome del file, titolo, formato (normale 128x12 / alto 64x32), larghezza e contenuto iniziale.</summary>
    public class NewLevelDialog : Form
    {
        readonly TextBox _name = new TextBox { Width = 200 }, _title = new TextBox { Width = 200, MaxLength = 16 };
        readonly RadioButton _normal = new RadioButton { Text = "Normale 128 x 12 (editor del gioco, server)", AutoSize = true, Checked = true };
        readonly RadioButton _tall = new RadioButton { Text = "Alto 64 x 32 (campagna: scorrimento verticale, solo MSX2+)", AutoSize = true };
        readonly NumericUpDown _width = new NumericUpDown { Minimum = 16, Maximum = 127, Value = 32, Width = 70 };
        readonly CheckBox _frame = new CheckBox { Text = "Con cornice (pavimento, muri, partenza e portale)", AutoSize = true, Checked = true };
        readonly Project _p;

        public Level Result;

        public NewLevelDialog(Project p)
        {
            _p = p;
            Text = "Nuovo livello";
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = MinimizeBox = false;
            StartPosition = FormStartPosition.CenterParent;
            ShowInTaskbar = false;
            AutoSize = true;
            AutoSizeMode = AutoSizeMode.GrowAndShrink;
            Padding = new Padding(10);

            var t = new TableLayoutPanel { ColumnCount = 2, AutoSize = true, Dock = DockStyle.Fill };
            Action<string, Control> row = (l, c) => { t.Controls.Add(new Label { Text = l, AutoSize = true, Margin = new Padding(3, 6, 10, 3) }); t.Controls.Add(c); };
            _name.Text = p.NextFreeName("livello");
            _title.Text = "New level";
            row("File (assets/levels/...lvl)", _name);
            row("Titolo", _title);
            var kind = new FlowLayoutPanel { FlowDirection = FlowDirection.TopDown, AutoSize = true };
            kind.Controls.Add(_normal); kind.Controls.Add(_tall);
            row("Formato", kind);
            row("Colonne usate", _width);
            row("", _frame);
            _tall.CheckedChanged += (s, e) => { _width.Maximum = _tall.Checked ? Level.TallW : Level.NormalW - 1; if (_tall.Checked && _width.Value > 32) _width.Value = 32; };

            var ok = new Button { Text = "Crea", DialogResult = DialogResult.None, AutoSize = true };
            var cancel = new Button { Text = "Annulla", DialogResult = DialogResult.Cancel, AutoSize = true };
            ok.Click += (s, e) => Create();
            var b = new FlowLayoutPanel { FlowDirection = FlowDirection.RightToLeft, AutoSize = true, Dock = DockStyle.Fill };
            b.Controls.Add(cancel); b.Controls.Add(ok);
            t.Controls.Add(new Label()); t.Controls.Add(b);
            Controls.Add(t);
            AcceptButton = ok; CancelButton = cancel;
        }

        void Create()
        {
            string n = _name.Text.Trim();
            if (!Project.ValidFileName(n)) { MessageBox.Show(this, "Nome del file non valido (lettere, cifre, _ e -).", Text); return; }
            string path = Path.Combine(_p.LevelsDir, n + ".lvl");
            if (File.Exists(path)) { MessageBox.Show(this, "Il file esiste gia'.", Text); return; }
            Result = Make(_p.Tiles, _tall.Checked, (int)_width.Value, _frame.Checked, _title.Text);
            Result.FilePath = path;
            DialogResult = DialogResult.OK;
        }

        /// <summary>Livello nuovo; con cornice: muri ai lati, pavimento in fondo (e soffitto nei livelli alti), portale (partenza) e porta (uscita).</summary>
        public static Level Make(TileSet ts, bool tall, int width, bool frame, string title)
        {
            var l = new Level { W = tall ? Level.TallW : Level.NormalW, H = tall ? Level.TallH : Level.NormalH, Title = Level.SanitizeTitle(title) };
            l.Tiles = new byte[l.W * l.H];
            int brick = ts.T.ContainsKey("BRICK") ? ts.T["BRICK"] : 4;
            int floor = l.H - 2;                    // righe del pavimento: H-2 e H-1
            if (frame)
            {
                for (int c = 0; c < width; c++) { l[c, floor] = brick; l[c, floor + 1] = brick; if (tall) l[c, 0] = brick; }
                for (int r = 0; r < l.H; r++) { l[0, r] = brick; l[width - 1, r] = brick; }
                l[width - 3, floor - 2] = ts.DoorT;
                l[width - 3, floor - 1] = ts.DoorB;
            }
            l.StartX = 2; l.StartY = floor - 1;
            l[l.StartX, l.StartY - 1] = ts.PortT;
            l[l.StartX, l.StartY] = ts.PortB;
            l.Dirty = true;
            return l;
        }
    }
}
