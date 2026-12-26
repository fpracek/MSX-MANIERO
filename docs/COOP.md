# Due giocatori (co-op locale)

Implementato in `src/coop.asm`. Si sceglie dal menu iniziale: PLAY > `1 PLAYER` / `2 PLAYERS` per la campagna, ONLINE > SERVER LEVELS > `1 PLAYER` /
`2 PLAYERS` per i livelli del server; la prova nell'editor (CREATE LEVELS) usa l'ultima scelta fatta in PLAY.

## Controlli
| | Giocatore 1 | Giocatore 2 |
|---|---|---|
| Movimento | frecce **oppure** joystick 1 | joystick 2 **oppure** `A` `D` (sinistra/destra), `W` `S` (scale) |
| Salto | SPAZIO / pulsante A del joystick 1 | pulsante A del joystick 2 / `Z` |
| Azione | `N` / pulsante B | `X` / pulsante B |
| Arma | `M` / pulsante B | `C` / pulsante B |

I tasti sono quelli predefiniti: si cambiano in OPTIONS > REDEFINE KEYS (`src/keys.asm`).

Il joystick e' letto dal PSG (R#15 bit 6 sceglie la porta, R#14 i contatti). Anche con un giocatore solo il joystick 1
affianca la tastiera.

## Regole
- Condivisi: monete, chiavi, nemici uccisi, checkpoint, portale (vale chi lo raggiunge), ESC.
- Separati: posizione, velocita', salto, vita. Gli eroi non collidono tra loro (si attraversano).
- Camera di gruppo: nessuno dei due eroi puo' uscire dallo schermo (muri invisibili a `cam` e a `cam+240`, a destra e a sinistra). Chi e' davanti puo' avanzare fino al bordo opposto della finestra e li' si ferma; la camera non scorre finche' l'altro non gli si avvicina: scorre solo nel margine che resta, cioe' sta sempre tra `max(x)-240` e `min(x)` (ancora = punto medio, limitata). Se un eroe e' morto la camera segue l'altro. Codice in `swcam.asm`.
- Morte: l'eroe rinasce dopo 76 fotogrammi, `DEAD_T` (43 se cade nel vuoto: quanto dura l'animazione, `hero_die_i` in `hud.asm`; poi lampeggia ed e' invulnerabile a nemici e boss per `INV_T` = 60 fotogrammi, `p_inv`) accanto all'altro (se e' vivo); se sono morti entrambi, tutti e due ripartono
  dall'ultimo checkpoint (camera inclusa).

## Architettura
Lo stato di un eroe sta nel blocco "attivo" di `play.asm` (`p_x` ... `p_cavail`, indirizzi invariati). Con due giocatori
ogni eroe ha un blocco di salvataggio da 22 byte (`HS0`/`HS1`, RAM 0xC720/0xC738) e `play_2p` carica/esegue/risalva a
turno: fisica, collisioni coi tile e coi nemici non sono state toccate. Con un giocatore solo non cambia nulla
(i test a un giocatore danno risultati identici). Il byte di input di ogni giocatore ha il formato di `v_k8`
(b7 destra, b4 sinistra, b5 su, b6 giu', b0 salto): e' il punto d'innesto per un giocatore remoto.

## Sprite
Il VDP ha 16 tabelle colore indipendenti e al massimo 8 sprite per riga. L'eroe 1 resta a 4 layer (piani 0-3); l'eroe 2
e' a 2 layer (contorno + riempimento, tunica rossa, elmo verde) per restare nel limite insieme ai nemici: piani 14-15 su
V9958 (l'HUD perde il contatore dei nemici) o 10-11 su V9938. I pattern dell'eroe 2 sono nel segmento 4 a offset 3328
(`tools/gen_sprites.py`). Con due eroi e due nemici sulla stessa fascia di righe l'eroe 2 puo' sfarfallare.

## Spazio ROM
La pagina 1 e' piena (i nomi dei tile stanno nel segmento 2, finestra A000): spazio libero attuale in `docs/TECHNICAL.md`, 5.1.

## Test
`src/tests/t_coop.tcl` (corsa, camera, riporto), `t_coop2.tcl` (rinascite, V9958 e V9938 con `TAG`/`-machine`),
`t_menu2p.tcl` (voce di menu). Il ROM di test accetta tasti forzati scrivendo in 0xC765 (P1) e 0xC764 (P2).

## Livelli alti (scorrimento verticale)
Nei livelli alti (docs/TALL.md) la finestra verticale scorre solo se entrambi gli eroi restano visibili: chi sale verso il bordo
alto mentre l'altro e' piu' in basso di ~7 righe resta bloccato al bordo finche' l'altro non si avvicina (stessa regola della
camera orizzontale).

## Gioco da remoto: spike del relay (25/11/2026)
Server (`net/server/levelserver.py`, copia in `dist/`): stanze di 2 giocatori con tre operazioni nuove - `10 JOIN` (stanza -> slot 0/1),
`11 INPUT` (tasti per fotogramma con ridondanza, nessuna risposta, il server li inoltra all'altro come `93`), `12 PING` (eco).
Test senza MSX: `python net/server/relaytest.py` (8 controlli, inoltro A->B 0,08 ms su loopback).

Misura sul ponte UNAPI di openMSX (`net/unapi/spike.asm`, `run_spike.tcl`, peer `net/server/relaypeer.py`), 1 invio + 1 sondaggio per fotogramma:
- eco del server: RTT 0-1 fotogrammi (155 volte 0, 100 volte 1, 1 volta 2 su 256);
- percorso completo MSX -> server -> peer -> server -> MSX: RTT 0-2 fotogrammi (108/128/20), nessun pacchetto perso;
- il ciclo regge un invio e un sondaggio per fotogramma senza perdere fotogrammi (JIFFY = numero di cicli).
Quindi su loopback un ritardo di input di 3 fotogrammi basta con margine. Su internet l'RTT reale si somma: va misurato con
lo stesso spike puntato a un server remoto; da fare anche la misura su scheda UNAPI vera.


## Gioco online (due MSX, 25/11/2026)
Menu iniziale: ONLINE > *PLAY ONLINE* apre la schermata di connessione
(`ONLINE - 2 PLAYERS`): si collega al server delle impostazioni di rete (stesso server dei livelli, UDP 9100), entra nella
**stanza** 1-9 (SINISTRA/DESTRA la cambiano; i due giocatori devono scegliere la stessa) e aspetta il secondo giocatore.
Il primo che entra e' l'**host**: sceglie il livello dalla lista e preme INVIO; l'ospite vede "Waiting for the host to pick a level"
e parte da solo. L'host comanda l'eroe 1, l'ospite l'eroe 2; ognuno usa i propri tasti (frecce + SPAZIO o joystick 1).
ESC chiude la partita su entrambe le macchine; se il partner sparisce per ~10 s compare "Connection lost".

### Come funziona (`src/netonline.asm`, in RAM con il modulo di rete)
- **Lockstep con ritardo di 5 fotogrammi**: ogni macchina simula tutto (entrambi gli eroi, nemici, camera) con gli stessi ingressi;
  il gioco non usa numeri casuali, quindi le due simulazioni restano identiche (verificato: stato di entrambi gli eroi uguale
  ogni 32 fotogrammi su due istanze openMSX). A ogni fotogramma `net_o_frame` (chiamata da `pl_sw` dopo `read_inputs`) registra
  i tasti locali e usa quelli del fotogramma f-5 (locali e del partner); se quelli del partner non sono arrivati aspetta (`halt`).
  Il bit 1 dei tasti = ESC (esce allo stesso fotogramma su entrambe).
- **Rete nella ISR**: una chiamata UNAPI dura 5-10 righe a interrupt disabilitati e, fatta nel ciclo di gioco, ritardava gli
  eventi dell'HUD (righe blu che sfarfallano). Perciò `net_o_tick` e' chiamata dalla ISR di linea (irq.asm) dopo l'evento 3, nella
  finestra libera fra la riga 189 e la riga 7 del fotogramma dopo: spedisce l'ultimo pacchetto (8 tasti ridondanti) e svuota
  al massimo 4 datagrammi con sola UDP_RCV (misurato: 22 righe mediane, 56 al 99%). Dentro la ISR `ucall` non fa `ei` (`o_isr`).
- Pacchetti: vedi la testata di `net/server/levelserver.py` (JOIN, INPUT inoltrato come 0x93, controlli START/ACK con frame 0xFFFF/0xFFFE).
- RAM: tre anelli da 64 byte (tasti locali, del partner, etichette) a 0xE280-0xE33F; stringhe in pagina 1 (`campaign.asm`).
- Prova: `sh src/tests/run_online.sh` (server + due openMSX, `ROOM=n` per evitare stanze occupate) e `t_online.tcl`;
  confronto degli stati: `diff` dei due file `online_host.txt` / `online_guest.txt` (tolte le colonne `rt= mt= fc=`).

### Limiti noti
- Non provato su internet ne' su scheda UNAPI reale (solo il ponte di openMSX su loopback); l'RTT reale si somma ai 5 fotogrammi.
- Solo la campagna (livelli alti, V9958). Niente rientro automatico dopo una caduta di rete.
- Chi preme ESC nella schermata di connessione torna al menu; il server libera il posto dopo 15 s di silenzio.
- Residuo preesistente: la riga blu in basso e' incompleta a sinistra in ~1-2% dei fotogrammi (l'evento 2 entra una riga in ritardo
  nel 6% dei casi per le finestre `di` del codice normale), uguale con e senza rete.
