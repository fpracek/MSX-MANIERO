using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;

namespace IlManiero.Creator.Model
{
    public enum Severity { Errore, Avviso, Info }

    public class Issue
    {
        public Severity Level;
        public string Text;
        public int Col = -1, Row = -1;      // cella da mostrare (facoltativa)
        public override string ToString()
        {
            return Level.ToString().ToUpperInvariant().PadRight(7) + "  " + (Col >= 0 ? "(" + Col + "," + Row + ")  " : "") + Text;
        }
    }

    public struct Step
    {
        public string Kind;   // run, up, down
        public int Col, Row;
        public override string ToString() { return Kind + " " + Col + " " + Row; }
    }

    /// <summary>
    /// Verifica di un livello. Riprende le regole di tools/make_levels.py:
    ///  - modello dell'editor del gioco (src/swreach.asm, tasto C): salto di 3 righe (7 su una molla), scale;
    ///  - pianificatore (camminata, caduta, salti di buche e gradini, scale): percorso partenza -> chiave -> uscita;
    /// e i limiti del motore (dimensioni, 16 nemici, tile 0..T_COUNT-1, campi dei record, 4096 byte del server).
    /// </summary>
    public class LevelCheck
    {
        readonly Level L;
        readonly TileSet T;
        readonly int W, H;

        public List<Step> Route;                 // percorso del bot (null = nessuno)
        public HashSet<int> Reach = new HashSet<int>();      // punti d'appoggio raggiungibili (porte aperte): r*W+c

        LevelCheck(Level l, TileSet t) { L = l; T = t; W = l.W; H = l.H; SX = l.StartX; SY = l.StartY; }
        /// <summary>Partenza usata dai controlli: quella del gioco (portale o START), altrimenti l'intestazione.</summary>
        int SX, SY;

        int Tile(int c, int r) { return c >= 0 && c < W && r >= 0 && r < H ? L.Tiles[r * W + c] : 0xFF; }
        int Cls(int t) { return t == 0xFF ? -1 : _gatesOpen && t == T.Gate ? 0 : (int)T.Cls(t); }
        /// <summary>I cancelli (T_GATE) contano come vuoti: una leva e' raggiungibile (toccarla li apre tutti, src/bullets.asm lv_x).</summary>
        bool _gatesOpen;
        int[] _low, _rch;                        // RC_LOW / RC_RCH del modello dell'editor (la seconda passata riparte da qui)
        bool HasGates() { return T.Gate >= 0 && Array.IndexOf(L.Tiles, (byte)T.Gate) >= 0; }
        IEnumerable<int> Levers() { return Enumerable.Range(0, W * H).Where(i => T.Lever >= 0 && L.Tiles[i] == T.Lever); }

        public static List<Issue> Run(Level l, TileSet ts) { List<Step> r; return Run(l, ts, out r); }

        public static List<Issue> Run(Level l, TileSet ts, out List<Step> route)
        {
            var k = new LevelCheck(l, ts);
            var list = new List<Issue>();
            k.Structure(list);
            route = null;
            if (!list.Any(i => i.Level == Severity.Errore && i.Text.StartsWith("Partenza")) && k.HasStart())
            {
                k.EditorModel(list);
                k.Planner(list);
                route = k.Route;
            }
            return list;
        }

        bool HasStart() { return L.Inside(SX, SY); }

        /// <summary>
        /// Cella della moneta bonus (src/bullets.asm, bm_init). Se il livello ha il record EP_BONUS (posizione scelta a mano con lo
        /// strumento Posiziona bonus) e' quella; altrimenti la prima moneta-tile (T_COIN) che il motore trova scorrendo la mappa
        /// grande BIG riga per riga. Livelli alti: dall'alto in basso, ogni riga da sinistra. Livelli normali: flat_conv (tall.asm)
        /// mette le colonne 0-62 nelle righe 0-11 di BIG e le colonne 63-126 nelle righe 16-27, quindi prima la meta' sinistra
        /// (riga per riga), poi quella destra. Null = nessuna moneta: la moneta bonus non compare.
        /// </summary>
        public static Point? BonusCoin(Level l, TileSet ts)
        {
            var auto = FirstCoin(l, ts);
            if (auto == null) return null;          // senza monete la moneta bonus non compare, anche se posizionata
            var b = l.BonusRec;
            return b != null && l.Inside(b.Col, b.Row) ? new Point(b.Col, b.Row) : auto;
        }

