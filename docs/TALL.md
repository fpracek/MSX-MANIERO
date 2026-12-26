# Livelli alti (scorrimento verticale) e HUD

Nella ROM di Il Maniero a cui giocano Fausto e Nicola (`ilmanor.rom`, V9990) i livelli sono **64x64 tile da 8 px = 512x512 px**
con scorrimento verticale; il repository pubblicato e' una versione piu' vecchia (64x25). I livelli della campagna di THE MANOR
sono quelli della ROM: `assets/maniero/rom/` (mappe estratte), `tools/import_rom_levels.py` (griglia 32x32 di celle 16x16),
`tools/make_tall.py` (blob + anteprime), 4 livelli (stage 1-4 della ROM; il 2 usa la mappa del 1 con altri nemici), oggi i
livelli 2-5 della campagna; il primo e' La Torre (docs/CAMPAIGN.md).

## Scorrimento verticale continuo (`src/vscroll.asm`, `tall.asm`, `irq.asm`, segmento 3)
Il livello intero (32 righe) sta in RAM (`BIG`, 0xD800: 32 righe x 64 colonne). Master (pagina 3) e viste (pagine 0-2) sono
**anelli verticali di 192 righe** (12 righe di tile): la riga di livello `k` sta nella casella `k mod 12`, cioe' alle righe di pixel
`(k mod 12)*16` della pagina. La camera Y (`p_camy`, px del livello, 0..336) segue l'eroe un pixel alla volta (zona morta 8 px,
passo 1..6, 2 giocatori: punto medio, nessuno sopra il bordo alto); la vista mostrata parte dalla riga `camY mod 192` dell'anello.
- **Niente si sposta**: quando la camera attraversa una riga di tile si disegna solo la riga nuova nel master, leggendola da BIG
  (`tf_t` in ring.asm, tile `marcatori` esclusi) e la si copia nelle viste (HMMM 256x16, `vm_rows_master` / `vm_rows_view`); le
  colonne entranti sono quelle di sempre (`ring_strips_to`), ora su tutte le 12 caselle. `sw_fill_i` (partenza, rinascita) ridisegna tutto.
- **Cucitura dell'anello**: quando la parte alta del gioco sta oltre la riga 16 dell'anello, la interruzione di linea ha un
  secondo evento che alla riga `W = 200 - v` riporta R#23 a 0 (l'anello riparte dall'inizio). Le righe 0-3 di ogni vista sono
  copiate nelle righe 192-195 (`vs_mirror`), cosi' un ritorno a capo in ritardo di qualche pixel non si vede. Gli sprite (e le copie
  HMMM/LMMM) che attraversano la cucitura si dividono in due comandi (`sx_do`, `sd_cmd`); la y dello sprite e' `y di livello mod 192`.
- **HUD** (`hud.asm`): la fascia alta (256x8) sta solo nella pagina 0, righe 204-211; la fascia bassa nella pagina 0, righe 196-203, e
  copiata nelle pagine 1 e 2 (`hud_sync`) solo quando cambia. Si disegnano una volta sola; la ISR le mostra con R#23 = 204 (righe 0-7,
  pagina 0) e R#23 = 12 (righe 184-191, la pagina mostrata), mentre il gioco e' alle righe 8-183. Aggiornamento parziale: una cifra
  per fotogramma (`h_one`/`h_more`), ombre dei numeri, filetti blu solo sulla fascia ridisegnata.
