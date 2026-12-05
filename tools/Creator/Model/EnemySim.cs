using System;

namespace IlManiero.Creator.Model
{
    /// <summary>
    /// Escursione orizzontale reale di un nemico, simulata con le regole di src/enemy.asm (gb_step / gob_update / bat_update):
    ///  - goblin: passo di 1 px; si gira se davanti (x+13 a destra, x+2 a sinistra, y+8) c'e' un tile che blocca (blocks: solido,
    ///    colpibile, portone) o se davanti ai piedi (y+16) non c'e' ne' un tile che blocca ne' una piattaforma; con raggio R &gt; 0
    ///    torna indietro quando |x - x0| &gt;= R*16 (byte: R*16 mod 256, come nel motore);
    ///  - pipistrello: parte verso destra, si gira contro i muri (y+8) o quando finisce la durata dell'andata (R*16 px, 96 se R = 0).
    /// Fuori dalla mappa a sinistra/destra = solido, sotto = precipizio. I tile marcatore (partenza, nemici) nel gioco sono vuoti.
    /// L'IA (inseguitore, pauroso, dormiglione) cambia la direzione ma non i limiti: il risultato e' l'escursione massima.
    /// </summary>
    public static class EnemySim
    {
        /// <summary>Range in px dei limiti: xMin..xMax = posizioni (x del nemico, px) raggiunte; false se il nemico non poggia su nulla.</summary>
        public static bool Extent(Level l, TileSet ts, EnemyRec e, out int xMin, out int xMax)
        {
            bool bat = l[e.Col, e.Row] == ts.Bat;
            int x0 = e.Col * 16, y = e.Row * 16, x = x0, dir = 0;    // dir 0 = destra (ENT azzerato all'avvio), 1 = sinistra
            int rangePx = (e.Range * 16) & 0xFF;
            xMin = xMax = x0;
            if (!bat)
            {
                int under = Cls(l, ts, x0 + 8, y + 16);
                if (under != 1 && under != 2) return false;           // cade: niente pattuglia da mostrare
                for (int i = 0; i < 4096; i++)
                {
                    int nx = dir == 0 ? x + 1 : x - 1, fx = nx + (dir == 0 ? 13 : 2);
                    if (Cls(l, ts, fx, y + 8) == 1) dir ^= 1;
                    else
                    {
                        int g = Cls(l, ts, fx, y + 16);
                        if (g == 1 || g == 2) x = nx; else dir ^= 1;
                    }
                    if (rangePx > 0 && Math.Abs(x - x0) >= rangePx) dir = x < x0 ? 0 : 1;
                    xMin = Math.Min(xMin, x); xMax = Math.Max(xMax, x);
                }
            }
            else
            {
                int dur = rangePx > 0 ? rangePx : 96, cnt = dur;
                for (int i = 0; i < 4096; i++)
                {
                    int nx = dir == 0 ? x + 1 : x - 1, fx = nx + (dir == 0 ? 13 : 2);
                    if (Cls(l, ts, fx, y + 8) == 1) { dir ^= 1; cnt = dur; }
                    else if (--cnt == 0) { dir ^= 1; cnt = dur; }
                    else x = nx;
                    xMin = Math.Min(xMin, x); xMax = Math.Max(xMax, x);
                }
            }
            return true;
        }

        /// <summary>1 = blocca (come blocks), 2 = piattaforma, 0 = altro (anche precipizio sotto la mappa).</summary>
        static int Cls(Level l, TileSet ts, int px, int py)
        {
            if (px < 0 || px >= l.W * 16) return 1;
            if (py < 0 || py >= l.H * 16) return 0;
            int t = l[px >> 4, py >> 4];
            if (t == ts.Start || ts.IsEnemy(t)) return 0;
            switch (ts.Cls(t))
            {
                case TileClass.Solido: case TileClass.Colpibile: return 1;
                case TileClass.Marcatore: return t == ts.DoorT || t == ts.DoorB ? 1 : 0;
                case TileClass.Piattaforma: return 2;
                default: return 0;
            }
        }
    }
}
