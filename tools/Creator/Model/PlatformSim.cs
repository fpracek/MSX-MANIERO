using System.Collections.Generic;

namespace IlManiero.Creator.Model
{
    /// <summary>Percorso di una piattaforma mobile come lo calcola il gioco all'avvio del livello.</summary>
    public class PlatformPath
    {
        public int Col, Row;        // cella del marcatore (estremo sinistro / superiore della tavola, larga 2 caselle)
        public bool Vertical;
        public int Cells;           // caselle (H) o righe (V) percorse
        public bool Ignored;        // terza piattaforma o oltre: il gioco toglie il marcatore e basta
        public const int MaxH = 12, MaxV = 6;
    }

    /// <summary>
    /// Piattaforme mobili simulate con le regole di src/platforms.asm (pl_init / plx_add), che girano solo nei livelli alti:
    ///  - si scorre la mappa riga per riga; le prime 2 piattaforme valgono, le altre spariscono;
    ///  - prima di pl_init il gioco toglie dalla mappa i marcatori dei nemici (tall_markers) e ogni piattaforma toglie il proprio
    ///    marcatore prima di calcolare il percorso (quelli delle piattaforme successive sono ancora li' e fermano);
    ///  - H (PLATH): caselle vuote a destra della tavola, dalla colonna del marcatore + 2, fino al primo tile non vuoto, al bordo
    ///    destro o a 12 caselle;
    ///  - V (PLATV): righe sotto la tavola in cui entrambe le colonne sono vuote, fino all'ultima riga o a 6 righe.
    /// </summary>
    public static class PlatformSim
    {
        public static List<PlatformPath> Paths(Level l, TileSet ts)
        {
            var res = new List<PlatformPath>();
            int ph, pv;
            if (!ts.T.TryGetValue("PLATH", out ph)) ph = -1;
            if (!ts.T.TryGetValue("PLATV", out pv)) pv = -1;
            if (ph < 0 && pv < 0) return res;

            var m = new int[l.W, l.H];
            for (int r = 0; r < l.H; r++)
                for (int c = 0; c < l.W; c++)
                    m[c, r] = ts.IsEnemy(l[c, r]) ? 0 : l[c, r];

            int used = 0;
            for (int r = 0; r < l.H; r++)
                for (int c = 0; c < l.W; c++)
                {
                    int t = m[c, r];
                    if (t != ph && t != pv) continue;
                    m[c, r] = 0;
                    var p = new PlatformPath { Col = c, Row = r, Vertical = t == pv };
                    res.Add(p);
                    if (used >= 2) { p.Ignored = true; continue; }
                    used++;
                    if (!p.Vertical)
                        for (int x = c + 2; x < l.W && p.Cells < PlatformPath.MaxH && m[x, r] == 0; x++) p.Cells++;
                    else
                        for (int y = r + 1; y < l.H && p.Cells < PlatformPath.MaxV && m[c, y] == 0 && (c + 1 >= l.W || m[c + 1, y] == 0); y++) p.Cells++;
                }
            return res;
        }
    }
}