        /// <summary>La prima moneta nell'ordine di scansione del motore (posizione automatica della moneta bonus).</summary>
        public static Point? FirstCoin(Level l, TileSet ts)
        {
            if (ts.Coin < 0) return null;
            var halves = l.Tall ? new[] { new[] { 0, Math.Min(l.W, 63) } } : new[] { new[] { 0, Math.Min(l.W, 63) }, new[] { 63, Math.Min(l.W, 127) } };
            foreach (var h in halves)
                for (int r = 0; r < l.H; r++)
                    for (int c = h[0]; c < h[1]; c++)
                        if (l[c, r] == ts.Coin) return new Point(c, r);
            return null;
        }

        static Issue E(Severity s, string t, int c = -1, int r = -1) { return new Issue { Level = s, Text = t, Col = c, Row = r }; }

        // ------------------------------------------------------------------ struttura e limiti del motore
        void Structure(List<Issue> list)
        {
            var bonus = BonusCoin(L, T);
            if (bonus == null)
                list.Add(E(Severity.Avviso, "Nessuna moneta (COIN): la moneta bonus non compare (niente +100 ne' PERFECT)"));
            else
                list.Add(E(Severity.Info, string.Format(L.BonusRec != null
                               ? "Moneta bonus: colonna {0}, riga {1} (posizionata a mano; strumento Posiziona bonus, destro = automatica)"
                               : "Moneta bonus: colonna {0}, riga {1} (la prima moneta che il motore trova; strumento Posiziona bonus per sceglierla)",
                               bonus.Value.X, bonus.Value.Y), bonus.Value.X, bonus.Value.Y));
            var br = L.BonusRec;
            if (br != null)
            {
                if (L.Ents.Count(e => e.IsBonus) > 1) list.Add(E(Severity.Avviso, "Piu' record della moneta bonus: il motore usa il primo"));
                if (!L.Inside(br.Col, br.Row)) list.Add(E(Severity.Errore, "Moneta bonus fuori dalla mappa"));
                else
                {
                    int ct = L[br.Col, br.Row], cc = Cls(ct);
                    if (!L.Tall && br.Col > 126) list.Add(E(Severity.Errore, "Moneta bonus nella colonna 127: il motore non la legge (max 126)", br.Col, br.Row));
                    if (T.IsEnemy(ct)) list.Add(E(Severity.Errore, "Moneta bonus sulla cella di un nemico: il nemico prenderebbe il record come proprieta'", br.Col, br.Row));
                    else if (cc == 1 || cc == 3 || cc == 4 || cc == 6)
                        list.Add(E(Severity.Avviso, "Moneta bonus in una cella " + T.Cls(ct) + ": l'eroe non puo' raggiungerla", br.Col, br.Row));
                }
            }
            bool sizeOk = (W == Level.NormalW && H == Level.NormalH) || (W == Level.TallW && H == Level.TallH);
            if (!sizeOk)
                list.Add(E(Severity.Errore, string.Format("Dimensione {0}x{1}: il motore legge solo livelli 128x12 (normali) o 64x32 (alti)", W, H)));

            if (W == Level.NormalW && H == Level.NormalH)
                for (int r = 0; r < H; r++)
                    if (L[W - 1, r] != 0) { list.Add(E(Severity.Errore, "I livelli normali hanno al massimo 127 colonne: l'ultima (127) non viene giocata (il motore aggiunge una colonna vuota davanti)", W - 1, r)); break; }
            int used = L.UsedWidth();
            if (used == 0) { list.Add(E(Severity.Errore, "Mappa vuota")); return; }
            if (used < 16) list.Add(E(Severity.Avviso, "Il livello e' largo solo " + used + " colonne (una schermata ne mostra 16)"));

            var starts = new List<int>();     // tile START (vecchia partenza)
            var portals = new List<int>();    // portali (PORTB): la partenza
            int exits = 0, exitTops = 0, keys = 0, enemies = 0;
            for (int r = 0; r < H; r++)
                for (int c = 0; c < W; c++)
                {
                    int t = L[c, r];
                    if (t >= T.Count) list.Add(E(Severity.Errore, "Tile " + t + " inesistente (oltre T_COUNT = " + T.Count + "): il gioco lo rende vuoto", c, r));
                    if (t == T.Start) starts.Add(r * W + c);
                    if (t == T.PortB)
                    {
                        portals.Add(r * W + c);
                        if (r == 0 || L[c, r - 1] != T.PortT) list.Add(E(Severity.Avviso, "Portale (partenza) senza la parte alta (PORTT) sopra", c, r));
                    }
                    if (t == T.DoorB)
                    {
                        exits++;
                        if (r > 0 && L[c, r - 1] == T.DoorT) exitTops++;
                        else list.Add(E(Severity.Avviso, "Porta (uscita) senza la parte alta (DOORT) sopra", c, r));
                    }
                    if (t == T.Key) keys++;
                    if (T.IsEnemy(t)) enemies++;
                }

            // partenza: il portale (PORTB) o, senza portale, il tile START; l'intestazione deve indicare la stessa cella
            var es = L.EngineStart(T);
            if (es == null) list.Add(E(Severity.Errore, "Partenza: manca il portale (PORTT sopra PORTB) che indica dove parte l'eroe"));
            else if (es.Value.X != L.StartX || es.Value.Y != L.StartY)
                list.Add(E(Severity.Avviso, "Il gioco fa partire l'eroe dal " + (portals.Count > 0 ? "portale" : "tile START") + " in (" + es.Value.X + "," + es.Value.Y +
                           "), l'intestazione dice (" + L.StartX + "," + L.StartY + "): salvando si allinea", es.Value.X, es.Value.Y));
            if (portals.Count > 1) list.Add(E(Severity.Avviso, portals.Count + " portali: il gioco parte dal primo (in alto a sinistra)", portals[1] % W, portals[1] / W));
            if (portals.Count > 0 && starts.Count > 0) list.Add(E(Severity.Info, "C'e' anche il tile START: con il portale non serve (il gioco lo ignora)", starts[0] % W, starts[0] / W));
            if (portals.Count == 0 && starts.Count > 1) list.Add(E(Severity.Avviso, starts.Count + " tile START: il gioco parte dal primo", starts[1] % W, starts[1] / W));
            if (es != null)
            {
                SX = es.Value.X; SY = es.Value.Y;                   // i controlli seguenti partono da dove parte il gioco
                int below = L[SX, SY + 1];
                var cb = Cls(below);
                if (cb != 1 && cb != 2 && cb != 6)
                    list.Add(E(Severity.Info, "La partenza non poggia direttamente su un pavimento: l'eroe cade", SX, SY));
            }

            if (exits == 0) list.Add(E(Severity.Errore, "Manca l'uscita (porta: DOORT sopra DOORB)"));
            if (keys > 0) list.Add(E(Severity.Info, "C'e' una chiave: l'uscita si apre solo dopo averla presa"));

            // nemici
            if (enemies > Level.MaxEnemies)
                list.Add(E(Severity.Errore, enemies + " nemici: il motore ne gestisce al massimo " + Level.MaxEnemies + " (gli altri spariscono)"));
            if (L.Ents.Count > Level.MaxEnemies)
                list.Add(E(Severity.Errore, L.Ents.Count + " record (nemici + moneta bonus): al massimo " + Level.MaxEnemies));
            var seen = new HashSet<int>();
            foreach (var e in L.Ents)
            {
                if (e.IsBonus) continue;    // record della moneta bonus: controllato sopra
                if (!L.Inside(e.Col, e.Row)) { list.Add(E(Severity.Errore, "Record di nemico fuori dalla mappa")); continue; }
                if (!T.IsEnemy(L[e.Col, e.Row])) list.Add(E(Severity.Avviso, "Record di nemico senza goblin/pipistrello nella cella: non viene usato", e.Col, e.Row));
                if (!seen.Add(e.Row * W + e.Col)) list.Add(E(Severity.Avviso, "Due record per la stessa cella", e.Col, e.Row));
                if (e.Ai > 7) list.Add(E(Severity.Errore, "Comportamento " + e.Ai + " sconosciuto (0-7)", e.Col, e.Row));
                if (e.Speed < 1 || e.Speed > 3) list.Add(E(Severity.Errore, "Velocita' " + e.Speed + " fuori da 1-3", e.Col, e.Row));
                if (e.Hp < 1 || e.Hp > 3) list.Add(E(Severity.Errore, "Vita " + e.Hp + " fuori da 1-3", e.Col, e.Row));
                if (e.Detect < 1 || e.Detect > 15) list.Add(E(Severity.Errore, "Rilevamento " + e.Detect + " fuori da 1-15", e.Col, e.Row));
                if (e.Sprite > 3) list.Add(E(Severity.Errore, "Sprite " + e.Sprite + " sconosciuto (0-7)", e.Col, e.Row));
                if (L[e.Col, e.Row] == T.Goblin)
                {
                    int cb = Cls(L[e.Col, e.Row + 1]);
                    if (cb != 1 && cb != 2 && cb != 6) list.Add(E(Severity.Info, "Goblin senza pavimento sotto: cade", e.Col, e.Row));
                }
            }

            // dimensione del blob
            int size;
            try { size = L.Encode().Length; }
            catch (Exception ex) { list.Add(E(Severity.Errore, ex.Message)); return; }
            if (size > Level.ServerMaxSize) list.Add(E(Severity.Errore, "Blob di " + size + " byte: il server accetta al massimo " + Level.ServerMaxSize));
            else list.Add(E(Severity.Info, "Blob di " + size + " byte" + (L.Tall ? "" : " (server: max " + Level.ServerMaxSize + ")")));
            if (string.IsNullOrEmpty(L.Title)) list.Add(E(Severity.Avviso, "Titolo vuoto (si vede nel menu della campagna e nell'elenco del server)"));
        }

