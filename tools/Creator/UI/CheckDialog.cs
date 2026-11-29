using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    /// <summary>
    /// Risultato di "Verifica livello". Resta aperta accanto all'editor:
    /// doppio clic su una riga porta all'oggetto o al tile, "Riesegui" ricontrolla.
    /// </summary>
    public class CheckDialog : Form
    {
        readonly Func<List<Issue>> _run;
        readonly Func<string> _levelName;
        readonly ListBox _list = new ListBox { Dock = DockStyle.Fill, Font = new Font("Consolas", 9.5f), IntegralHeight = false, DrawMode = DrawMode.OwnerDrawFixed, ItemHeight = 20, HorizontalScrollbar = true };
        readonly Label _summary = new Label { Dock = DockStyle.Top, Height = 26, Padding = new Padding(6, 6, 0, 0) };

        public event EventHandler<Issue> GoTo;

        public CheckDialog(Func<List<Issue>> run, Func<string> levelName)
        {
            _run = run;
            _levelName = levelName;
            Size = new Size(900, 380);
            StartPosition = FormStartPosition.CenterParent;
            MinimizeBox = false;
            ShowInTaskbar = false;

            var bottom = new FlowLayoutPanel { Dock = DockStyle.Bottom, Height = 38, FlowDirection = FlowDirection.RightToLeft, Padding = new Padding(4) };
            var close = new Button { Text = "Chiudi", AutoSize = true };
            close.Click += (s, e) => Close();
            var again = new Button { Text = "Riesegui", AutoSize = true };
            again.Click += (s, e) => Rerun();
            bottom.Controls.Add(close);
            bottom.Controls.Add(again);
            bottom.Controls.Add(new Label { Text = "Doppio clic su una riga = vai all'oggetto sulla mappa", AutoSize = true, ForeColor = Color.DimGray, Margin = new Padding(0, 8, 20, 0) });

            _list.DrawItem += DrawIssue;
            _list.DoubleClick += (s, e) => { var i = _list.SelectedItem as Issue; if (i != null && GoTo != null) GoTo(this, i); };
            _list.KeyDown += (s, e) => { if (e.KeyCode == Keys.Enter) { var i = _list.SelectedItem as Issue; if (i != null && GoTo != null) GoTo(this, i); } };

            Controls.Add(_list);
            Controls.Add(_summary);
            Controls.Add(bottom);
            Rerun();
        }

        public void Rerun()
        {
            var issues = _run();
            _list.BeginUpdate();
            _list.Items.Clear();
            foreach (var i in issues) _list.Items.Add(i);
            if (issues.Count == 0) _list.Items.Add("Nessun problema trovato.");
            _list.EndUpdate();
            int err = issues.Count(i => i.Level == Severity.Errore), warn = issues.Count(i => i.Level == Severity.Avviso);
            Text = "Verifica livello - " + _levelName();
            _summary.Text = string.Format("{0} errori, {1} avvisi, {2} note", err, warn, issues.Count - err - warn);
            _summary.ForeColor = err > 0 ? Color.Firebrick : warn > 0 ? Color.DarkGoldenrod : Color.ForestGreen;
        }

        void DrawIssue(object sender, DrawItemEventArgs e)
        {
            if (e.Index < 0) return;
            e.DrawBackground();
            object item = _list.Items[e.Index];
            var issue = item as Issue;
            Color c = issue == null ? Color.ForestGreen
                    : issue.Level == Severity.Errore ? Color.Firebrick
                    : issue.Level == Severity.Avviso ? Color.DarkGoldenrod : Color.SteelBlue;
            bool sel = (e.State & DrawItemState.Selected) != 0;
            using (var b = new SolidBrush(sel ? SystemColors.HighlightText : c))
                e.Graphics.DrawString(item.ToString(), e.Font, b, e.Bounds.X + 2, e.Bounds.Y + 2);
            e.DrawFocusRectangle();
        }
    }
}
