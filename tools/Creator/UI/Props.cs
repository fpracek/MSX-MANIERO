using System;
using System.ComponentModel;
using IlManiero.Creator.Model;

namespace IlManiero.Creator.UI
{
    public enum TipoNemico { Goblin, Pipistrello }

    /// <summary>Proprieta' del livello per il PropertyGrid (intestazione del blob).</summary>
    public class LevelProps
    {
        readonly Level _l;
        readonly Action _before, _after;
        readonly Action<int, int> _moveStart;

        public LevelProps(Level l, Action before, Action after, Action<int, int> moveStart) { _l = l; _before = before; _after = after; _moveStart = moveStart; }

        void Set(Action a) { _before(); a(); _l.Dirty = true; _after(); }

        [Category("1 Livello"), DisplayName("Titolo"), Description("Max 16 caratteri ASCII: si vede nel menu della campagna e nell'elenco del server.")]
        public string Titolo { get { return _l.Title; } set { Set(() => _l.Title = Level.SanitizeTitle(value)); } }

        [Category("1 Livello"), DisplayName("Tema"), Description("Sfondo e musica (byte theme dell'intestazione).")]
        public Tema Tema { get { return (Tema)Math.Min(2, _l.Theme); } set { Set(() => _l.Theme = (int)value); } }

        [Category("2 Partenza"), DisplayName("Colonna"), Description("Cella di partenza dell'eroe (tile START). Si sceglie anche con lo strumento Partenza.")]
        public int Colonna { get { return _l.StartX; } set { if (_l.Inside(value, _l.StartY)) { _before(); _moveStart(value, _l.StartY); _after(); } } }

        [Category("2 Partenza"), DisplayName("Riga")]
        public int Riga { get { return _l.StartY; } set { if (_l.Inside(_l.StartX, value)) { _before(); _moveStart(_l.StartX, value); _after(); } } }

        [Category("3 Info"), DisplayName("Formato"), ReadOnly(true)]
        public string Formato { get { return _l.Tall ? "alto " + _l.W + "x" + _l.H + " (scorrimento verticale, campagna)" : "normale " + _l.W + "x" + _l.H; } }

        [Category("3 Info"), DisplayName("Colonne usate"), ReadOnly(true), Description("Ultima colonna non vuota + 1: la camera non va oltre.")]
        public int Usate { get { return _l.UsedWidth(); } }

        [Category("3 Info"), DisplayName("Nemici"), ReadOnly(true)]
        public string Nemici { get { return _l.EnemyRecCount + " / " + Level.MaxEnemies + (_l.BonusRec != null ? " (+1 record: moneta bonus)" : ""); } }

        [Category("3 Info"), DisplayName("File"), ReadOnly(true)]
        public string File { get { return _l.FilePath ?? "(non salvato)"; } }
    }

    /// <summary>Record di un nemico (docs/LEVEL.md) per il PropertyGrid.</summary>
    public class EnemyProps
    {
        readonly EnemyRec _e;
        readonly Func<bool> _isBat;
        readonly Action<bool> _setBat;
        readonly Action _before, _after;

        public EnemyProps(EnemyRec e, Func<bool> isBat, Action<bool> setBat, Action before, Action after)
        { _e = e; _isBat = isBat; _setBat = setBat; _before = before; _after = after; }

        void Set(Action a) { _before(); a(); _after(); }
        static int Clamp(int v, int lo, int hi) { return Math.Max(lo, Math.Min(hi, v)); }

        [Category("1 Nemico"), DisplayName("Tipo"), Description("Tile marcatore: goblin (cammina) o pipistrello (vola di lato).")]
        public TipoNemico Tipo { get { return _isBat() ? TipoNemico.Pipistrello : TipoNemico.Goblin; } set { Set(() => _setBat(value == TipoNemico.Pipistrello)); } }

        [Category("1 Nemico"), DisplayName("Sprite"), Description("DelTipo = soldato per il goblin, medico per il pipistrello.")]
        public SpriteNemico Sprite { get { return (SpriteNemico)Clamp(_e.Sprite, 0, 3); } set { Set(() => _e.Sprite = (int)value); } }

        [Category("1 Nemico"), DisplayName("Colonna"), ReadOnly(true)]
        public int Colonna { get { return _e.Col; } }

        [Category("1 Nemico"), DisplayName("Riga"), ReadOnly(true)]
        public int Riga { get { return _e.Row; } }

        [Category("2 Comportamento"), DisplayName("Comportamento"),
         Description("Pattuglia; Dormiglione = si muove solo se l'eroe e' vicino; Inseguitore = se avvista l'eroe lo insegue a velocita' doppia, finche' non lo perde di vista per 5 secondi; Pauroso = fugge.")]
        public Comportamento Comportamento { get { return (Comportamento)Clamp(_e.Ai, 0, 7); } set { Set(() => _e.Ai = (int)value); } }

        [Category("2 Comportamento"), DisplayName("Velocita'"), Description("Lenta = un passo ogni 2 fotogrammi, Normale = un passo, Veloce = due passi.")]
        public Velocita Velocita { get { return (Velocita)Clamp(_e.Speed, 1, 3); } set { Set(() => _e.Speed = (int)value); } }

        [Category("2 Comportamento"), DisplayName("Raggio (tile)"),
         Description("0-15. 0 = illimitato (pipistrello: 6 tile); oltre il raggio dalla partenza torna indietro (pipistrello: durata dell'andata, verso destra). " +
                     "Il gioco usa raggio x 16 px in un byte: oltre 15 non funziona. La riga rossa sotto il nemico e' l'escursione reale (raggio, muri, bordi).")]
        public int Raggio { get { return _e.Range; } set { Set(() => _e.Range = Clamp(value, 0, 15)); } }

        [Category("2 Comportamento"), DisplayName("Vita"), Description("1-3 balzi sulla testa per ucciderlo.")]
        public int Vita { get { return _e.Hp; } set { Set(() => _e.Hp = Clamp(value, 1, 3)); } }

        [Category("2 Comportamento"), DisplayName("Rilevamento (tile)"), Description("1-15: distanza a cui l'eroe sveglia / attira / spaventa il nemico (cerchio sulla mappa).")]
        public int Rilevamento { get { return _e.Detect; } set { Set(() => _e.Detect = Clamp(value, 1, 15)); } }
    }
}