        // ------------------------------------------------------------------ modello dell'editor (swreach.asm / make_levels.check)
        /// <summary>Come rc_scan + rc_gs (swreach.asm, bullets.asm): prima a cancelli chiusi; se ci sono cancelli e una leva e'
        /// raggiungibile (criterio delle monete), di nuovo con i cancelli aperti.</summary>
        void EditorModel(List<Issue> list)
        {
            _gatesOpen = false;
            var coinOk = EditorReach(list);
            if (coinOk == null) return;
            if (HasGates())
            {
                var lever = Levers().Where(i => coinOk(i % W, i / W)).Select(i => (int?)i).FirstOrDefault();
                if (lever != null)
                {
                    _gatesOpen = true;
                    coinOk = EditorReach(null, true);         // come rc_pass2: si riparte da cio' che si raggiungeva a cancelli chiusi
                    list.Add(E(Severity.Info, "Controllo C del gioco: la leva si raggiunge, i cancelli si considerano aperti", lever.Value % W, lever.Value / W));
                }
                else if (Levers().Any())
                    list.Add(E(Severity.Avviso, "Controllo C del gioco: nessuna leva raggiungibile, i cancelli restano chiusi", Levers().First() % W, Levers().First() / W));
                else
                    list.Add(E(Severity.Avviso, "Ci sono cancelli (GATE) ma nessuna leva: restano chiusi per sempre"));
            }
            for (int r = 0; r < H; r++)
                for (int c = 0; c < W; c++)
                    if (T.IsPickup(Tile(c, r)) && !coinOk(c, r))
                        list.Add(E(L.Tall ? Severity.Avviso : Severity.Errore, "Controllo C del gioco: oggetto irraggiungibile", c, r));
            for (int r = 0; r < H; r++)
                for (int c = 0; c < W; c++)
                    if (Tile(c, r) == T.DoorB && !coinOk(c, r))
                        list.Add(E(L.Tall ? Severity.Avviso : Severity.Errore, "Controllo C del gioco: uscita irraggiungibile", c, r));
            _gatesOpen = false;
        }

