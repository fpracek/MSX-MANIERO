# Classifiche per livello (tempo, oggetti, vite perse)

Ogni livello della campagna ha due classifiche gestite dal server: **soli** e **coppie**. Quando un giocatore supera un livello il gioco
mostra il risultato, lo manda al server e mostra il piazzamento e la tabella dei migliori. Una pagina web (opzionale) permette di
seguire la competizione dal browser.

## Cosa si misura (client: `src/hud.asm`, `src/netscore.asm`)
| Dato | Come si conta |
|---|---|
| **Tempo** | fotogrammi di gioco dall'avvio del livello fino alla vittoria (`r_t`, 16 bit, si ferma quando `p_win` = 1). Il gioco manda i fotogrammi e la frequenza (50/60 Hz, dal bit 7 di `002BH` del BIOS): e' il server a convertire in secondi |
| **Oggetti** | ogni raccolta passa da `hud_item_i`: monete, gemme, chiave, cuori (`r_it`, satura a 255) |
| **Vite perse** | ogni morte passa da `hud_die_i` (`r_dt`, satura a 255); una morte che porta al game over non produce risultato |

Le tre variabili stanno a `0xE380-0xE383` (zona libera tra gli anelli della partita online e il modulo di rete) e si azzerano a ogni
avvio di partita (`view_geo_i`). Contano anche nei livelli senza HUD (`sw_on`).

## Punti (calcolati dal server, il client non e' attendibile)
```
punti = max(0, 5000 + 100 * oggetti - 400 * vite_perse - 5 * secondi)      (secondi = decimi / 10)
```
Si classifica per punti decrescenti; a parita' vince il tempo minore, poi chi ha ottenuto il risultato per primo.
Per ogni livello e categoria si tiene **il risultato migliore di ogni giocatore** (o coppia): rigiocare non peggiora mai la classifica.
La formula e le costanti stanno in `net/server/scores.py` (`BASE`, `ITEM_PTS`, `DEATH_PTS`) e sono ripetute nella pagina web.

## Certificazione dei tempi (ticket + orologio del server)
Il server non puo' rigiocare la partita, ma puo' misurare il tempo reale con il proprio orologio:

1. **START** - quando un livello della campagna o del server comincia (`view_geo_i`, subito prima del primo fotogramma) il gioco chiede
   un **ticket**: un numero casuale a 32 bit, monouso, legato a utente, livello e categoria; il server annota l'ora (`t0`).
2. **SCORE** - alla fine il risultato riporta il ticket. Il server confronta il tempo dichiarato (`fotogrammi / hz`) con il tempo reale
   trascorso dal ticket (`reale`):
   ```
   dichiarato >= reale - 8 s - 2%     (il tempo reale include avvio, jingle, salvataggio e rete dopo la vittoria)
   dichiarato <= reale + 3 s
   ```
   Fuori da questi limiti il risultato e' respinto (stato 13, "Time does not match the clock"); senza ticket valido, riusato o di un altro
   utente/livello, stato 12. Il ticket si consuma comunque: ogni partita e' un tentativo.

Cosa impedisce: tempi inventati o modificati nel pacchetto, esecuzioni rallentate o a passi (TAS) e emulazione accelerata (turbo), perche'
il tempo del gioco non puo' scostarsi dall'orologio reale oltre la tolleranza. Un tempo certificato e' marcato con una spunta nella pagina web
e il valore `cert` (secondi reali) e' salvato in `scores.json`.

**Limiti, da dire chiaramente.** (1) La tolleranza di 8 s e' il margine che un giocatore disonesto puo' recuperare (a 5 punti al secondo sono
40 punti). (2) Oggetti e vite perse sono dichiarati dal client e il server non li puo' controllare: chi modifica il gioco puo' dichiarare
oggetti in piu' o zero morti, e gli oggetti pesano molto di piu' del tempo. La verifica completa richiederebbe che il client mandi il registro
dei tasti e che il server rigiochi la partita (per esempio con openMSX senza schermo) e confronti l'esito: fattibile, ma e' un lavoro a parte.
(3) Se il giocatore non ha utente/chiave o il server non risponde all'avvio, non c'e' ticket e a fine partita compare "No certified start -
not ranked": il risultato resta visibile ma non entra in classifica.

## Categorie
| Cat. | Quando | Classifica |
|---|---|---|
| 1 | un giocatore | **soli** |
| 2 | due giocatori sullo stesso computer (`p_two`) | **coppie**, voce `utente+2P` |
| 3 | partita online in due (`o_net`, relay del server) | **coppie**, voce `utenteA+utenteB` |

**Coppie online.** Le due macchine fanno la stessa partita in lockstep, quindi tempo, oggetti e vite coincidono. Ognuna manda il proprio
risultato con il numero di stanza; il server registra subito il primo (voce `utente+?`) e, quando entro 120 s arriva il secondo con gli
stessi valori e la stessa stanza, completa la voce con entrambi i nomi (ordinati alfabeticamente). Se il partner non invia nulla la voce
resta col solo nome.

