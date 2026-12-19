# Allineamento con "Il Maniero" originale (ALLINEAMENTO_GIOCO.pdf)

Verifica di THE MANOR (MSX2+/V9958, Z80 asm) rispetto alla checklist del gioco originale di Nicola Brogelli
(https://github.com/nicolabrogelli/MSXIlManiero, V9990 + MSXgl/SDCC). La numerazione segue il PDF.

**Premessa.** Non e' un porting del codice: THE MANOR e' una reimplementazione che riusa grafica e livelli dell'originale.
Il PDF descrive il motore C su V9990 e la sua "variante di rete": i capitoli 2 (segmenti/V9990), 5.4-5.5 (palette V9990) e
11.3 non hanno senso qui e sono marcati **N/A**. Stato: **OK** = presente e collaudato, **PARZ** = presente in forma diversa
o incompleta, **DA FARE** = assente, **N/A** = non applicabile.

Metodo: lettura del codice e della documentazione del repo (tile/classi in `assets/tileset.inc`, `src/play.asm`, `blocks.asm`,
`props.asm`, `hud.asm`, `audio.asm`, `coop.asm`, `campaign.asm`). Le voci marcate "da verificare" non sono state provate in
esecuzione in questa passata.

## 1. Quadro generale
| Punto | Stato | Note |
|---|---|---|
| 1.1 Piattaforma | N/A / PARZ | Qui MSX2+/turbo R con V9958 (screen 5), SCC per l'audio, ROM 2 MB su Yamanooto/flash. Non serve GFX9000 |
| 1.2 Storia e 9 capitoli | PARZ | Storia adattata ai 4 livelli (`storytext.inc` in seg 2, `story_x` in `story.asm`): introduzione prima del livello 1, cartello CHAPTER n + titolo + obiettivo a ogni livello, finale dopo il boss in due versioni (con le 4 pagine del diario = scoperta della mappa del tesoro, altrimenti 'cerca le pagine'), con RELICS e PAGES. Provato in openMSX (`t_story.tcl`, `t_story2.tcl`). I capitoli oltre il quarto hanno gia' il cartello (`CHAPTER 5-9`, "BONUS LEVEL / REACH THE EXIT", tabella `st_ch` a 9 voci in `storytext.inc`; provato col livello 5 di Nicola, `t_chap5.tcl`): basta aggiungere livelli a `campaign.bin` (Creator) e alzare `cp_n` fino a 9. Restano: i livelli 6-9 (la campagna ne ha 5, il 5 e' un livello piatto del Creator dopo il boss), testi narrativi su misura, musica propria (oltre il 4 si ripetono i brani, `cp_sel & 3`), reliquiari/pagine solo nei primi 4 livelli (`rl_mask` ha 4+4 bit) e il colonnello Kraus come personaggio |
| 1.3 Ciclo di gioco | PARZ | Esplora, monete/gemme/chiavi, uscita con chiave: si. Sparo, forzieri-premio, diario, riepilogo con bonus: no |
| 1.4 Modalita' | PARZ | 1 giocatore e co-op sullo stesso computer: si (+ co-op online via relay UDP). **Turni (stile cabinato): no** |
| 1.5 Comandi | PARZ | Frecce+SPAZIO / joystick 1; P2 joystick 2 o A D W S Z. Niente tasto sparo/azione, niente REDEFINE KEYS |
| 1.6 Schermate | PARZ | Titolo e menu si; niente attract con classifica/crediti, password, game over con password |