        /// <summary>Una passata del modello: restituisce il criterio "raggiungibile" delle monete (null se la partenza non poggia;
        /// l'errore va in list se non e' null).</summary>
        Func<int, int, bool> EditorReach(List<Issue> list, bool keep = false)
        {
            if (!keep || _low == null) { _low = Enumerable.Repeat(255, W).ToArray(); _rch = Enumerable.Repeat(255, W).ToArray(); }
            var low = _low;
            var rch = _rch;
            Func<int, int, bool> stand = (c, r) =>
            {
                if (r >= H - 1) return false;
                int b = Tile(c, r + 1);
                if (b == 0xFF) return false;
                int cb = Cls(b);
                if (cb != 1 && cb != 2 && cb != 6) return false;
                int t = Tile(c, r);
                int ct = Cls(t);
                return t != 0xFF && ct != 1 && ct != 2 && ct != 3 && ct != 6;
            };
            Func<int, int, bool> upd = (c, r) =>
            {
                int e = Tile(c, r) == T.Spring ? 7 : 3;
                int a = Math.Max(r - e, 0);
                bool ch = false;
                if (a < rch[c]) { rch[c] = a; ch = true; }
                if (r < low[c]) { low[c] = r; ch = true; }
                return ch;
            };
            int sx = SX, rr0 = SY;
            while (rr0 < H && !stand(sx, rr0)) rr0++;
            if (rr0 >= H) { if (list != null) list.Add(E(Severity.Errore, "Partenza: sotto non c'e' nessun appoggio", SX, SY)); return null; }
            upd(sx, rr0);
            Func<int, bool> col = c =>
            {
                bool ch = false;
                int lo = Math.Max(c - 4, 0), hi = Math.Min(c + 4, W - 1), t = 255;
                for (int k = lo; k <= hi; k++) if (k != c && rch[k] < t) t = rch[k];
                if (t != 255)
                    for (int r = t; r < H - 1; r++)
                        if (stand(c, r) && upd(c, r)) ch = true;
                return ch;
            };
            Func<int, bool> lad = c =>
            {
                if (low[c] == 255 || Cls(Tile(c, low[c])) != 5) return false;
                int r0 = low[c], r = r0;
                while (r > 0 && Cls(Tile(c, r - 1)) == 5) r--;
                return r < r0 && upd(c, r);
            };
            bool changed = true;
            int guard = 0;
            while (changed && guard++ < 10000)
            {
                changed = false;
                for (int i = 0; i < 2 * W; i++)
                {
                    int c = i < W ? i : 2 * W - 1 - i;
                    if (col(c)) changed = true;
                    if (lad(c)) changed = true;
                }
            }
            Func<int, int, bool> coinOk = (c, r) =>
            {
                for (int k = Math.Max(c - 2, 0); k <= Math.Min(c + 2, W - 1); k++)
                {
                    int a = low[k];
                    if (a == 255) continue;
                    int d = a - r;
                    if (d < 4) return true;
                    if (d == 4) { int cb = Cls(Tile(c, r + 1)); if (cb != 1 && cb != 6) return true; }
                }
                return false;
            };
            return coinOk;
        }