## Uso nel gioco
- **Dopo la vittoria** (campagna): la corsa parte subito, in silenzio (server muto: fino a ~3 s di schermo nero); poi il riepilogo e la schermata
  *LEVEL CLEARED!* con tempo, oggetti, vite perse e l'esito dell'invio: "Rank n of N",
  punti e la pagina della tabella. SINISTRA/DESTRA cambiano pagina (8 voci), ESC o INVIO tornano all'elenco.
- **Dal menu della campagna**: **TAB** apre la classifica del livello selezionato (senza giocare).
- Serve l'utente/chiave nelle **NETWORK SETTINGS** (le stesse della pubblicazione). Senza utente il risultato si vede lo stesso e la
  tabella resta consultabile; senza rete compare "Network not available".
- Il server rifiuta le corse sotto i 150 fotogrammi (stato 11), le chiavi errate (stato 1) e i tempi non certificati (stati 12 e 13).

- **Livelli del server**: valgono come quelli della campagna (livello = id del server, bit 15 a 0). Dopo aver scaricato e superato un
  livello da `SERVER LEVELS` compare lo stesso risultato; nell'elenco **TAB** apre la classifica della voce selezionata. Il titolo mostra
  "SERVER LEVEL <id>". (Il browser accetta solo livelli piatti 128x12 pubblicati dall'editor: i livelli alti di esempio del server non si
  possono scaricare da li', e' una limitazione che c'era gia'.)

## Server (`net/server/scores.py`, `levelserver.py`)
Dati in `store/scores.json` (scrittura atomica). Protocollo UDP, tutti i numeri little-endian:

```
22 START : 22 rid user12 key16 level2 cat1 room1                       (ticket di avvio)
        -> A2 rid status ticket4
20 SCORE : 20 rid user12 key16 level2 cat1 room1 hz1 frames2 items1 deaths1 ticket4
        -> A0 rid status rank2 total2 points2 newbest1
21 TOP   : 21 rid level2 cat1 page1                       (cat 1 = soli, 2 = coppie; 8 voci per pagina)
        -> A1 rid status total2 count1 + count x { name12 points2 min1 sec1 tenth1 items1 deaths1 }
```
`level`: bit 15 = campagna (indice 0..4; `CAMPAIGN_LEVELS` in `levelserver.py` deve essere uguale a `cp_n`), altrimenti id del livello pubblicato. Stati: 0 ok, 1 autenticazione, 2 formato,
6 livello inesistente, 11 corsa non plausibile (< 150 fotogrammi), 12 ticket mancante/non valido/usato, 13 tempo incoerente con l'orologio.

### Pagina web della competizione
```
python levelserver.py 0.0.0.0 --http 8080          # classifiche su http://<server>:8080/   (JSON: /api)
python levelserver.py --store D:\dati              # cartella dati alternativa (per prove, senza toccare quella vera)
```
La pagina e' di sola lettura e mostra una tabella per livello e categoria con punti, tempo, oggetti e vite perse.

## Verifiche
- `python net/server/selftest.py`: punti, miglior risultato per giocatore, ordinamento, TOP, coppie locali e online (merge), HTML e
  certificazione (orologio finto: ticket mancante/riusato/altrui/di un altro livello, tempo inventato, emulazione accelerata, limiti di tolleranza).
- `src/tests/t_score_srv.tcl` + `prepare_score_srv.py`: livello piatto sul server di prova, scaricato dal menu SERVER LEVELS, ticket e
  risultato certificato, TAB nell'elenco, poi una seconda partita con il tempo manomesso (r_t) che il server respinge.
- `src/tests/t_score.tcl` (openMSX con `-ext unapinet`, server di prova su porta 9199 con `--store` separato): campagna livello 1,
  vittoria forzata, schermata del risultato, invio, TAB; poi seconda partita come coppia locale.
  ```
  python net/server/levelserver.py 127.0.0.1 1500 --port 9199 --store <cartella vuota> --http 8199
  openmsx -machine Panasonic_FS-A1ST -ext unapinet -script src/tests/t_score.tcl
  ```
  (lo script imposta la porta 9199 al volo con un breakpoint all'ingresso del modulo; `rt.sh` non passa `-ext unapinet`).

## Come e' fatto il modulo (spazio)
La pagina 1 della ROM e' piena: il client sta quindi quasi tutto fuori. `lb_i` (segmento 3, `hud.asm`) imposta livello e azione, copia
un frammento di 22 byte in RAM che mappa il segmento 15, copia `netscore.asm` (circa 1,8 KB) in `REC` (0xD000; la zona e' libera
dopo la partita, il livello e' gia' decodificato) e lo chiama. Il modulo usa `hdr`/`txn`/`n_open`/`n_close` del modulo di rete
residente e le routine di stampa della pagina 1. In pagina 1 restano solo il gancio `lb_call` (5 byte), la chiamata dopo la
vittoria e il tasto TAB in `campaign.asm` e `netui.asm`; i byte necessari si sono ricavati togliendo `vram_w_hi` (codice mai usato) e
spostando `err_msg` fuori dalla pagina 1 (ora nel segmento 32, `msg32.asm`). Il ticket d'avvio lo chiede `view_geo_i` tramite lo stesso modulo (azione 2: silenzioso; azione 3 = invio dopo la vittoria).
Variabili: `lb_tk` (ticket), `lb_sid` (id del livello del server, 0 = campagna) a 0xE3A0-0xE3A5.