- **Interruzione di linea** (`irq.asm`, IM 2): quattro eventi per fotogramma, ognuno con record `[riga-1, R#23, R#26, R#27, R#2]`
  (`isr_ev`): 0 = riga 8, gioco (scroll X e Y della camera, **R#2 = pagina mostrata**: sw_show non scrive piu' R#2); 1 = cucitura
  (opzionale, nessuna sincronizzazione); 2 = riga 184, HUD basso (scroll 0); 3 = riga 191, prepara l'HUD alto del fotogramma dopo (R#23, pagina 0).
  Gli eventi 0, 2 e 3 aspettano il bordo orizzontale (HR, S#2: alto a x<0 e x>=256) e scrivono **subito** R#23 e R#2 (il bordo sinistro dura ~12 us:
  nessun salto fra il rilevamento e la scrittura), poi lo scroll orizzontale (LTOP = 5, LBOT = 180, tarati in openMSX). Due eventi vicini si perdono
  (l'ISR dura ~1,5 righe e la lettura di S#1 azzera il flag): per questo il ritorno a capo e' spento per v <= 20 e le ultime righe vengono dallo
  specchio, che ora e' di 4 righe (192-195). **Il confronto di
  R#19 e' con (riga a video + R#23)**: ogni evento programma R#19 = riga + R#23 appena scritto (`isr_v`). Verificato solo in openMSX.
- **Finestra logica MAP** (fisica e nemici, 12 righe a partire da `p_cr`): segue la camera con isteresi di 2 righe (`cy_window`,
  `win_shift_i`): niente ridisegno, solo MAP <- BIG, y ribasate (eroi, checkpoint, nemici) e nemici delle righe nuove. I nemici di BIG
  sono una lista (`ENL`, estratta all'inizio da `tall_markers`): compaiono quando la loro riga entra; chi esce dalla finestra
  si parcheggia e rientra dov'era (4 posti, `tpark.asm`), gli abbattuti non rinascono.
  BIG segue MAP (`tall_wt_i`, da `cell_changed`): monete prese restano prese.
- **Due giocatori**: la camera sta fra i due; nessuno puo' salire sopra il bordo alto (muro invisibile, `cy_ceil`) e la camera non
  scende sotto chi sta in basso piu' di 160 px.
- Il blob del livello ha `h = 32` (intestazione) e la mappa RLE di 64x32 tile; `blob_decode` lo manda in BIG (`p_tall = 1`).
  Se il livello contiene una chiave l'uscita funziona solo a chiave raccolta (`p_needk`).
- Solo V9958 (sprite software). Sul V9938 il menu campagna avvisa che serve un MSX2+.
- VRAM: pagine 0-2 righe 0-191 anello + 192-193 cucitura; pagina 0 righe 196-211 HUD (fascia bassa copiata nelle pagine 1-2); salvataggio MAP dell'editor a 0xE800
  (pagina 1 righe 208-219); tileset e area di lavoro come prima nelle righe libere.

## HUD "da sala giochi"
- Schermo da 192 righe: 8 righe di HUD in alto, 176 di gioco (11 righe di tile) e 8 di HUD in basso (fuori dall'area di gioco):
  `1UP 000000 HI 000500 2UP 000000` / `LIFE ♥♥♥ AMMO □□□□□ KEY ⚷00`. Font ridefinito (`tools/gen_hudfont.py`, nel segmento 14).
- Punteggi (BCD): moneta 10, gemma 50, chiave 100, nemico schiacciato 50, livello 1000; il cuore da' una vita (max 5). Tre vite
  per livello; a zero vite game over (menu, punteggi azzerati) alla fine dell'animazione della morte; dove cade l'eroe resta una lapide (`T_TOMB`, tile solo in gioco, se la cella e' vuota e ha un appoggio); chi rinasce lampeggia ed e' invulnerabile a nemici e boss per 60 fotogrammi (`INV_T`). HI resta per tutta la sessione. AMMO: munizioni (max 5) o WHIP con la frusta.
- Aggiornamento parziale: solo i glifi cambiati (`hud_upd_i`).

## Memoria
La pagina 1 della ROM era piena: il modulo di rete (888 byte, `netpub.asm`) e' ora nel segmento 9 e si copia in RAM all'avvio;
tutto il codice nuovo sta nel segmento 3 con ingressi in `swspr.asm`.

## Strappo a meta' schermo con fotogrammi in ritardo (25/11/2026)
Se il ciclo di gioco sfora il fotogramma, `sw_show_t` aggiornava la tabella degli eventi a schermo gia' iniziato: la parte alta
era disegnata con la camera vecchia (evento 0 gia' eseguito) e, dopo la cucitura dell'anello, con la nuova (R#23 dell'evento 1):
una riga sottile di strappo e un salto di scroll a meta' schermo, visibile soprattutto quando la camera comincia a scorrere.
Ora `sw_show_t` scrive solo l'evento 0; gli eventi 1 (cucitura: riga e R#23) e 2 (pagina) li ricava la ISR dai parametri dell'evento 0
che ha appena applicato (`isr_n2`, irq.asm), quindi in ogni fotogramma sono coerenti. Verifica: nella salita della scala
(`t_climb18.tcl`) le coppie di fotogrammi con residuo alto dopo la compensazione dello scroll passano da 10 a 0.

## Livelli piatti con lo stesso HUD (29/11/2026)
I livelli creati nell'editor (128x12) e scaricati dal server si giocano ora col motore dei livelli alti, quindi hanno lo stesso HUD arcade,
punteggi, vite e camera verticale (192 px di livello, 176 visibili: la camera Y va da 0 a 16). All'avvio `flat_conv` (tall.asm) copia MAP
in BIG: meta' sinistra (colonne 0-63) nelle righe 0-11, meta' destra (colonne 64-127) nelle righe 16-27; `p_flat = 1`, finestra fissa alla riga 0
(`cr_clamp`: CRMAX = 0). `win_load`, `tall_wt_i` e `tf_t` (ring.asm, +960 byte per le colonne >= 64) conoscono la divisione. I nemici restano marcatori in MAP.
Solo V9958 (con V9938 il livello piatto resta col vecchio HUD a tre righe). Vale anche per la prova (T) nell'editor.

## Rallentamento camminando con la camera che scorre (02/12/2026)
Con la camera in movimento orizzontale il ciclo durava ~21 ms (16,7 disponibili): 43-47 fotogrammi/s, e la musica (`snd_tick` una
volta per ciclo) rallentava. Misure (openMSX, FS-A1ST, `sw_update`): ~6 ms per disegnare le strisce entranti nel master (`ring_seg`:
un HMMM per casella, ciascuno in attesa del precedente), ~3 ms di attesa del VDP per una prima copia della cucitura (`vs_mirror_d`)
identica a quella fatta dopo gli sprite, ~2,5 ms di attesa fissa della copia della striscia nella vista D prima di disegnare.
Correzioni (swengine.asm):
- `sws_to`/`sws_strip`/`sws_seg`: copia nel segmento 3 del disegno delle strisce; il ritaglio si calcola una volta per colonna e le
  caselle vuote consecutive (tile 0) diventano un solo HMMV.
- `lo` arrotondato a 8 px (`(cam+7)&~7`) invece che a 2: con MSK (R#25) lo schermo mostra [cam+8, cam+256), quindi ogni lo in
  [cam, cam+8] va bene; le strisce si disegnano una volta ogni 8 px di camera invece che a ogni fotogramma.
- tolta la prima `vs_mirror_d` (resta quella dopo gli sprite).
- prima i disegni in D (CPU) mentre il VDP copia la striscia, poi le cancellazioni in E; `sw_dwait` aspetta il VDP solo se
  l'oggetto tocca le colonne copiate o se entrano righe intere (camera Y).
Risultato: 60 fotogrammi/s camminando avanti e indietro (gli sforamenti isolati li assorbe il flag del vblank); a camera ferma le
tre viste coincidono col master tranne gli sprite. Lo scorrimento verticale veloce (scale) resta a ~54 fotogrammi/s, come prima.