        // ------------------------------------------------------------------ pianificatore (make_levels.plan)
        bool Full(int c, int r)
        {
            int t = Tile(c, r);
            if (t == 0xFF) return true;
            int k = Cls(t);
            return k == 1 || k == 6;
        }
        bool Stand(int c, int r)
        {
            if (r >= H - 1) return false;
            int b = Tile(c, r + 1);
            if (b == 0xFF) return false;
            int cb = Cls(b);
            return (cb == 1 || cb == 2 || cb == 6) && !Full(c, r) && Cls(Tile(c, r)) != 3;
        }
        bool Ladder(int c, int r) { return Cls(Tile(c, r)) == 5; }

        List<Step> Moves(int c, int r)
        {
            var o = new List<Step>();
            Action<int, int, string> add = (cc, rr, k) => o.Add(new Step { Col = cc, Row = rr, Kind = k });
            foreach (int d in new[] { -1, 1 })
            {
                int n = c + d;
                bool blocked = Full(n, r);
                if (blocked) { }
                else if (Stand(n, r)) add(n, r, "run");
                else if (!Ladder(n, r) && Cls(Tile(n, r)) != 3)
                {
                    int rr = r;
                    while (rr < H - 1 && !Full(n, rr + 1) && !Stand(n, rr))
                    {
                        rr++;
                        if (Cls(Tile(n, rr)) == 3) break;
                    }
                    if (rr < H - 1 && Stand(n, rr) && rr > r) add(n, rr, "run");
                }
                if (Ladder(n, r) && !blocked) add(n, r, "run");
                foreach (int k in new[] { 2, 3, 4 })              // salto di una buca
                {
                    int m = c + d * k;
                    bool clear = true;
                    for (int j = 1; j <= k; j++) if (Full(c + d * j, r)) { clear = false; break; }
                    if (Stand(m, r) && clear && !Stand(c + d, r)) { add(m, r, "run"); break; }
                }
                foreach (int k in new[] { 2, 3 })                 // salto di una buca verso un gradino di una riga
                {
                    int m = c + d * k;
                    bool clear = true;
                    for (int j = 1; j < k; j++) if (Full(c + d * j, r) || Full(c + d * j, r - 1)) { clear = false; break; }
                    if (Stand(m, r - 1) && !Full(m, r - 1) && clear && !Stand(c + d, r)) { add(m, r - 1, "run"); break; }
                }
                foreach (int up in new[] { 1, 2 })                // gradino
                {
                    if (!Full(n, r - up) && Stand(n, r - up))
                    {
                        bool clear = true;
                        for (int j = 1; j <= up; j++) if (Full(c, r - j)) { clear = false; break; }
                        if (clear) add(n, r - up, "run");
                    }
                }
            }
            if (Ladder(c, r))
            {
                int rt = r; while (Ladder(c, rt - 1)) rt--;
                int rb = r; while (Ladder(c, rb + 1)) rb++;
                if (rt != r) add(c, rt, "up");
                if (rb != r) add(c, rb, "down");
            }
            return o;
        }

