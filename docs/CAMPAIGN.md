# La campagna (5 livelli alti: La Torre + 4 dalla ROM di Il Maniero)

> **Stato attuale (26/12/2026).** I livelli sono stati ritoccati col Creator: la fonte sono `assets/levels/*.lvl` e `assets/campaign.bin`.
> **Non rilanciare `make_levels.py` / `make_tall.py`**: sovrascriverebbero le modifiche. Quanto segue sui generatori descrive l'importazione iniziale.

I livelli fissi stanno nel segmento 6 della ROM (`assets/campaign.bin`) e sono stati generati con `python tools/make_levels.py`, che usa
`tools/make_tall.py` su `tools/levels_rom.json`. Quel file viene da `python tools/import_rom_levels.py`: legge le mappe estratte
dalla ROM (`assets/maniero/rom/rom_levelN.bin`), le ridisegna con `MANIERO.png` e riconosce i tile 16x16 per confronto con il
tileset ridisegnato (`assets/maniero/tiles.png`); monete, chiave, cuore, scale, forzieri, botti e porte si cercano per confronto
di modello. (I vecchi livelli 64x25 del repository pubblico restano in `tools/import_maniero_levels.py`, `OLDLEVELS=1`.)

## Fedelta' all'originale
- **Dalla ROM giocabile di Fausto e Nicola** (`ilmanor.rom`), non dal repository pubblicato (piu' vecchio, livelli alti una sola
  schermata e senza scorrimento verticale). I livelli sono 64x64 tile da 8 px (512x512 px): qui 32x32 celle da 16 px con
  **scorrimento verticale a finestra** e HUD in alto/in basso (docs/TALL.md). La ROM contiene 3 mappe distinte (0x50000,
  0x5C000, 0x60000; 0x70000 e' una copia della prima): sono i 4 stage originali, oggi livelli 2-5 (lo stage 2 ha la mappa del 1).
- I nemici si leggono dalla tabella RAM della ROM (posizione, sprite, IA); le monete, la chiave, le scale sono tile della mappa.
  L'ingresso e' in basso a sinistra, l'uscita e' la porta in alto.
- Le celle da 16 px approssimano la griglia da 8 px dell'originale; dove un elemento cade a mezza cella si sceglie la cella piu'
  vicina (`tools/make_tall.py`, `PATCHES` per i ritocchi a mano).

- I pali di legno (tile 15-18, 22-23) che stanno direttamente sopra una scala la prolungano (il palo e' parte della scala, come nell'originale): la scala a destra di Cellar sale cosi' fino alla riga 17 (`tools/import_rom_levels.py`). I pali isolati restano decorazione.

| # | Livello | Contenuto |
|---|---|---|
| 1 | La Torre | livello nuovo; 4 nemici, checkpoint, divisa da poliziotto, forziere casuale |
| 2 | Cellar | tre piani, scale a sinistra e al centro; capo e seguace, pistola, pagina, reliquiario |
| 3 | Cellar II | dalla stessa mappa originale di Cellar, 6 nemici; due piattaforme verticali, pagina, reliquiario |
| 4 | Great Hall | grande sala a 5 piani con scale ai lati; 3 nemici, pistola, pagina, reliquiario |
| 5 | Tower | torre con ripiani; 2 nemici e il boss (niente porta), pistola, pagina, reliquiario |

Finale, cartelli dei capitoli, musica e classifica del server sono allineati ai 5 livelli (prova: `src/tests/t_finale.tcl`).

## Verifiche automatiche (`make_levels.py`)
1. Modello dell'editor (`swreach.asm`): ogni moneta/gemma/chiave e l'uscita sono raggiungibili.
2. Pianificatore (camminata, caduta, salti di buche e gradini, salti con rialzo, scale): esiste un percorso partenza -> chiave
   -> uscita (per i livelli alti: 32 righe).
3. `src/tests/t_campbot.tcl` (`TALL=1 LEVEL=N`): un bot segue il percorso nella campagna vera (menu) con salti automatici.
   **Stato** (prima dei ritocchi, numeri di allora): il livello 4 (Tower) si completa; i livelli 1-3 (Cellar, Cellar II, Great Hall) no (si incastra in punti stretti), il
   pianificatore li dichiara raggiungibili.
4. `t_tall.tcl`, `t_tall2.tcl` (due giocatori), `t_tall3.tcl` (vite, game over): scorrimento verticale, HUD, punteggi.
