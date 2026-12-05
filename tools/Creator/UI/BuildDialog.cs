using System;
using System.Drawing;
using System.Threading.Tasks;
using System.Windows.Forms;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    /// <summary>Compilazione della ROM (GameBuild) con l'uscita di sjasmplus; con launch = true, a compilazione riuscita avvia openMSX.</summary>
    public class BuildDialog : Form
    {
        readonly TextBox _log = new TextBox
        {
            Dock = DockStyle.Fill, Multiline = true, ReadOnly = true, ScrollBars = ScrollBars.Both, WordWrap = false,
            Font = new Font(FontFamily.GenericMonospace, 9f), BackColor = Color.Black, ForeColor = Color.Gainsboro,
        };
        readonly Label _state = new Label { Dock = DockStyle.Fill, TextAlign = ContentAlignment.MiddleLeft, Font = new Font(SystemFonts.DefaultFont, FontStyle.Bold) };
        readonly Button _close = new Button { Text = "Chiudi", Width = 90, Enabled = false };
        readonly string _root, _openmsx;
        readonly bool _launch;

        public bool Ok { get; private set; }

        public BuildDialog(string root, bool launch, string openmsx)
        {
            _root = root; _launch = launch; _openmsx = openmsx;
            Text = launch ? "Compila e avvia in openMSX" : "Compila";
            Size = new Size(900, 560);
            StartPosition = FormStartPosition.CenterParent;
            MinimizeBox = false;
            ShowInTaskbar = false;
            var bottom = new TableLayoutPanel { Dock = DockStyle.Bottom, Height = 40, ColumnCount = 2, Padding = new Padding(6, 4, 6, 4) };
            bottom.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            bottom.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
            bottom.Controls.Add(_state, 0, 0);
            bottom.Controls.Add(_close, 1, 0);
            _close.Click += (s, e) => Close();
            Controls.Add(_log);
            Controls.Add(bottom);
            AcceptButton = _close;
            CancelButton = _close;
            Shown += (s, e) => Start();
            FormClosing += (s, e) => { if (!_close.Enabled) e.Cancel = true; };   // non si chiude a meta' compilazione
        }

        void Log(string line)
        {
            if (IsDisposed) return;
            if (InvokeRequired) { BeginInvoke((Action<string>)Log, line); return; }
            _log.AppendText(line + Environment.NewLine);
        }

        async void Start()
        {
            _state.Text = "Compilazione in corso...";
            _state.ForeColor = SystemColors.ControlText;
            bool ok;
            try { ok = await Task.Run(() => GameBuild.Build(_root, Log)); }
            catch (Exception ex) { Log("ERRORE: " + ex.Message); ok = false; }
            Ok = ok;
            if (ok && _launch)
            {
                try
                {
                    GameBuild.Launch(_root, _openmsx);
                    Log("openMSX avviato: " + _openmsx + " (macchina " + TestRun.Machine + ")");
                    _state.Text = "Compilazione riuscita, gioco avviato in openMSX.";
                }
                catch (Exception ex)
                {
                    Log("ERRORE avvio openMSX: " + ex.Message);
                    _state.Text = "Compilazione riuscita, ma openMSX non si avvia.";
                    ok = false;
                }
            }
            else _state.Text = ok ? "Compilazione riuscita: dist/manor.rom aggiornata." : "Compilazione fallita: vedi i messaggi sopra.";
            _state.ForeColor = ok ? Color.DarkGreen : Color.DarkRed;
            _close.Enabled = true;
            _close.Focus();
            // compilazione e avvio riusciti: la finestra si chiude da sola
            if (ok && _launch) { var t = new Timer { Interval = 1500 }; t.Tick += (s, e) => { t.Dispose(); if (!IsDisposed) Close(); }; t.Start(); }
        }
    }
}