## 2. Architettura  -> tutto N/A
2.1 segmenti ROM/trampolini, 2.2 tabelle in RAM, 2.3 moduli MSXgl, 2.4 copia RAM sprite/scroll al V-Blank, 2.5 maschera dei
solidi: concetti equivalenti esistono (segmenti ASCII8 con trampolini `seg3_tr`/`sw_tr`, `tile_class` a 1 byte per tile, IM2 per
l'HUD), ma sono scelte del motore V9958 e non vanno allineate punto per punto.

## 3. Meccaniche del giocatore
| Punto | Stato | Note |
|---|---|---|
| 3.1 Movimento, salto, gravita' | OK (diverso) | Fisica a virgola fissa 8.8, salto max 29 px, head-bump, coyote time. Parametri propri, non quelli dell'originale (1 px/frame, JUMP_FORCE). Da verificare: buffer del salto (3 frame) |
| 3.2 Scale | OK | Tile ladder classe "scalabile", salita/discesa, test `t_climb*.tcl`. Da verificare: animazione ferma se non si muove |
| 3.3 Terreni lenti | OK | A terra la velocita' massima dipende dal tile sotto i piedi (`lim_x` in `bullets.asm`, tabella `gt_tab`): legno 75%, erba 50%, acqua invariata. Tile e percentuali scelti da me (il PDF non li elenca); niente fango. Test `t_slow.tcl` |
| 3.4 Sparo e proiettili | OK (campagna) | `M` / `C` / pulsante B del joystick; un proiettile per giocatore, gittata 96 px, si ferma sui muri; nemico abbattuto +50; munizioni max 5 (si parte da 3), +1 ogni 5 monete, persistono tra i livelli, azzerate al game over; HUD AMMO aggiornato (`bullets.asm`, test `t_shoot*.tcl`). Differenze: riserva comune ai due giocatori; solo livelli con sprite software; effetto sonoro riusato (SFX_HIT / SFX_STOMP) |
| 3.5 Vite, colpi, morte | PARZ | Vite, morte, checkpoint (`T_CHKPT`), game over che torna al menu: si. Niente riserva/vita extra a punteggio, niente password al game over |
| 3.5b Frusta (seconda arma) | OK (livelli con sprite software) | Il tasto azione alterna pistola e frusta (`wp_tg`, `bullets.asm`), se l'eroe non e' davanti a una porta o a un forziere; col joystick GIU' + B (B da solo = azione + sparo, non cambia arma). Il tasto di sparo da' la frustata: nessuna munizione, ~28 px di portata (proiettile ~100), 14 fotogrammi (3 caricamento, 7 tesa, 3 ritorno), un nemico per colpo, vale anche contro il boss. Arma per giocatore (`wp_sel`). **Si parte con la sola frusta**: la pistola si trova nel forziere `T_CHGUN` (uno in ogni livello della campagna, vicino alla partenza) e resta da un livello all'altro (`wp_has`, un bit per giocatore) finche' chi la porta non muore: allora resta a terra dove e' morto (`T_GUN`, 134, solo in gioco; nella prima cella vuota risalendo fino a 3 righe se la cella e' occupata, per es. spuntoni o forziere; morto fuori mappa la tiene) e la raccoglie chi la tocca senza averne una. Senza pistola il cambio d'arma non fa nulla. Si azzera al game over. Codice `gun.asm` (pagina 1). HUD: AMMO con le caselle delle munizioni / WHIP con il disegno della frusta al posto delle caselle (glifi `#$%&@` del font dell'HUD, `WHIP_HUD` in `tools/gen_hudfont.py`, scelti in `hd_ammo`); in due giocatori l'etichetta resta AMMO con le caselle e c'e' l'avviso "PLAYER n: WHIP". Frame `wha_*`/`whb_*` in `gen_swsprites.py` |
| 3.6 Raccolte (monete, chiavi, cuori, bonus) | OK (campagna) | Moneta 10 / gemma 50 / chiave 100 / cuore +1 vita. **Moneta bonus** (sprite animato, +100, conta come oggetto in classifica): compare con il messaggio " CONGRATULATIONS! GRAB THE BONUS" quando sono raccolte tutte le monete-tile; sta nella cella della prima moneta-tile del livello (posizione dedotta, perche' i livelli della ROM non hanno la tabella delle monete sprite). Test `t_bonus.tcl`. Il messaggio e' accorciato per stare in 32 colonne |
| 3.7 Porta d'uscita | PARZ (aggiornato) | **Fatto nei livelli alti (campagna):** si esce con il tasto azione (N / X / pulsante B del joystick) e, se il livello ha una chiave, a chiave raccolta; senza chiave compare "THE DOOR IS LOCKED!" nella fascia bassa per 100 fotogrammi, una volta per pressione (`door_try_i`, `act_read_i` in `hud.asm`; test `src/tests/t_door.tcl`). Nei livelli piatti (senza HUD) l'uscita resta al contatto. Manca la porta d'ingresso finta |
| 3.8 Camera | PARZ | Scroll orizzontale+verticale con camera di co-op condivisa; lo scroll verticale e' a scatti (`TECHNICAL.md` §9). Niente camera morbida selezionabile |

## 4. Giocatori e controlli
| Punto | Stato | Note |
|---|---|---|
| 4.1 1P / turni / co-op | PARZ | 1P e co-op OK; **turni** da fare; stato per giocatore (punteggio, vite) presente |
| 4.2 Scambio rapido stato co-op | N/A | Il motore ha due blocchi eroe separati, non uno scambio di variabili globali |
| 4.3 Tasti ridefinibili, tasto azione | PARZ | Tasto azione presente (bit 2 dei tasti: N = giocatore 1, X = giocatore 2, pulsante B dei joystick, sincronizzato anche online). Mappa ancora fissa, niente REDEFINE KEYS |
| 4.4 Joystick | OK | Joystick 1 e 2 letti dal PSG (`docs/COOP.md`); pulsante B non usato |
| 4.5 Prestazioni co-op | OK | Ciclo misurato (`t_frames/t_perf`, profiler); flicker dell'HUD verificato dopo la fusione |

## 5. Dati e livelli
| Punto | Stato | Note |
|---|---|---|
| 5.1 Riorganizzazione tile oggetti | N/A | Tileset proprio (`gen_tiles.py`/`gen_maniero.py`, 64+ tile); le mappe originali sono state importate e rimappate |
| 5.2 Palette/musica/testo per livello | PARZ | Musica per capitolo (9.1) e testo del capitolo (schermata a tutto schermo prima del livello, 150 fotogrammi o un tasto; in rete solo il tempo) per i 4 livelli della campagna. Niente palette per livello ne' cartello sovrapposto al gioco |
| 5.3 Livelli dei capitoli | PARZ | 4 livelli alti dall'originale (`import_maniero_levels.py`), non 9; i livelli 1-3 non sono completati dal bot di prova (`TECHNICAL.md` §9) |
| 5.4 Dissolvenze di palette | OK | `pal_i` (`swai.asm`, seg 3): palette dalla ROM scalata di A/8. Dissolvenza in entrata all'avvio della prova (16 fotogrammi) e in uscita durante il jingle di vittoria. Verificata leggendo la palette VDP (`t_fade2.tcl`). Non sulla morte/game over |
| 5.5 Torce animate | OK | Il tile `T_TORCH` (36) alterna col fotogramma B `T_TORCH2` (132, solo in gioco: non va messo nei livelli). `trc_run` (`bshot.asm`, segmento 15) esamina una riga della finestra per fotogramma nelle colonne visibili e `bm_tick` (segmento 14) cambia con `settile` una torcia per fotogramma; ogni riga cambia al suo turno (cambio ogni ~16 fotogrammi). Trappola: `settile` con il segmento 15 mappato in 8000 blocca il gioco (il ridisegno si aspetta il 14), quindi la routine in segmento 15 solo segnala la cella e il ridisegno lo fa il segmento 14. Test `t_torch.tcl`. La build diagnostica (`-DDBGIN`) non le anima. **Frusta:** una torcia accesa nella cella colpita o in quella sopra si spegne (`T_TORCHOFF`, 133, solo in gioco) e da' +10 a chi frusta (`wh_torch`, `blocks.asm`, pagina 1) |
| 5.6 Sprite aggiornati | OK | Eroe a frame compilati (`swfr*`), goblin/pipistrello/drago importati dall'arte originale |

## 6. Nemici
| Punto | Stato | Note |
|---|---|---|
| 6.1 Scheduler IA | PARZ | Nemici gestiti in `enemy.asm`/`swprops.asm` (fino a 8 entita'); niente budget/cursore circolare, non serve ancora |
| 6.4 Nemici sul bordo della finestra | OK | Un nemico che ricompare nell'ultima riga della finestra (livelli alti) non ha sotto di se' una riga di `MAP` (tclass dava 0xFF = vuoto): cadeva fuori e spariva dopo essersi 'affondato' nel pavimento. Ora `gb_grav` lo tiene fermo finche' la finestra scorre. Test `t_enfall.tcl` |
| 7.9 Trasporto fantasma delle piattaforme | OK | `plx_one` (`platforms.asm`) confrontava `pl_on` col numero della piattaforma in B, ma `plx_pos` sporca B: con la finestra in cima (`p_cr` = 0) B valeva 0 = `pl_on` a riposo, e l'eroe veniva trascinato dallo spostamento di ogni piattaforma (livello 2: 'salta da solo', o spostato a sinistra e bloccato). Ora B si salva sullo stack. Test `t_lv2jump.tcl` |
| 7.10 Nemici fuori finestra (livelli alti) | OK | Prima un nemico che usciva dalla finestra scorrevole spariva (e rinasceva alla posizione di partenza quando la sua riga rientrava, anche se abbattuto): il poliziotto "scompariva" mentre si giocava. Ora (`src/tpark.asm`, segmento 15 dopo `bshot.asm`, ingressi `b15s`/`tpk_kill_p`): ogni voce della lista `ENL` ha uno stato `ENS` (0 da far comparire, 1 esiste, 2 abbattuto); un nemico che esce dalla finestra si parcheggia (4 posti: ENT, ENP, y del mondo) e rientra dov'era; gli abbattuti (balzo o proiettile) non rinascono; a parcheggio pieno si torna al vecchio comportamento. Test `t_park.tcl`, `t_stomp.tcl`, `t_shootkill.tcl`. Limite: il nemico parcheggiato sta fermo finche' e' fuori finestra |
| 6.2 Tipi di IA | OK | 8 tipi (`ai.asm`): pattuglia, dormiglione, inseguitore, pauroso + SENTRY (allarme: sveglia tutti), LEADER, FOLLOWER (segue il capo, senza capo diventa inseguitore). Provato in openMSX (`t_ai.tcl`). JUMPER e TELEPORTER sono disattivi anche nell'originale |
| 6.6 Nemico stordito dal balzo | OK | Il primo balzo dall'alto stordisce il nemico per ~2 s (`ST_TIME` = 120 fotogrammi, in `enemy.asm`): sta fermo (solo gravita'; il pipistrello ondeggia sul posto), non fa male al contatto e usa i frame `SWF_STUN` (schiacciato con le stelline; negli ultimi 32 fotogrammi lampeggia col passo normale), poi riprende pattuglia e IA. Un balzo sul nemico gia' stordito, passati `ST_GRACE` = 40 fotogrammi (il rimbalzo non lo colpisce subito), gli toglie una vita: a 0 muore e diventa moneta, altrimenti e' stordito da capo. Proiettile e frusta lo uccidono come prima. Timer nei bit 1-7 del byte 4 di `ENT` (direzione nel bit 0), cosi' parcheggio e spostamenti dei livelli alti lo conservano. Sul V9938 nessun frame dedicato (il nemico resta fermo). Il boss non cambia |
| 6.5 Moneta dal nemico abbattuto | OK (livelli con sprite software) | Il nemico ucciso (balzo o proiettile) diventa una moneta (`src/killcoin.asm`, segmento 15; tipo `E_COIN` = 3 in `ENT`, stesso oggetto software): salta di ~23 px, ricade, rimbalza e resta a terra. Si raccoglie dopo ~24 fotogrammi: +10 punti a chi la prende, vale per la munizione ogni 5 monete e come oggetto in classifica, ma non per COINS prese/totale ne' per la moneta bonus. Scade dopo 510 fotogrammi (lampeggia alla fine) o se esce dalla finestra. Sul V9938 (sprite hardware) il nemico sparisce e basta |
| 6.3 CLIMBER con percorso | OK (percorso fisso) | IA 5 (`src/ai.asm`, ora nel segmento 15 con ingressi `ai_s14`/`epp_s14` in `bullets.asm`): pattuglia sul piano, sale la scala fino a mettere i piedi sulla cima (`axc_top`), pattuglia sul piano di sopra, ripassando sopra la scala la scende (`axc_ah`) e riprende sotto: ciclo ripetuto, provato per 100 s (`t_climber.tcl`, piano + scala + piattaforma). La cima di una scala regge ogni nemico (`gb_step`/`gb_grav`, come `lad_ok` per l'eroe). Non c'e' un percorso a passi scritto dal progettista (WALK_TO/CLIMB_TO/WAIT/LOOP): il tracciato e' quello della mappa; a meta' scala su/giu' resta casuale. Le 4 mappe della campagna non hanno scale

## 7. Oggetti di livello
| Punto | Stato | Note |
|---|---|---|
| 7.1 Struttura oggetti/tile dinamiche | PARZ | Tile dinamiche (`settile`/`cell_changed`) ok; niente tabella oggetti generica |
| 7.2 Checkpoint | OK | `T_CHKPT`: si riparte da li'. Toccato, lo stendardo diventa il tile 53 "Checkpoint selezionato" (`T_CHKON` = `T_M02` in `play.asm`, ridisegnato col Creator, classe decorazione), cosi' si vede che e' stato raggiunto (test `t_chkon.tcl`) |
| 7.3 Leve e cancelli | PARZ | Tile `T_LEVER`/`T_LEVERON`/`T_GATE` (119-121, nella palette editor). Toccare la leva la sposta e apre TUTTI i cancelli del livello (un solo gruppo, niente indice). Nessun livello della campagna li usa ancora. Il controllo C del gioco (`rc_scan` in `swreach.asm`, segmento 32) e la verifica del Creator li conoscono: con una leva raggiungibile i cancelli contano come aperti (seconda passata). Test: `t_lever.tcl` |
| 7.4 Piattaforme che crollano | OK | `T_CRUMB` con timer (`blocks.asm`) |
| 7.5 Spuntoni | OK | `T_SPIKES` (e lava) = pericolo che uccide al contatto |
| 7.6 Pagine del diario, finale completo | PARZ | Tile `T_PAGE` (118, al posto del decorativo M81 non usato dalla campagna; raccolta al tocco): +500, bit 4-7 di `rl_mask`, avviso "DIARY PAGE n/4", non ricompare nella stessa partita. Una per livello della campagna (4, non 5). Mancano: finale completo (non c'e' una schermata di vittoria), password, stato per giocatore. Test `t_page.tcl` |
| 7.7 Boss (colonnello) | PARZ | Livello 4 della campagna (marcatore `T_BOSS`, `src/boss.asm`): sprite 32x32 (poliziotto ingrandito, divisa rossa) su 4 oggetti software, 8 punti vita, 3 fasi (pattuglia, pattuglia veloce, carica verso l'eroe), +200 a colpo (proiettile o balzo dall'alto), +5000 e vittoria alla sconfitta, munizione ogni ~4 s a chi e' a secco, il livello non ha porta. **Spari del boss fatti** (`src/bshot.asm`, segmento 15 offset 0x1000, chiamato con `b15c`; oggetto software 17, SWN=18): in fase 2-3 un colpo ogni 128 fotogrammi nel verso del boss, 4 px per fotogramma, 70 fotogrammi di vita, tocco = vita persa (test `t_bshot.tcl`). Mancano: arena su misura (pattuglia 12 caselle) e boss negli altri livelli; co-op non provata |
| 7.8 Piattaforme mobili | PARZ | Tile marcatori `T_PLATH`/`T_PLATV` (122-123, in palette editor): la tavola 32x8 parte dal marcatore e va fino al primo tile non vuoto (H a destra max 12 caselle, V in basso max 6), sosta di 20 passi agli estremi, max 2 per livello. Moto funzione del solo tempo (adatto alla rete), si sale solo dall'alto, chi sta sopra viene trasportato e puo' saltare via; `platforms.asm`, test `t_plat.tcl`/`t_plat2.tcl`. Mancano: velocita' PLAT_FAST/REVERSE, nessun livello della campagna le usa, il trasporto non controlla i muri, 1P/2P locale non provati dal vivo |
| (extra) molla, lava, acqua, blocchi rompibili | OK | Sono in piu' rispetto al PDF (`T_SPRING`, `T_BREAK`, `T_RUNE`) |

## 8. Forzieri ed economia
| Punto | Stato | Note |
|---|---|---|
| 8.1 Forziere e contenuti | PARZ | **Tutti i forzieri sono larghi 2 caselle e identici** (anche il reliquiario): la meta' sinistra dice il contenuto (`gen_tiles.py` la disegna come copia di M24, tile 71), la destra e' sempre M25 (72); davanti alla meta' destra `ch_left` (`gun.asm`) guarda la casella a sinistra. Aperti diventano tutti `T_CHOPL`+`T_CHOPR` (130/131; `T_CHOPS` non si usa piu'); una meta' senza l'altra si apre da sola. Col tasto azione (N / X / pulsante B) davanti o sopra al forziere, una volta: M24 (casuale) estrae a peso (favorisce munizioni mancanti, vita se non al massimo, tesoro); tile fissi `T_CHAMMO` (ricarica 5), `T_CHLIFE` (+1 vita, al massimo tesoro), `T_CHGOLD` (+500), `T_CHGUN` (94, la pistola: "YOU GOT THE GUN!" e munizioni piene; a chi ce l'ha gia' solo munizioni piene) con avviso nella fascia bassa. Il vecchio `T_CHEST` (colpo da sotto = gemma) resta. Manca: grafica a 3x2 e suono dedicato, estrazione dell'host in rete. Codice `chests.asm`, test `t_chest.tcl` |
| 8.2 Economia, vita extra a punteggio | PARZ | Una vita ogni tot punti nei livelli alti; formula e riserva diverse dall'originale |
| 8.3 Forziere-esca | OK | `T_CHTRAP`: all'apertura diventa un forziere aperto, "IT WAS A TRAP!", costa una vita come un pericolo. Non conta come oggetto. Nessun livello della campagna lo usa ancora |
| 8.4 Reliquiari della valle | PARZ | Tile `T_CHREL` (127, con M25 a destra: un forziere come gli altri): col tasto azione +1000, bit del livello in `rl_mask` (si azzera col game over), avviso "RELIC n/4" (SFX_WIN), non ricompare nella stessa partita (`pl_init` lo toglie da BIG insieme alla meta' destra M25). Uno in ognuno dei 4 livelli della campagna (al posto di una moneta sul pavimento). Mancano: riepilogo "RELICS FOUND" in vittoria (non c'e' ancora una schermata di vittoria), 8 capitoli, stato per giocatore. Nota: i tile da mettere nei livelli devono avere id < 128 (bit 7 = ripetizione nell'RLE); quelli che nascono solo in gioco (leva tirata, forzieri aperti) stanno in fondo. Test `t_relic.tcl` |
| 8.5 Riepilogo di fine livello | PARZ | Schermata *LEVEL SUMMARY* (`src/summary.asm`) prima di *LEVEL CLEARED*: monete, nemici, forzieri, moneta bonus, pagina, reliquiario, vite perse; PERFECT (moneta bonus + nessuna vita persa) = +1000. Chiusura con SPAZIO/INVIO/ESC. Mancano i punti per ogni voce animati e il bonus tempo |

## 9. Audio
| Punto | Stato | Note |
|---|---|---|
| 9.1 Musica per capitolo | OK | 4 brani da 64 righe (256 byte l'uno): Cellar re minore, Cellar II la minore, Great Hall do maggiore, Tower mi minore (`gen_music.py`), scelti da `cp_sel & 3` in `snd_row`. Composizione di prima mano: da ascoltare e ritoccare |
| 9.2 Effetti sonori | PARZ | JUMP, COIN, STOMP, HIT, DIE, WIN, KEY + CHEST (forziere), PERFECT (riepilogo), ALARM (sentinella). Il TALLY (tick del conteggio) esiste come effetto 15 ma non e' collegato: il riepilogo non puo' suonare mentre disegna |

## 10. Interfaccia
| Punto | Stato | Note |
|---|---|---|
| 10.1 HUD | OK | 1UP/HI/2UP in alto, LIFE/AMMO/KEY in basso, fisso via interrupt di riga (`irq.asm`); AMMO sempre vuoto |
| 10.2 Menu e attract | PARZ | Menu titolo con 1P/2P/campagna/livelli del server/editor; niente ciclo attract ne' MODE turni |
| 10.3 Password di livello | N/A (scelta) | Niente password: i progressi (livelli superati, `cp_done`) stanno nel record impostazioni della flash Yamanooto (`cp_save` / `cp_load`). Campagna a sblocco (`cp_gate_x`, `msg32.asm`): un livello standard si gioca solo se il precedente e' superato, quelli gia' vinti si rigiocano sempre per migliorare il punteggio; i livelli del server sono sempre liberi |
| 10.4 Classifica BEST 5 | PARZ | Classifica per livello **sul server** (punti da tempo, oggetti, vite perse; soli e coppie; tempi certificati). Niente BEST 5 locale a punteggio |
| 10.5 Schermate di testo/avvisi | PARZ | Messaggi di rete/errore in inglese; nessun banner in gioco Font del testo (menu, messaggi, risultati) proprio, stile castello: `tools/gen_textfont.py` -> `src/textfont.inc`, stampa in `src/textdraw.asm` (al posto del font del BIOS) |

## 11. Strumenti e collaudo
| Punto | Stato | Note |
|---|---|---|
| 11.1 Generatori dei livelli | OK | `tools/make_levels.py`, `make_tall.py`, `import_*` con verifica di raggiungibilita' (`swreach.asm`) |
| 11.2 Test di regressione | OK | Script Tcl in `src/tests/` (campagna, co-op, rete, classifiche, flicker, bot) |
| 11.3 Avvio in openMSX | N/A | Qui `-machine Panasonic_FS-A1ST` (+ `-ext unapinet` per la rete); niente V9990 |

## Sintesi
- **Gia' funzionante** (equivalente): fisica e scale, raccolte base, checkpoint, crumble, spuntoni/lava, co-op (anche online),
  joystick, HUD fisso, livelli importati, generatori e test, sprite, classifiche server con certificazione.
- **Parziali**: porta d'uscita (manca tasto azione/avviso), forziere (un solo contenuto), vite extra, camera, audio, IA (4 tipi su 9).
- **Da portare**, in ordine di rapporto valore/costo suggerito: (1) tasto azione + "THE DOOR IS LOCKED" e porta d'ingresso finta;
  (2) sparo e proiettili con AMMO nell'HUD (il piu' grosso e riempie il vuoto gia' visibile); (3) moneta bonus + messaggio;
  (4) terreni lenti; (5) leve/cancelli e piattaforme mobili; (6) altri tipi di IA e CLIMBER; (7) forzieri a contenuti, reliquiari,
  diario, boss e finale; (8) modalita' a turni; (9) tasti ridefinibili, password, BEST 5 locale, attract; (10) musica per capitolo,
  dissolvenze, torce animate, capitoli 5-9.
- **Vincolo di spazio**: pagina 1 (~330 byte liberi) e segmento 14 sono quasi pieni (3: ~950 byte liberi, da tenere per il codice di ogni fotogramma; 15: ~1,1 KB): il codice nuovo va nei segmenti 32-62 della ROM
  da 512 KB (vedi la fine di `editor.asm`). Non nei 16-31: sono i settori flash che il gioco cancella.
