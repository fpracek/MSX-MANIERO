# Formato livello v1 (blob scambiato col server)

```
00 'L','V'
02 ver = 1
03 w         colonne (1-255)
04 h         righe (1-16); h = 32 = livello alto (docs/TALL.md): mappa RLE di 64x32 tile invece di 128x12
05 start_x   colonna di partenza
06 start_y   riga di partenza
07 theme     0 = prato, 1 = caverna, 2 = castello (sfondo/musica)
08 title[16] ASCII, riempito con 0
18 n_ent     numero di entita' (nemici, oggetti mobili)
19 ent[n_ent] * 8 byte: proprieta' di un nemico (n_ent <= 16), vedi sotto
.. mappa RLE di w*h tile, per righe dall'alto
-2 crc16     CRC16-CCITT-FALSE (init FFFF, poly 1021) dei byte precedenti, little-endian
```
RLE: un byte < 0x80 e' un tile singolo (id 0-127); `0x80|tile` seguito da `n` (2-255) e' una ripetizione di `n` tile.
Caso peggiore (nessuna ripetizione): w*h byte, per 128x12 = 1536 < MAX_SIZE del server (4096).

## Proprieta' dei nemici (record da 8 byte)
Ogni record e' agganciato a un nemico (goblin/pipistrello) del livello dalla sua posizione. Un nemico senza record usa i
valori predefiniti. Nell'editor si modificano con INVIO sul nemico (`src/props.asm`, `swprops.asm`, `ai.asm`).

| byte | campo | valori |
|---|---|---|
| 0 | colonna | 0-127 |
| 1 | riga | 0-11 |
| 2 | comportamento | 0 pattuglia, 1 dormiglione (si muove solo se l'eroe e' vicino), 2 inseguitore (pattuglia; se avvista l'eroe entra in allerta e lo insegue a velocita' doppia entro il raggio, senza mai fermarsi: se lo perde di vista prosegue lungo il tragitto; l'allerta finisce dopo ~5 s senza vederlo), 3 pauroso (pattuglia; se l'eroe si avvicina fugge dalla parte opposta; al limite del raggio per ~2 s va verso l'eroe, poi torna a fuggire; ~5 s senza eroe vicino e torna alla partenza), 4 sentinella (ferma; se vede l'eroe da' l'allarme: pattuglie e dormiglioni diventano inseguitori), 5 scalatore (pattuglia e percorre le scale), 6 capo (come l'inseguitore, allerta compresa; i seguaci vanno con lui), 7 seguace (segue il primo capo vivo entro il proprio tragitto e si ferma a un tile e mezzo; velocita' doppia se il capo e' in allerta; nei livelli alti, se il capo e' fuori dalla finestra, pattuglia; abbattuti tutti i capi diventa inseguitore) |
| 3 | velocita' | 1 = un passo ogni 2 fotogrammi, 2 = un passo, 3 = due passi |
| 4 | raggio di pattuglia in tile | 0 = illimitato; dopo il raggio dalla posizione di partenza torna indietro (pipistrelli: durata dell'andata) |
| 5 | vita | 1-3 balzi sulla testa per ucciderlo |
| 6 | rilevamento in tile | 1-15: distanza a cui l'eroe "sveglia"/attira/spaventa il nemico |
| 7 | sprite | 0 = quello del tipo (goblin = soldato, pipistrello = medico), 1 soldato, 2 medico, 3 poliziotto |

### Record della moneta bonus
Un record con comportamento (byte 2) = 255 (`EP_BONUS`, `src/props.asm`) non e' un nemico: colonna e riga (byte 0-1, coordinate
del progettista) sono la cella in cui compare la moneta bonus quando si raccolgono tutte le monete (`bm_init`, `src/bullets.asm`);
gli altri byte valgono 0. Occupa uno dei 16 posti. Senza questo record la moneta bonus compare nella cella della prima moneta
trovata dal motore. Nel Creator: strumento "Posiziona bonus" (clic = posiziona, destro = automatica). L'editor del gioco lo conserva
(`ept_prune` non lo toglie). Non va messo sulla cella di un nemico (il nemico lo userebbe come proprieta': la verifica del Creator
lo segnala come errore).

Il formato e' retrocompatibile con i livelli esistenti (n_ent = 0). Tile id fino a 127 (RLE a 7 bit).

## Colonna vuota davanti al livello (automatica)
Lo schermo V9958 nasconde sempre gli 8 px a sinistra (R#25 MSK), quindi alla camera 0 la colonna 0 del mondo si vedrebbe a meta'.
Per questo il motore, quando avvia un livello (`flat_conv` e `tall_decode_i` in `src/tall.asm`), aggiunge una colonna vuota
davanti (muro, sotto la maschera: la camera parte da 8 px): tutto scorre di una colonna (mappa, partenza, nemici; i record EPT restano nelle colonne del progettista, `ep_spawn`
sottrae 1). Nel file, nell'editor e nel Creator non cambia nulla: si disegna dalla colonna 0 come sempre. Limite: nei
livelli piatti si disegna fino alla colonna 126 (127 colonne): l'editor del gioco blocca il cursore, il Creator accetta al massimo 127 colonne e segnala un errore se la colonna 127 contiene qualcosa.