        HashSet<int> Flood(int src)
        {
            var seen = new HashSet<int> { src };
            var q = new Queue<int>();
            q.Enqueue(src);
            while (q.Count > 0)
            {
                int n = q.Dequeue();
                foreach (var m in Moves(n % W, n / W))
                    if (seen.Add(m.Row * W + m.Col)) q.Enqueue(m.Row * W + m.Col);
            }
            return seen;
        }

        List<Step> Leg(int src, int goal)
        {
            var prev = new Dictionary<int, KeyValuePair<int, string>> { { src, new KeyValuePair<int, string>(-1, null) } };
            var q = new Queue<int>();
            q.Enqueue(src);
            bool found = false;
            while (q.Count > 0)
            {
                int cur = q.Dequeue();
                if (cur == goal) { found = true; break; }
                foreach (var m in Moves(cur % W, cur / W))
                {
                    int id = m.Row * W + m.Col;
                    if (!prev.ContainsKey(id)) { prev[id] = new KeyValuePair<int, string>(cur, m.Kind); q.Enqueue(id); }
                }
            }
            if (!found) return null;
            var steps = new List<Step>();
            for (int cur = goal; prev[cur].Key >= 0; cur = prev[cur].Key)
                steps.Add(new Step { Kind = prev[cur].Value, Col = cur % W, Row = cur / W });
            steps.Reverse();
            return steps;
        }

