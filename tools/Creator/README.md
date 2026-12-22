# THE MANOR – Creator

Editor grafico (Windows, C# WinForms) dei **livelli** di THE MANOR per MSX2+ e della **campagna** della ROM.
Legge e scrive direttamente i file del progetto: `assets/levels/*.lvl` (formato v1, `docs/LEVEL.md`) e `assets/campaign.bin`.

> Percorsi della struttura attuale: sorgenti in `src/`, ROM in `dist/manor.rom`. La struttura precedente (`editor/`,
> `dist/maniero.rom`) è ancora riconosciuta.
>
> Questa versione sostituisce il Creator della versione V9990/MSXgl (mappe `levelNNN.h` da 64×64 tile da 8 px, oggetti nei file
> di segmento C). Il vecchio programma, con i suoi manuali, è in `tools/Creator_V9990_originale.zip`.

## Compilazione

Serve Visual Studio 2019/2022 (o i Build Tools) con .NET Framework 4.7.2.

```
tools\Creator\build.bat      ->  tools\Creator\bin\Release\Creator.exe
```

## Avvio

```
Creator.exe                         cerca la cartella del gioco risalendo da quella dell'eseguibile
Creator.exe <cartella_gioco>        apre il progetto (la cartella con src\editor.asm e assets\tileset.inc)
Creator.exe --selftest <cartella>   rilegge e riscrive in memoria tutti i .lvl e campaign.bin (devono uscire identici byte per byte),
                                    verifica ogni livello e prova le scritture su una copia temporanea
                                    (risultato in %TEMP%\CreatorSelfTest.txt, codice di uscita 0 = OK)
Creator.exe --testrom <cartella> <file.lvl> [colonna riga]
                                    crea la ROM di prova senza avviare openMSX (%TEMP%\CreatorTestRom.txt)
Creator.exe --snapshot <cartella> <cartella_png>
                                    salva le immagini dell'interfaccia
Creator.exe --export <cartella> <uscita> [scala]
                                    esporta tile e sprite in PNG: tiles.png, sprite.png e un file per figura in tile\ e sprite\
                                    (scala 1, 2, 4 o 8; esito in %TEMP%\CreatorExport.txt, codice 0 = OK)
Creator.exe --build <cartella>      compila la ROM come Gioco > Compila (uscita in %TEMP%\CreatorBuild.txt, codice 0 = OK)
```

## Cosa legge e scrive

| Dato | File | Note |
|---|---|---|
| Livelli | `assets/levels/*.lvl` | blob v1: intestazione, record dei nemici, mappa RLE, CRC16 (`tools/level.py`) |
| Anteprime | `assets/levels/*.png` | riscritte a ogni salvataggio, come fanno gli script Python |
| Campagna | `assets/campaign.bin` | segmento 6 della ROM: directory (numero, offset, lunghezza, titolo) + blob, 8 KB |
| Numero di livelli della campagna | `src/campaign.asm` (`cp_n equ N`) | solo se il numero cambia |
| Segmento 6 delle ROM compilate | `dist/manor.rom` (ed `src/*.rom` se ci sono) | solo se il numero di livelli è quello già compilato |
| Tile: pixel (Tile Studio) | `assets/tiles.bin`, `assets/tiles.png`, `assets/tiles_seg*.bin`, `assets/tile_edits.json` | scritti al salvataggio; i segmenti 5/7/8 delle ROM compilate si aggiornano senza ricompilare |
| Tile: chiave, nome, categoria, descrizione (Tile Studio) | righe `T_` di `assets/tileset.inc`, `assets/catalog.json`, `assets/tilenames.inc`, `assets/tile_edits.json`; con la rinomina della chiave anche il codice che la usa (`src`, `tools/*.py`) | i nomi si aggiornano nelle ROM compilate senza ricompilare; la chiave non cambia il binario |
| Tile: classi di collisione (Tile Studio) | tabella `tile_class` di `assets/tileset.inc`, campo `classe` di `assets/catalog.json` | scritte al salvataggio; la tabella `tile_class` delle ROM compilate si aggiorna senza ricompilare |
| Tile: nomi e palette (sola lettura) | `assets/tileset.inc` (T_*), `assets/catalog.json` (nomi), `assets/palette.bin` | generati da `tools/gen_tiles.py` |
| Font (scheda Font) | `src/textfont.inc`, `src/arcfont.inc`, `src/hudfont.inc`, `assets/font_edits.json` | scritti al salvataggio; i byte del font dentro le ROM compilate si aggiornano senza ricompilare |
| Sprite software (scheda Sprite) | `src/swfr10..13.inc`, `src/swtab.inc`, `assets/swsprite_edits.json` | scritti al salvataggio; i segmenti 10-13 e la tabella `swf_adr`/`swf_seg` delle ROM compilate si aggiornano senza ricompilare |
| Sprite nella mappa | i frame `gob_r0`, `bat_r0`, `pol_r0`, `h1r_idle` degli sprite software (senza: `assets/maniero/src/sprite.png`) | le modifiche della scheda Sprite si vedono subito |

## Tile Studio (scheda "Tile")

Editor dei pixel dei tile del gioco (16×16, 16 colori della palette del gioco, colore 0 = cielo):
matita, linea, rettangolo (Maiusc = pieno), riempi, contagocce (anche Ctrl+clic), specchia, ruota, sposta di un pixel,
svuota, annulla/ripeti (Ctrl+Z / Ctrl+Y), **copia e incolla** (Ctrl+C / Ctrl+V: i pixel di un tile in un altro; negli appunti c'e' anche
l'immagine 16x16, e si puo' incollare un'immagine copiata da un altro programma, ridotta a 16x16 con i colori della palette; **Incolla sopra**,
Ctrl+Maiusc+V, non copre il tile con i pixel di colore 0), **Originale** (torna al tile generato da `gen_tiles.py`). Sinistro = colore primario,
destro = secondario. Anteprima 1×, 2× e ripetuta 3×3 per vedere i raccordi; le modifiche si vedono subito nella mappa.

**Salva tutto** (Ctrl+S) scrive `tiles.bin`, `tiles.png`, `tiles_seg*.bin` e `tile_edits.json` e copia i nuovi tile nei segmenti
5/7/8 di `dist/manor.rom` (e `src/editor.rom`, `src/editor_test.rom`) se sono state compilate con il tileset di prima; altrimenti
indica le ROM da ricompilare (`sh src/build.sh`). `tile_edits.json` conserva i tile modificati (pixel nuovi e originali):
`tools/gen_tiles.py` li riapplica, quindi rigenerare il tileset non cancella le modifiche. Nomi e palette restano quelli di `gen_tiles.py`.

**Classe di collisione**: il menu "Classe di collisione" cambia come il motore tratta il tile (vuoto, solido, piattaforma,
pericolo, liquido, scalabile, colpibile, oggetto, marcatore, decorazione); sotto c'e' l'effetto nel gioco. Alcuni effetti
dipendono anche dal tile preciso: un *colpibile* reagisce ai colpi solo se e' BREAK, RUNE o CRUMB, un *marcatore* fa qualcosa
solo se e' portale (partenza), porta (uscita), molla, checkpoint o nemico (gli altri si attraversano). I tile con un ruolo nel motore
sono segnalati in rosso. Al salvataggio cambiano la tabella `tile_class` di `tileset.inc`, il campo `classe` di
`catalog.json` e la stessa tabella dentro le ROM compilate (cercata con i valori di prima: deve comparire una sola volta);
`tile_edits.json` registra `class` e `orig_class`, che `gen_tiles.py` riapplica. **Originale** ripristina pixel, classe, testi e chiave.

**Testi e chiave.** Sopra la classe ci sono la chiave `T_`, il nome, la categoria e la descrizione del tile.
- *Nome, categoria, descrizione*: **Applica testi** (o Invio), poi **Salva tutto**. Il nome lo mostra anche l'editor del gioco
  (`assets/tilenames.inc`, 24 byte per nome): solo ASCII senza virgolette, al massimo 23 caratteri. Al salvataggio cambiano
  `catalog.json`, `tilenames.inc` e la tabella dei nomi dentro le ROM compilate (cercata con i nomi di prima, come `tile_class`).
- *Chiave `T_`*: **Rinomina chiave...** mostra le righe di codice che la usano (`T_xxx` in `src/**/*.asm`, `*.inc`, test Tcl,
  `tools/*.py`, `docs/*.py`; `T["xxx"]` negli script Python) e le cambia tutte insieme. Controlla che la nuova chiave non sia
  di un altro tile e che `T_nuova` non compaia gia' nel codice. Salva subito i tile (`tileset.inc`, `catalog.json`,
  `tile_edits.json`) e, se richiesto, compila la ROM per verifica (il binario non cambia: cambia solo il nome del simbolo).
  `gen_tiles.py` non si tocca: li' i tile hanno la chiave originale. Il codice del Creator continua a usare la chiave
  originale, che resta valida come alias (per questo un altro tile non puo' prenderla).
- In `tile_edits.json` i campi cambiati stanno in `meta` (valori nuovi) e `orig_meta` (quelli di `gen_tiles.py`);
  `gen_tiles.py` li riapplica, e se la chiave originale non corrisponde piu' al tile avvisa e li ignora.

**Esporta PNG** (anche nella scheda Sprite) salva la figura scelta, tutte in un foglio (16 per riga, in ordine di id) o un file per
ciascuna (`036_TORCH.png`, `00_h1r_idle.png`), con ingrandimento 1x, 2x, 4x o 8x. I PNG sono indicizzati a 16 colori con la palette del
gioco. Nei tile il colore 0 e' il cielo, oppure trasparente con l'opzione del menu; negli sprite e' sempre trasparente e i frame sono come
nel gioco (con i pixel neri aggiunti dal motore). Si esportano anche le modifiche non ancora salvate.

Gli sprite si modificano nella scheda **Sprite** (sotto).

**Attenzione:** `python tools/make_levels.py` rigenera `01..07.lvl`, `tall_1..4.lvl` e `campaign.bin` dai sorgenti Python
(`levels_orig.json`, `levels_rom.json`) e sovrascrive le modifiche fatte con il Creator a quei file. Per i livelli nuovi conviene
usare nomi diversi; se si ritoccano quelli della campagna con il Creator, non rilanciare `make_levels.py` (o riportare le modifiche nei `PATCHES` di `tools/make_tall.py`).

## I due formati di livello

| | Normale | Alto |
|---|---|---|
| Dimensione | 128 × 12 tile da 16 px | 64 × 32 (le colonne usate di solito sono 32 = 512 px) |
| Dove si usa | editor del gioco, server dei livelli, campagna | campagna (scorrimento verticale, HUD, solo MSX2+ / V9958) |
| Note | la camera si ferma all'ultima colonna non vuota; si gioca con il motore dei livelli alti (stesso HUD) | |

In entrambi, se c'è una chiave l'uscita si apre solo dopo averla presa. La **partenza** è il **portale** (PORTT sopra PORTB, tile 33/34): l'eroe parte dalla cella del PORTB (`play_init`, `tall_init`, `rc_scan`); il portale si attraversa e non fa finire il livello. Nei livelli senza portale vale ancora il vecchio tile START (35). L'**uscita** è la **porta** (DOORT sopra DOORB, tile 25/26). Il motore accetta solo queste due dimensioni (`blob_decode` in `src/netui.asm`, `tall_decode` e `flat_conv` in `src/tall.asm`).
Tile 0..`T_COUNT`-1 (oggi 119; l'RLE è a 7 bit, quindi mai oltre 127). Al massimo **16 nemici**.

## Uso

### Scheda Livelli
- **Livello**: l'elenco dei file di `assets/levels`; `[alto]` = livello alto, `[campagna N]` = è il livello N della campagna, `*` = modifiche non salvate.
- **Nuovo...**: nome del file, titolo, formato (normale/alto), colonne usate e, con "Con cornice", pavimento, muri, portale (partenza) e porta (uscita) già pronti (il livello supera subito la verifica).
- **Duplica...**, **Elimina...** (file e anteprima nel Cestino; rifiutato se il livello è nella campagna), **Importa .lvl...** (per esempio un livello scaricato dal server o una bozza).
- **Salva livello** (o File > Salva tutto, Ctrl+S). Annulla / Ripeti senza limiti durante la sessione.
- **Pennello**: clic su un tile del foglio a destra; trascinando si sceglie un blocco. I pulsanti **Blocchi** danno i pezzi che nel foglio non sono uno sopra l'altro: portale (partenza, PORTT sopra PORTB: tile 33 e 34), porta (uscita, DOORT sopra DOORB: tile 25 e 26), trave, lava, acqua, albero. Passando sul foglio un suggerimento dice nome, costante `T_` e classe del tile.
- **Strumenti**:
  - Matita (tasto destro = cancella), Rettangolo (destro = svuota il rettangolo), Riempi, Contagocce, Gomma;
  - **Selezione**: trascinando sulla mappa si sceglie un blocco di celle; con lo strumento attivo compaiono **Copia**, **Taglia** e **Incolla** (Ctrl+C / Ctrl+X / Ctrl+V; Canc svuota la selezione, Esc la toglie). Incolla: il blocco segue il mouse, clic = lo posa con l'angolo in alto a sinistra sulla cella, destro o Esc = annulla. I nemici si copiano con le loro proprietà (rispettando il massimo di 16 per livello), la partenza non si copia né si sovrascrive. Gli appunti valgono per tutti i livelli: si può copiare da un livello e incollare in un altro. Tutto si annulla con Annulla;
  - **Nemici**: clic sul vuoto aggiunge un nemico con i valori della barra "Nemico" (tipo goblin o pipistrello, sprite, comportamento, raggio 0-15, rilevamento 1-15); clic su un nemico (anche con la Matita, che passa a questo strumento) lo seleziona: la barra ne mostra i valori e, cambiandoli, lo modifica; trascinamento = sposta (solo su celle vuote); destro o Canc = elimina;
  - **Piattaforme mobili** (tile `PLATH` / `PLATV`, solo nei livelli alti, al massimo 2 per livello): il marcatore è l'estremo sinistro (H) o superiore (V) della tavola, larga 2 caselle; la corsa arriva fino al primo tile non vuoto (H: a destra, dalla colonna del marcatore + 2, massimo 12 caselle; V: in basso, entrambe le colonne libere, massimo 6 righe). Per accorciarla basta mettere un tile qualsiasi (anche una decorazione) dove deve fermarsi. **Mostra > Piattaforme** disegna la tavola alla partenza e all'arrivo (tratteggiata) con il numero di caselle; le piattaforme che il gioco ignora (livello normale, dalla terza in poi) hanno il marcatore barrato in rosso;
  - **Partenza**: clic sulla cella dove parte l'eroe: ci va il portale (PORTB nella cella, PORTT sopra) e l'intestazione del blob lo segue; gli altri portali e i tile START spariscono (la partenza è una sola). Anche mettere un portale col pennello sposta la partenza. L'eroe è disegnato davanti al portale.
- **Pannello delle proprietà**: senza nemico selezionato mostra il livello (titolo di 16 caratteri ASCII, tema, partenza, formato, colonne usate); con un nemico mostra il suo record (`docs/LEVEL.md`): tipo, sprite, comportamento (pattuglia, dormiglione, inseguitore, pauroso), velocità, raggio di pattuglia (0-15 tile: il gioco lo usa x 16 px in un byte), vita, rilevamento.
- **Mostra**:
  - Griglia;
  - Classi: blu = solido/colpibile, linea azzurra = piattaforma, verde = scala, rosso = pericolo, celeste = liquido, giallo = oggetto da raccogliere;
  - Sprite: nemici ed eroe disegnati con il loro sprite invece del tile marcatore (`B` = pipistrello);
  - Schermate: righe tratteggiate ogni 16 colonne (una schermata) e linea rossa dopo l'ultima colonna usata;
  - Percorso: il percorso partenza -> chiave -> uscita trovato dal pianificatore.
  - Sotto ogni nemico: **riga rossa = escursione reale**, simulata con le regole del motore (`src/enemy.asm`): il goblin si gira
    a fine raggio, contro i muri e sul bordo dei precipizi; il pipistrello parte verso destra e vola per raggio x 16 px (96 se 0)
    o fino a un muro. Senza riga = il goblin non ha pavimento sotto e cade.
  - Sul nemico selezionato: tratteggio arancione = raggio impostato, cerchio = rilevamento.
- La barra in basso mostra colonna, riga, pixel, tile e classe sotto il mouse.
- **Ctrl sinistro** tenuto premuto: su ogni blocco posizionato compare il numero del suo tile (l'id del tileset, quello salvato nel `.lvl`;
  anche per nemici e partenza disegnati con lo sprite; in rosso i tile che non esistono). Rilasciando il tasto i numeri spariscono.

### Verifica...
Elenco dei problemi del livello; doppio clic su una riga = va alla cella. "Riesegui" ricontrolla. Controlla:
- dimensione accettata dal motore, mappa vuota, livello più stretto di una schermata;
- tile inesistenti (oltre `T_COUNT`: il gioco li rende vuoti);
- partenza: portale mancante, senza la parte alta o ripetuto (vale il primo), intestazione diversa dal portale, partenza senza appoggio;
- uscita (portale o porta) mancante o senza la parte alta;
- più di 16 nemici, record senza marcatore, campi fuori intervallo, goblin senza pavimento;
- blob oltre i 4096 byte del server, titolo vuoto;
- **controllo C del gioco** (`src/swreach.asm`): monete, gemme, chiavi, pozioni e uscita raggiungibili con il modello dell'editor (salto di 3 righe, 7 su una molla, scale). Per i livelli normali è un errore (il gioco rifiuta la pubblicazione), per quelli alti un avviso;
- **pianificatore** (lo stesso di `tools/make_levels.py`: camminata, caduta, salti di buche e gradini, scale): esiste un percorso partenza -> chiave -> uscita, oggetti fuori portata.
- **leve e cancelli** (tile 119 `LEVER`, 120 `GATE`): il cancello è solido finché non si tocca una leva, che li apre tutti. Se il livello ha
  cancelli e una leva raggiungibile a cancelli chiusi, il controllo C fa una seconda passata con i cancelli aperti (resta raggiungibile anche
  ciò che si raggiungeva prima) e il pianificatore cerca il percorso partenza -> leva -> chiave -> uscita. Avvisi: cancelli senza leva,
  nessuna leva raggiungibile. Il controllo C, come quello del gioco, non vede i muri verticali: un cancello conta solo come pavimento o
  come cella occupata; il percorso attraverso i cancelli lo controlla il pianificatore.
Il porting dà gli stessi risultati degli script Python su tutti i livelli del repository.

### Prova livello / Prova da qui...
- Non serve ricompilare: il Creator copia la ROM compilata più recente con una campagna valida (`dist/manor.rom`) e sostituisce il segmento 6 con una campagna in cui tutte le voci sono il livello aperto, **anche se non è ancora salvato**.
- La ROM di prova è `%LOCALAPPDATA%\IlManieroCreator\test\creator_test.rom`; la ROM del gioco e i sorgenti non cambiano. La sua flash persistente di openMSX viene cancellata a ogni prova.
- openMSX parte (macchina `Panasonic_FS-A1FX`, MSX2+, cambiabile in Opzioni) con uno script che, a velocità massima, preme INVIO ogni 2 secondi finché non compare il menu della campagna e finché il programma è ancora lì (il ciclo di quel menu si trova nel codice della ROM e si sorveglia con un breakpoint), poi torna alla velocità normale: il livello parte da solo dopo qualche secondo, qualunque sia la durata del titolo.
- **Prova da qui...**: il clic successivo sulla mappa sceglie la cella di partenza della prova (destro o Esc = annulla).
- Prima della prova il Creator esegue la verifica e, se ci sono errori, chiede se continuare.
- openMSX si cerca in Opzioni > Percorso di openMSX, nella variabile `OPENMSX`, nel PATH e in `C:\Program Files\openMSX`; altrimenti lo chiede una volta e lo ricorda in `%LOCALAPPDATA%\IlManieroCreator\openmsx.txt`.

### Scheda Campagna
- I livelli della campagna nell'ordine del menu, con anteprima; **Aggiungi** (dai livelli di `assets/levels`), **Su**, **Giu'**, **Togli**.
- Una voce di `campaign.bin` che non corrisponde a nessun file `.lvl` è "(solo in campaign.bin)": **Estrai in .lvl** la salva come file.
- Spazio: tutto deve stare negli 8192 byte del segmento 6; al massimo 12 livelli (righe del menu, progressi a 16 bit).
- **Salva campagna** scrive `assets/campaign.bin` e:
  - se il numero di livelli è quello già compilato nella ROM, aggiorna anche il segmento 6 di `dist/manor.rom`: la campagna nuova si gioca subito;
  - se cambia, aggiorna `cp_n` in `src/campaign.asm`: la ROM va ricompilata (`sh src/build.sh`, poi copiare `src/editor.rom` in `dist/manor.rom`).
- Salvare un livello che è nella campagna aggiorna la sua voce (la campagna risulta da salvare).

### Scheda Tile
Tile Studio: catalogo (immagine, id, costante `T_`, nome, classe, categoria, colonna *mod.* per i tile cambiati, descrizione)
e editor di pixel e classe di collisione del tile scelto (vedi "Tile Studio" sopra).

### Scheda Font
Editor dei tre font del gioco (glifi 8x8):

| Font | File | Generatore | Pixel |
|---|---|---|---|
| Testo (menu, messaggi) | `src/textfont.inc` | `tools/gen_textfont.py` | 1 bit, ASCII 32-126 |
| Arcade (schermata iniziale) | `src/arcfont.inc` | `tools/gen_arcfont.py` | 1 bit, ASCII 32-127; il colore e' una rampa per riga (FIRE, ICE, CHROME, PINK di `arcdraw.asm`) |
| HUD | `src/hudfont.inc` | `tools/gen_hudfont.py` | 16 colori (SCREEN 5), ASCII 32-95 + 4 icone; nelle lettere il colore 15 prende lo schema dell'HUD |

- Griglia di tutti i glifi (clic, o il tasto del carattere, sceglie il glifo; punto arancione = modificato) e, sotto, un **testo di prova**
  modificabile scritto con il font come nel gioco (con la rampa o lo schema dell'HUD scelti in alto).
- Editor 8x8 con gli strumenti del Tile Studio (matita, linea, rettangolo, riempi, contagocce, specchia, sposta, annulla/ripeti),
  **Inverti**, **Svuota**, **Originale**, **Copia/Incolla** (Ctrl+C / Ctrl+V, anche tra font diversi o da un'immagine). Nei font a 1 bit
  sinistro = accende, destro = spegne; nell'HUD sinistro/destro = colore primario/secondario della tavolozza.
- Font arcade: con **Maiuscola = minuscola** (attivo di serie) ridisegnare una lettera cambia anche la sua gemella, perche' nel font le minuscole sono copie delle maiuscole.
- **Salva tutto** riscrive le righe `db` del `.inc` (rientro e commenti restano), salva i glifi cambiati in `assets/font_edits.json`
  (pixel nuovi e originali: i tre generatori li riapplicano con `tools/fontedits.py`) e sostituisce i byte del font in `dist/manor.rom`,
  `src/editor.rom` e `src/editor_test.rom` se li contengono com'erano; altrimenti indica le ROM da ricompilare (Gioco > Compila).

### Scheda Sprite
Editor degli **sprite software** del motore V9958 (`docs/SWSPRITES.md`): i 71 frame 16x16 di eroe (fermo, corsa, salto, scale),
giocatore 2, soldato, medico, poliziotto (6 passi per verso), colonnello (4 quarti per verso: il poliziotto ingrandito 2x),
proiettile, moneta bonus e piattaforma mobile.

- Elenco dei frame per gruppo (punto *mod.* = cambiato rispetto a `gen_swsprites.py`). I pixel si leggono decodificando il codice
  Z80 compilato di `src/swfr10..13.inc`, quindi sono esattamente quelli della ROM.
- Editor con gli strumenti del Tile Studio (matita, linea, rettangolo, riempi, contagocce, specchia, sposta, annulla/ripeti,
  **Svuota**, **Originale**, **Copia/Incolla** anche da un tile o da un'immagine: trasparente o magenta = trasparente).
  Il colore **T** (0) e' il trasparente, a scacchi.
- Il motore scrive byte interi (2 pixel affiancati): in un byte con un solo pixel opaco l'altro diventa **nero**. Nell'editor quei pixel
  hanno un punto; l'anteprima li mostra come nel gioco.
- **Aggiorna anche il giocatore 2** (attivo di serie): ridisegnando un frame del giocatore 1 il gemello del giocatore 2 prende gli
  stessi pixel con gli abiti rossi (14 -> 12, 13 -> 5, come `P2_MAP`). **Copia specchiato in ...** copia il frame, specchiato,
  nel frame dell'altro verso (nel boss il quarto cambia anche colonna).
- Anteprima: il frame a 1x, 2x e 4x sul colore del cielo, l'animazione del movimento (velocita' regolabile), la striscia dei frame;
  per colonnello e piattaforma la figura intera.
- **Salva tutto** rigenera `src/swfr10..13.inc` e la tabella di `src/swtab.inc` come `tools/gen_swsprites.py` (stesso testo,
  stessa assegnazione dei frame ai segmenti), salva i frame cambiati in `assets/swsprite_edits.json` (pixel nuovi e originali:
  `gen_swsprites.py` li riapplica per nome) e, nelle ROM compilate con i frame di prima (`dist/manor.rom`, `src/editor.rom`,
  `src/editor_test.rom`), sostituisce i segmenti 10-13 e la tabella `swf_adr`/`swf_seg` (il risultato e' identico a una
  ricompilazione); altrimenti indica le ROM da ricompilare (Gioco > Compila).
- Piu' pixel opachi = piu' codice: se i frame non stanno piu' negli 8120 byte utili dei 4 segmenti il salvataggio si rifiuta.
  Un frame tutto trasparente non si puo' salvare.
- Vale solo per MSX2+ / turbo R: sul V9938 il gioco usa gli sprite hardware (`assets/sprites.bin`, `tools/gen_sprites.py`).

### Menu Gioco
- **Compila** (F7): salva prima le modifiche (se si conferma), compila come `src/build.sh` (`sjasmplus editor.asm`, poi
  `sjasmplus -DTESTBUILD editor.asm` in `src/`) e copia `src/editor.rom` in `dist/manor.rom`. La finestra mostra l'uscita di
  sjasmplus (senza gli avvisi attesi "RAM limit exceeded"); se ci sono errori `dist/manor.rom` non cambia.
- **Compila e avvia in openMSX** (F5): come sopra, poi avvia il gioco come `dist/run_game.bat`
  (`-machine <macchina> -ext unapinet -script dist/manor.tcl`; macchina da Opzioni > Macchina per la prova).
- sjasmplus si cerca in Opzioni > Percorso di sjasmplus, nella variabile `SJASMPLUS` e nel `PATH`.

## Limiti
- Dei font si modificano solo i pixel dei glifi esistenti (non il numero di glifi ne' le rampe/schemi di colore, che stanno nel codice).
- Dei tile si modificano pixel e classe di collisione; nomi, palette e numero di tile no (si rigenerano con gli script Python di `tools/`).
- Degli sprite software si modificano i pixel dei 71 frame esistenti (non il numero di frame ne' la palette); gli sprite hardware del V9938 no.
- Il Creator non pubblica sul server: un livello normale si pubblica dall'editor del gioco (tasto U) dopo averlo superato
  (`docs/VALIDATION.md`), oppure si aggiunge ai livelli di esempio di `net/server/seedlevels.py`.
- La ricompilazione della ROM (menu Gioco, o quando cambia il numero di livelli della campagna) richiede sjasmplus.
