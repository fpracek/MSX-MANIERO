; swspr.asm - SPRITE SOFTWARE con triplo buffer (solo V9958, scroll ad anello): spike dell'eroe.
; Modello di soccerwl (Tools/SpriteEncoder.py): ogni sprite e' codice Z80 compilato che scrive in VRAM solo i pixel opachi;
; niente limite di 8 sprite per riga, tutti i colori. Qui l'anello da 256 px e' triplicato:
;   pagine 0,1,2 = viste (y 0, 256, 512), pagina 3 righe 0..191 = master dello sfondo (y 768), tileset a y 960.
; A ogni fotogramma f: si MOSTRA la pagina S; si CANCELLA nella pagina E=(S+2)%3 lo sprite che c'era (HMMM dal master);
; si DISEGNA nella pagina D=(S+1)%3 la nuova posizione (che si vedra' al fotogramma f+1). Ogni pagina ricorda camera e
; posizione dello sprite. Le strisce di mondo entrano nel master (tile) e da li si copiano nelle viste (HMMM).
; Gli sprite sono a x pari (2 px per byte). Se lo sprite attraversa la cucitura dell'anello (x>240) o il confine di 16 KB
; della VRAM (riga 128 di una pagina) si disegna in un'area di lavoro (pagina 2, riga 224) e si copia con LMMM (TIMP).
; Con sw_on = 0 non cambia nulla: gli sprite restano hardware.
p_sw    equ PXV+6               ; 1 = abilita gli sprite software (V9958, un giocatore)
sw_on   equ PXV+0x10            ; attivo nella prova corrente
sw_S    equ PXV+0x11            ; pagina mostrata (0..2)
SWN     equ 18                  ; oggetti: 0-7 nemici, 8 giocatore 2, 9 giocatore 1, 10-11 proiettili, 12 moneta bonus, 13-16 piattaforme mobili (2 x due meta') / quadranti del boss, 17 colpo del boss
SWO     equ 0xCD00              ; SWN x 4 byte: frame (0xFF = assente), x del mondo (2), y  (RAM di reach.asm: libera in gioco)
SWOK    equ 0xCD50              ; 3 pagine x SWN: l'oggetto e' stato disegnato in quella vista
SWX     equ 0xCD88              ; 3 x SWN: x nell'anello (pari)
SWY     equ 0xCDC0              ; 3 x SWN: y
; piattaforme mobili (bullets.asm): 2 x 8 byte (tipo 0/1 H/2 V, R passi, x0 (2), y0 mondo (2), fase, periodo), eroi sopra, tempo, scratch
PLT     equ 0xE3DC
pl_on   equ 0xE3EC               ; 2 byte: su quale piattaforma sta ciascun eroe (0 = nessuna, 1-2)
pl_t    equ 0xE3EE               ; fotogrammi (il tipo H avanza un passo ogni due)
pz_x0   equ 0xE3EF               ; scratch: 2 byte ciascuno
pz_y0   equ 0xE3F1
pz_x1   equ 0xE3F3
pz_y1   equ 0xE3F5
pz_ref  equ 0xE3F7
pz_dp   equ 0xE3F9
ch_lat  equ 0xE3C2               ; 2 byte: tasto azione premuto nel fotogramma precedente, per eroe (forzieri)
ch_x    equ 0xE3C4               ; scratch dei forzieri: x, y dell'eroe
ch_y    equ 0xE3C6
bl_die  equ 0xE3C8               ; 1 = l'esca chiede una vita in meno (la toglie hud.asm dopo bt_x)
ch_k    equ 0xE3C9               ; 3 byte: tipo di forziere aperto, eroe che l'ha aperto, forma (coppia / una casella)
ch_n    equ 0xE3CD               ; forzieri aperti in questo livello (riepilogo)
ai_r    equ 0xE3CF               ; esito dell'IA estesa (enemy.asm gb_ext): 0 cammina, 1 solo gravita', 2 niente
lv_f    equ 0xE3CE               ; bit 0 pagina, bit 1 reliquiario trovati in questo livello (riepilogo)
p_cst   equ 0xE3FE               ; 2 byte: travestimento da poliziotto (T_UNIF), per eroe: unita' di 4 fotogrammi che restano (act_read_i)
                                 ; (p_cst = p_inv | 2: ci si passa con set 1,l)
CST_T   equ 150                  ; ~10 s
CST_END equ 32                   ; ultimi ~2 s: lampeggia
p_inv   equ 0xE3FC               ; 2 byte: fotogrammi di invulnerabilita' dopo la rinascita, per eroe (li scala bk_fr, swengine.asm)
INV_T   equ 60
DEAD_T  equ 76                  ; durata della morte dell'eroe in fotogrammi (p_dead): colpito, a terra, nuvola e, sotto TOMB_T, la lapide
TOMB_T  equ 34
rl_mask equ 0xE3CC               ; bit 0-3: reliquiari trovati, bit 4-7: pagine del diario (per livello della campagna 0-3); si azzera con i punteggi
RB      equ 0xCE10               ; 33 byte: avviso con numero (reliquiario)
PLW     equ 20                  ; passi di sosta agli estremi
; proiettili (bullets.asm): zona libera 0xE3B0-0xE3CF
AMMO0   equ 3                    ; munizioni a inizio partita (si azzerano al game over); max 5, +1 ogni 5 monete
BLIFE   equ 24                   ; fotogrammi di volo (4 px l'uno = 96 px di gittata)
bl_ammo equ 0xE3B0               ; riserva comune dei giocatori
bl_coin equ 0xE3B1               ; monete raccolte dall'ultima munizione
bl_snd  equ 0xE3B2               ; effetto da suonare (numero + 1)
bl_prev equ 0xE3B3               ; 2 byte: tasto di sparo premuto nel fotogramma precedente, per giocatore
p_vlim  equ 0xE3DA               ; 2 byte: velocita' massima orizzontale (acqua / terreno lento), calcolata da lim_x
bn_s    equ 0xE3AA               ; 2 byte: testo dell'avviso (in coda al segmento 14)
bm_st   equ 0xE3D0               ; moneta bonus: 0 non ancora, 1 visibile, 2 presa
bm_left equ 0xE3D1               ; monete-tile ancora da raccogliere (0 = livello senza monete o gia' tutte prese)
bm_col  equ 0xE3D2               ; posizione della moneta bonus in BIG: la cella della prima moneta-tile del livello
bm_row  equ 0xE3D3
bm_x    equ 0xE3D4               ; 2 byte: x in pixel
bm_py    equ 0xE3D6
BUL     equ 0xE3B8               ; 2 x 5 byte: vita (0 = libero), x (2), y, direzione (bit 0: 0 destra, 1 sinistra; bit 1: frusta; bit 2: frusta che ha gia' colpito)
wp_sel  equ 0xE3B5               ; 2 byte: arma di ciascun giocatore (0 pistola, 1 frusta); a ogni inizio livello: pistola se ce l'ha (wp_init)
wp_has  equ 0xE3B7               ; pistola posseduta: bit 0 giocatore 1, bit 1 giocatore 2 (gun.asm); si parte con la sola frusta
wp_lbl  equ 0xCE32               ; 2 byte: etichetta delle munizioni nell'HUD (nel segmento 14): "AMMO", o "WHIP" con la frusta (un giocatore)
WLIFE   equ 14                   ; durata di una frustata in fotogrammi: 13-11 caricamento, 10-4 tesa (colpisce), 3-1 ritorno
WHDX    equ 16                   ; la frusta sta nella cella accanto all'eroe: arriva a ~28 px (il proiettile a ~100)
sw_cam  equ PXV+0x1C            ; 3 x 2 byte: camera di ogni pagina
sw_lo   equ PXV+0x22            ; 4 x 2 byte: lo (primo px valido dell'anello) per le pagine 0..2 e il master (3)
sw_idle equ PXV+0x2A            ; 2 byte: giri di attesa del vblank nell'ultimo fotogramma (misura del carico)
sw_ovr  equ PXV+0x2C            ; 2 byte: fotogrammi in cui il vblank era gia' passato
sw_fn   equ PXV+0x2E            ; 2 byte: fotogrammi eseguiti
sx_x    equ PXV+0x30
sx_n    equ PXV+0x31
sx_y    equ PXV+0x32
sx_h    equ PXV+0x33
sx_pg   equ PXV+0x34
sw_D    equ PXV+0x35
sw_E    equ PXV+0x36
sw_rx   equ PXV+0x37
sw_ry   equ PXV+0x38
sx_t    equ PXV+0x39
sx_n2   equ PXV+0x3A
p_cmax  equ PXV+0x4B            ; 2 byte: camera massima = larghezza del livello (ultima colonna non vuota + 1) * 16 - 256
p_needk equ PXV+0x4D            ; 1 byte: il livello ha una chiave (serve per uscire)
p_cr    equ PXV+0x4E            ; livelli alti (tall.asm): riga di BIG in cima alla finestra MAP
p_tall  equ PXV+0x4F            ; 1 = livello alto (32 righe) in BIG
p_tkey  equ PXV+0x50            ; 1 = c'e' una chiave in BIG
; HUD dei livelli alti (hud.asm) e geometria delle viste
h_init  equ PXV+0x5E            ; 0xA5 = punteggi inizializzati
h_sc1   equ PXV+0x5F            ; 3 byte BCD (LSB per primo)
h_sc2   equ PXV+0x62
h_hi    equ PXV+0x65
h_life  equ PXV+0x68
h_dirty equ PXV+0x69            ; bit0 = fascia alta da ridisegnare, bit1 = bassa
p_voff  equ PXV+0x6A            ; riga della vista dove inizia il gioco: 0 normale, 8 con l'HUD
p_vh    equ PXV+0x6B            ; altezza del gioco in righe: 192 / 176
p_vmax  equ PXV+0x6C            ; y massima (esclusa) di un oggetto interamente visibile: 177 / 161
p_vr1   equ PXV+0x6D            ; ultima riga di tile disegnata nel master: MAPH-1 / 10
h_nrow  equ PXV+0x6E
h_tmp   equ PXV+0x6F
h_f1    equ PXV+0x70
h_f2    equ PXV+0x71
h_fill  equ PXV+0x72
h_line  equ PXV+0x73
h_col   equ PXV+0x74
h_rm    equ PXV+0x75
h_ad    equ PXV+0x76            ; 2 byte
h_rows  equ PXV+0x78
h_pg    equ PXV+0x79
h_rot   equ PXV+0x7A
h_sx    equ PXV+0x7B
h_dx    equ PXV+0x7C
h_nx    equ PXV+0x7D
h_nh    equ PXV+0x7E
h_sy    equ PXV+0x7F
h_dy    equ PXV+0x80
h_buf   equ PXV+0x81            ; 8 byte
h_lr    equ PXV+0x8A            ; 3 byte: rotazione dell'ultima copia dell'HUD in ogni vista (0xFF = da rifare)
; interruzione di linea per l'HUD fermo (irq.asm): vettori IM2 a 0xEC00, gestore a 0xEDED
isr_st  equ PXV+0x90            ; 0 = prossima IRQ alla riga alta (scroll di gioco), 1 = alla riga bassa (scroll 0)
isr_c26 equ PXV+0x91            ; valori R#26/R#27 della vista mostrata (scritti da sw_show)
isr_c27 equ PXV+0x92
irq_on  equ PXV+0x93            ; 1 = interrupt abilitati (solo durante la prova di un livello alto)
isr_mp  equ PXV+0x94
sw_inframe equ PXV+0x95         ; 1 = si sta eseguendo un frame compilato (coppie di indirizzo non interrompibili)
isr_l1  equ PXV+0x96            ; R#19 per la riga alta
isr_l2  equ PXV+0x97            ; R#19 per la riga bassa
isr_r1  equ PXV+0x98            ; RG1SAV originale
vdp_r15 equ PXV+0x9A            ; valore di R#15 (selezione del registro di stato) che la ISR deve ripristinare
h_more  equ PXV+0x8D            ; 1 = restano cifre da ridisegnare (una per fotogramma)
h_one   equ PXV+0x8E            ; 1 = aggiornamento parziale: una cifra per chiamata
h_b2    equ PXV+0x9E            ; 2 byte: un carattere + 0 (hud_str)
h_sh1   equ 0xC74E              ; ombre dei tre numeri dell'HUD (6 byte ciascuna): cifre gia' disegnate
h_sh2   equ 0xC754
h_sh3   equ 0xC75A
isr_s27 equ PXV+0x9D            ; R#27 dell'evento in corso
isr_s26 equ PXV+0x9C            ; R#26 dell'evento in corso
isr_v   equ PXV+0x9B            ; R#23 attuale (la riga di confronto di R#19 dipende dallo scroll verticale)
isr_vb  equ PXV+0x99            ; bit7 = la ISR ha consumato il flag di vblank (sw_vwait lo deve considerare visto)
; scroll verticale continuo dei livelli alti (vscroll.asm): anelli di 192 righe (12 righe di tile) in master e viste.
; Blocco di variabili libero 0xC6D0-0xC71F.
vs_cy   equ 0xC6D0              ; 3 word: camera Y (px del livello) di ogni vista (0..2)
vs_kt   equ 0xC6D6              ; 4 byte: riga di livello in cima alle 12 righe valide di ogni pagina (0..2 viste, 3 master)
p_camy  equ 0xC6DA              ; 2 byte: camera Y del master
r_kt    equ 0xC6DC              ; riga di livello della 'cima' dell'anello usata per il disegno
r_km    equ 0xC6DD              ; r_kt mod 12
vm_t0   equ 0xC6DE              ; scratch
vm_t1   equ 0xC6DF
vm_t2   equ 0xC6E0
vm_t3   equ 0xC6E1
vm_lo0  equ 0xC6E2              ; 2 byte
vm_nlo  equ 0xC6E4              ; 2 byte
vm_dy   equ 0xC6E6              ; 2 byte
isr_ev  equ 0xC6E8              ; 4 eventi x 5 byte (riga-1, R#23, R#26, R#27, R#2); riga = 0xFF: evento disattivato
sw_wy   equ PXV+0x89            ; y dell'oggetto nella finestra (la y nella vista e' sw_ry = sw_wy + p_voff)
sw_t    equ PXV+0x3B            ; 2 byte
sw_j    equ PXV+0x3E            ; oggetto corrente
sw_fr   equ PXV+0x3F            ; frame dell'oggetto corrente
sw_dbg  equ PXV+0x3D            ; solo misure: bit0 = salta sw_update, bit1 = salta fisica/nemici
SWSCR_Y equ 736                 ; area di lavoro: pagina 2, riga 224 (0x17000)

; ------------------------------------------------------------------------- ciclo di gioco
pl_sw:  call sw_vwait
        call sw_show
        call snd_tick
        ld bc,pal_st_i          ; dissolvenza in entrata (se in corso)
        call seg3_tr
        call read_inputs
        ld a,7
        call readrow
        bit 2,a                 ; ESC
        jr nz,pls_ne
        ld a,1
        ld (o_nq),a
        ld a,(o_net)
        or a
        jr nz,pls_ne            ; online: ESC viaggia coi tasti e chiude la partita su entrambe le macchine
        ld a,1
        ld (p_exit),a
pls_ne: ld a,(o_net)
        or a
        call nz,NETRT+12        ; online: tasti sincronizzati col partner (netonline.asm)
        ld a,(sw_dbg)
        bit 1,a
        jr nz,pls_nl
        ld a,(p_two)
        or a
        jr nz,pls_2
        call play_physics
        call ent_update
        call ent_hit
pls_nl: call hero_calcframe
        jr pls_cm
pls_2:  call play_2p_sw         ; due giocatori: fisica e frame di entrambi, camera sul leader
pls_cm: call win_check
        call ring_frame         ; politica di camera (in sw_on aggiorna solo p_cam)
        ld a,(sw_dbg)
        bit 0,a
        call z,sw_update
        call sw_sat             ; sprite hardware: nemici e HUD (l'eroe e' software)
        ld a,(sw_S)
        inc a
        cp 3
        jr c,pls_s
        xor a
pls_s:  ld (sw_S),a
        ld a,(p_exit)
        or a
        jr z,pl_sw
        jp play_end

; attesa del vblank misurando i giri a vuoto
sw_vwait:
        ld hl,0
        ld a,(isr_vb)
        or a
        jr z,swv_l
        xor a
        ld (isr_vb),a
        jr swv_d
swv_l:  in a,(0x99)
        rlca
        jr c,swv_d
        inc hl
        jr swv_l
swv_d:  ld (sw_idle),hl
        ld a,h
        or l
        jr nz,swv_n
        ld hl,(sw_ovr)
        inc hl
        ld (sw_ovr),hl
swv_n:  ld hl,(sw_fn)
        inc hl
        ld (sw_fn),hl
        ret


; ---- ingressi in pagina 1: il motore sta nel segmento 3 (finestra A000, insieme ai frame compilati)
sw_show:   ld bc,sw_show_i
           jr sw_tr
sw_update: ld bc,sw_update_i
           jr sw_tr
sw_fill:   ld bc,sw_fill_i
           jr sw_tr
sw_cell:   ld bc,sw_cell_i
           jr sw_tr
win_check: ld bc,win_check_i
           jr sw_tr
win_fit:   ld bc,win_fit_i
           jr sw_tr
tall_init: ld bc,tall_init_i
           jr sw_tr
tall_decode: ld bc,tall_decode_i
           jr sw_tr
ask_title: ld a,14                      ; nome del livello (titolo.asm, in coda al segmento 14); i flag tornano come li lascia la routine
           ld (0xB000),a
           call ask_title_i
           ld a,HEROSEG
           ld (0xB000),a
           jp fade_in                   ; si torna all'editor: palette normale (fade_in conserva AF: i flag restano)
lb_call:   ld bc,lb_i                   ; classifica: A = livello della campagna (bit 7 = solo classifica)
           jr s3t
hud_item:  ld bc,hud_item_i             ; A = tile raccolto
           jr s3t
tall_spawn: ld bc,tall_spawn_all
           jr sw_tr
tall_wt:   ld bc,tall_wt_i
           jr sw_tr
irq_start: ld bc,irq_start_i
           jr sw_tr
irq_stop:  ld bc,irq_stop_i
           jr sw_tr
tpk_kill_p: ld bc,tpk_kill_i             ; nemico abbattuto di balzo (tpark.asm): DE = nemico
           jr s3t
hud_kill:  ld bc,hud_kill_i
           jr s3t
story:     ld c,a                      ; cartello del capitolo / finale (story.asm, segmento 2)
           ld hl,story_x
           jp k2c
hud_win:   ld bc,hud_win_i
           jr s3t
act_read:  ld bc,act_read_i
           jr s3t
bul_fire:  ld bc,bul_fire_i             ; sparo (bullets.asm): da play_physics
           jr s3t
plat_hero: ld bc,plat_i                ; piattaforme mobili: trasporto e atterraggio (bullets.asm), da play_physics
           jr s3t
hud_die:   ld bc,hud_die_i
s3t:       jp seg3_tr
view_geo:  ld bc,view_geo_i
sw_tr:     ld a,3
           ld (0xB000),a
           call sw_jbc
           ld a,HEROSEG
           ld (0xB000),a
           ret
sw_jbc:    push bc
           ret

; sprite hardware: solo l'HUD (piani 10-15); eroe e nemici (piani 0-9) sono software
sw_sat:
        ld hl,0x7600
        call vram_w
        ld b,5
ssb_l:  push bc
        ld hl,hide_attr
        ld bc,0x0898
        otir
        pop bc
        djnz ssb_l
        ld a,(p_tall)           ; livelli alti: l'HUD e' quello nelle viste (hud.asm)
        or a
        ret nz
        jp hud_attr