        void Planner(List<Issue> list)
        {
            int sx = SX, r = SY;
            while (r < H - 1 && !Stand(sx, r)) r++;
            if (!Stand(sx, r)) return;          // gia' segnalato dal modello dell'editor
            int cur = r * W + sx;

            var goals = new List<int>();
            for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (Tile(x, y) == T.Key) goals.Add(y * W + x);
            int exit = -1;
            for (int y = 0; y < H && exit < 0; y++) for (int x = 0; x < W; x++) if (Tile(x, y) == T.DoorB) { exit = y * W + x; break; }   // come swreach.asm
            bool hasKey = goals.Count > 0;

            _gatesOpen = false;
            Reach = Flood(cur);
            // leve e cancelli: se una leva e' alla portata (stessa tolleranza degli oggetti), il percorso passa prima dalla leva
            // (a cancelli chiusi) e da li' in poi i cancelli sono aperti
            int leverGoal = -1, leverCell = -1;
            if (HasGates())
            {
                foreach (int lv in Levers())
                {
                    leverGoal = Near(lv % W, lv / W);
                    if (leverGoal >= 0) { leverCell = lv; break; }
                }
                if (leverGoal >= 0) { var closed = Reach; _gatesOpen = true; Reach = Flood(cur); Reach.UnionWith(closed); }
                else if (Levers().Any()) list.Add(E(Severity.Avviso, "Pianificatore: nessuna leva alla portata dell'eroe, i cancelli restano chiusi", Levers().First() % W, Levers().First() / W));
            }

            // oggetti lontani da ogni punto raggiungibile (stessa tolleranza di make_levels.py: +-2 colonne, 0..3 righe sotto)
            for (int y = 0; y < H; y++)
                for (int x = 0; x < W; x++)
                {
                    if (!T.IsPickup(Tile(x, y))) continue;
                    bool ok = false;
                    for (int dx = -2; dx <= 2 && !ok; dx++)
                        for (int dy = 0; dy < 4 && !ok; dy++)
                        {
                            int cx = x + dx, cy = y + dy;
                            if (cx >= 0 && cx < W && cy >= 0 && cy < H && Reach.Contains(cy * W + cx)) ok = true;
                        }
                    if (!ok) list.Add(E(Severity.Avviso, "Pianificatore: oggetto fuori dalla portata dell'eroe", x, y));
                }

            if (exit < 0) { _gatesOpen = false; return; }
            goals.Add(exit);
            if (leverGoal >= 0) goals.Insert(0, leverGoal);

            var route = new List<Step>();
            for (int gi = 0; gi < goals.Count; gi++)
            {
                bool toLever = leverGoal >= 0 && gi == 0;
                _gatesOpen = leverGoal >= 0 && !toLever;           // la leva si raggiunge a cancelli chiusi, poi sono aperti
                var steps = Leg(cur, goals[gi]);
                if (steps == null)
                {
                    int g = toLever ? leverCell : goals[gi];
                    list.Add(E(Severity.Errore, gi == goals.Count - 1 ? "Pianificatore: nessun percorso fino all'uscita" :
                                                toLever ? "Pianificatore: nessun percorso fino alla leva" : "Pianificatore: nessun percorso fino alla chiave", g % W, g / W));
                    Route = null;
                    _gatesOpen = false;
                    return;
                }
                route.AddRange(steps);
                if (steps.Count > 0) cur = steps[steps.Count - 1].Row * W + steps[steps.Count - 1].Col;
            }
            Route = route;
            _gatesOpen = false;
            list.Add(E(Severity.Info, "Pianificatore: percorso partenza -> " + (leverGoal >= 0 ? "leva -> " : "") + (hasKey ? "chiave -> " : "") + "uscita trovato (" + route.Count + " passi)"));
        }

        /// <summary>Punto d'appoggio raggiungibile (Reach) da cui si tocca la cella (c, r): la cella stessa, se no il piu' vicino entro
        /// +-2 colonne e 0..3 righe sotto (la tolleranza degli oggetti). -1 se non c'e'.</summary>
        int Near(int c, int r)
        {
            if (Reach.Contains(r * W + c)) return r * W + c;
            for (int dy = 0; dy < 4; dy++)
                for (int d = 0; d <= 2; d++)
                    foreach (int dx in d == 0 ? new[] { 0 } : new[] { -d, d })
                    {
                        int cx = c + dx, cy = r + dy;
                        if (cx >= 0 && cx < W && cy >= 0 && cy < H && Reach.Contains(cy * W + cx)) return cy * W + cx;
                    }
            return -1;
        }
    }
}
