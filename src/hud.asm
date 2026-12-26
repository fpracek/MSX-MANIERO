; hud.asm - HUD "da sala giochi" dei livelli alti (segmento 3, finestra A000; ingressi in pagina 1 in swspr.asm).
;
; Lo schermo e' di 192 righe: 8 righe di HUD in alto, 176 righe di gioco (11 righe di tile) e 8 righe di HUD in basso, come in
; Il Maniero (fuori dall'area di gioco):  1UP 000000 HI 000500 2UP 000000  /  LIFE ♥♥♥ AMMO □□□□□ KEY ⚷00.
; Le due fasce (256x8) si disegnano con il font ridefinito (hudfont.inc) nel master, pagina 3 righe 176-191 (libere perche'
; in questa modalita' il master ha solo 11 righe di tile) e a ogni fotogramma si copiano (HMMM) nella vista D ruotate della
; camera, cosi' lo scorrimento orizzontale hardware dell'anello le lascia ferme sullo schermo.
; Il gioco sta nelle righe 8-183 di ogni vista: p_voff = 8, p_vh = 176 (vedi view_geo_i).
; Punteggi: moneta 10, gemma 50, chiave 100, nemico 50, livello 1000 (BCD a 3 byte). Vite: 3 per livello; il cuore ne da' una.
LIFEMAX equ 5
; statistiche della partita per la classifica (netscore.asm): tempo in fotogrammi, oggetti raccolti, vite perse.
; Stanno nella zona libera 0xE340-0xE3FF (tra gli anelli della partita online e il modulo di rete); si azzerano a ogni avvio.
r_t     equ 0xE380              ; 2 byte: fotogrammi di gioco (si fermano alla vittoria)
r_it    equ 0xE382              ; oggetti raccolti (monete, gemme, chiave, cuori)
r_dt    equ 0xE383              ; vite perse
lb_lvl  equ 0xE384              ; 2 byte: livello della classifica (bit 15 = campagna, indice nei bit 0-7)
lb_act  equ 0xE386              ; 0 = risultato dopo la vittoria, 1 = solo classifica, 2 = ticket di avvio, 3 = invio della corsa
lb_stub equ 0xE388              ; 22 byte: carica il modulo (segmento 15) in REC
lb_tk   equ 0xE3A0              ; 4 byte: ticket del server per questa partita (0 = nessuno: tempo non certificabile)
lb_sid  equ 0xE3A4              ; 2 byte: id del livello del server in gioco (0 = campagna)
cb_w    equ 0xE3A6              ; larghezza disegnata della barra del travestimento (cstbar.asm; 0 = non c'e')
cb_c    equ 0xE3A7              ; schema di colore dell'etichetta COP (1 = giocatore 1, 3 = giocatore 2)
bn_t    equ 0xE3A8              ; fotogrammi residui dell'avviso nella fascia bassa (0 = nessun avviso)
dr_lat  equ 0xE3A9              ; 1 = l'avviso "porta chiusa" e' gia' stato dato per questa pressione del tasto azione

; ------------------------------------------------------------------------- geometria delle viste
view_geo_i:
        ld hl,0
        ld (r_t),hl             ; statistiche azzerate a ogni avvio
        xor a
        ld (r_it),a
        ld (r_dt),a
        ld (bn_t),a
        ld (dr_lat),a
        ld (p_inv),a
        ld (p_inv+1),a
        ld (p_cst),a
        ld (p_cst+1),a
        ld (BUL),a              ; nessun proiettile in volo
        ld (BUL+5),a
        ld (bl_prev),a
        ld (bl_prev+1),a
        call wp_init            ; pistola in mano a chi ce l'ha, frusta agli altri (gun.asm)
        ld a,(p_foreign)        ; livello della campagna o del server: ticket per certificare il tempo
        or a
        jr z,vg_nt
        ld a,2
        call lb_go
vg_nt:  ld a,(p_tall)
        or a
        jr nz,vg_t
        xor a
        ld (p_voff),a
        ld a,192
        ld (p_vh),a
        ld a,177
        ld (p_vmax),a
        ld a,MAPH-1
        ld (p_vr1),a
        ret
vg_t:   xor a                   ; anello verticale: le 192 righe della pagina sono gioco (l'HUD sta nelle righe 192-207)
        ld (p_voff),a
        ld a,192
        ld (p_vh),a
        ld a,161
        ld (p_vmax),a
        ld a,MAPH-1
        ld (p_vr1),a
        ld hl,bm_init           ; moneta bonus: monete da raccogliere e posizione (bullets.asm)
        call b14c
        ld a,(h_init)
        cp 0xA5
        jr z,vg_i
        ld a,0xA5
        ld (h_init),a
        xor a
        ld (h_sc1),a
        ld (h_sc1+1),a
        ld (h_sc1+2),a
        ld (h_sc2),a
        ld (h_sc2+1),a
        ld (h_sc2+2),a
        ld (rl_mask),a
        ld (h_hi),a
        ld (h_hi+2),a
        ld a,5
        ld (h_hi+1),a           ; HI iniziale 000500
        ld a,AMMO0
        ld (bl_ammo),a
        xor a
        ld (bl_coin),a
        ld (wp_has),a           ; si parte con la sola frusta
vg_i:   ld a,3
        ld (h_life),a
        ld a,3
        ld (h_dirty),a
        ret

; ------------------------------------------------------------------------- eventi di gioco (A = tile / niente)
hud_item_i:
        ld b,a
        ld hl,r_it
        inc (hl)
        jr nz,hud_ic
        dec (hl)                ; (satura a 255)
hud_ic: ld a,b
        cp T_UNIF
        jr z,cst_on
        ld a,(p_tall)
        or a
        ret z
        ld a,b
        cp T_KEY
        ld de,0x0100
        jr z,hud_add
        cp T_GEM
        ld de,0x0050
        jr z,hud_add
        cp T_POTION
        jr nz,hit_c
        ld a,(h_life)           ; il cuore da' una vita
        cp LIFEMAX
        ret nc
        inc a
        ld (h_life),a
        jr hd_b
hit_c:   push bc                ; ogni 5 monete una munizione
        ld hl,bg_x
        call b14c
        pop bc
        ld de,0x0010
hud_add:
        ld hl,h_sc1
        ld a,(p_two)
        or a
        jr z,ha_p
        ld a,(p_cur)
        or a
        jr z,ha_p
        ld hl,h_sc2
ha_p:   push hl
        ld a,(hl)
        add a,e
        daa
        ld (hl),a
        inc hl
        ld a,(hl)
        adc a,d
        daa
        ld (hl),a
        inc hl
        ld a,(hl)
        adc a,0
        daa
        ld (hl),a
        pop hl
        ld de,h_hi              ; record: se punteggio > HI, HI = punteggio
        ld a,(de)
        sub (hl)
        inc de
        inc hl
        ld a,(de)
        sbc a,(hl)
        inc de
        inc hl
        ld a,(de)
        sbc a,(hl)
        jr nc,ha_d
        ld a,(hl)
        ld (h_hi+2),a
        dec hl
        ld a,(hl)
        ld (h_hi+1),a
        dec hl
        ld a,(hl)
        ld (h_hi),a
ha_d:   ld hl,h_dirty
        set 0,(hl)
        ret
hd_b:   ld hl,h_dirty
        set 1,(hl)
        ret

; divisa da poliziotto raccolta dall'eroe attivo: per ~10 s i nemici non lo vedono (ep_near) e non gli fanno male (hero_inv)
cst_on: call hero_inv
        set 1,l
        ld (hl),CST_T
        ld a,SFX_CHEST+1
        ld (bl_snd),a
        ld hl,ENP               ; chi era in allerta (ENP+7 dispari: inseguitori, capi, paurosi) torna subito alla pattuglia
        ld de,7
        ld b,E_MAX
cst_l:  ld a,(hl)
        add hl,de
        cp 4                    ; sentinella: 0xFF = allarme gia' dato
        jr z,cst_n
        res 0,(hl)
cst_n:  inc hl
        djnz cst_l
        xor a                   ; niente avviso: la fascia bassa si ridisegna con COP e la barra del tempo (hd_ammo, cstbar.asm)
        ld (bn_t),a
        ld hl,h_dirty
        set 6,(hl)
        ret

; porta d'uscita (da t_win in pagina 1): nei livelli alti si esce solo con il tasto azione (bit 2 di v_k8) e, se il livello ha
; una chiave, a chiave raccolta; altrimenti compare "THE DOOR IS LOCKED!" per 100 fotogrammi, una volta per pressione.
; Nei livelli piatti (senza HUD) l'uscita resta al contatto.
door_try_i:
        ld a,(p_tall)
        or a
        jr z,dt_go
        ld a,(v_k8)
        and 4
        ret z
        ld a,(p_needk)
        or a
        jr z,dt_go
        ld a,(p_keys)
        or a
        jr nz,dt_go
        ld a,(dr_lat)
        or a
        ret nz
        inc a
        ld (dr_lat),a
        ld hl,s_lock
ban_hl: ld (bn_s),hl
        ld a,100
        ld (bn_t),a
        ld hl,h_dirty
        set 5,(hl)
        ret
dt_go:  call hud_win_i
        ld a,1
        ld (p_win),a
        ld (p_exit),a
        call snd_music_off
        ld a,SFX_WIN
        jp sfx_a

; ogni fotogramma (da read_inputs, che ha gia' letto tutti i tasti: KMAP / KMAP2, keys.asm): avviso della porta e v_k8
act_read_i:
        ld a,(p_tick)           ; travestimenti: contatori in unita' di 4 fotogrammi
        and 3
        jr nz,ar_t
        ld hl,p_cst
        ld b,2
ar_l:   ld a,(hl)
        or a
        jr z,ar_n
        dec (hl)
ar_n:   inc hl
        djnz ar_l
        ld hl,(p_cst)           ; barra del tempo: solo se c'e' un travestimento o la barra e' ancora a schermo
        ld a,(cb_w)
        or h
        or l
        ld hl,cb_tick           ; (cstbar.asm, segmento 15)
        call nz,b15s
ar_t:
        ld a,(p_two)
        or a
        ld a,(p_in1)
        jr z,ar_c
        ld hl,p_in2
        or (hl)
ar_c:   and 4
        jr nz,ar_v
        ld (dr_lat),a           ; nessuno preme il tasto azione: la prossima pressione puo' dare di nuovo l'avviso
ar_v:   ld a,(p_in1)
        ld (v_k8),a
        ret

; ---- proiettili (bullets.asm, in coda al segmento 14: finestra 8000). Il codice di quel segmento non puo' chiamare routine che
; cambiano BANKW (suoni, hud_str): tornano qui come bl_snd (numero di effetto + 1) e si suonano dopo.
bul_fire_i:
        ld hl,bf_x
        jr b14c
lever_i:
        ld hl,lv_x
        jr b14c
plat_i:
        ld hl,plat_x
        jr b14c
bul_tick_i:
        ld hl,bt_w
        call b14c
        ld a,(bl_die)           ; esca: vita in meno (hud_die_i sta in questo segmento)
        or a
        ret z
        xor a
        ld (bl_die),a
        jp hud_die_i
mq_t3:  ld hl,mq_tick           ; riga di scorrimento del menu (marquee.asm, segmento 14)
        jr b14c
b14c:   ld a,14
        ld (BANKW),a
        call sw_jphl
        ld a,SCCMAP
        ld (BANKW),a
        ld a,(bl_snd)
        or a
        ret z
        dec a
        ld hl,bl_snd
        ld (hl),0
        jp sfx_a

; segmento 15 in 8000 per il colpo del boss e le torce (bshot.asm a 0x9000; HL = routine): come b14c, ma senza il giro dei suoni; BANKW torna a 14
b15c:   ld a,15
        ld (BANKW),a
        call sw_jphl            ; HL = punto d'ingresso nel segmento 15 (bshot.asm)
        ld a,14
        ld (BANKW),a
        ret

; come b15c ma chiamata dal segmento 3 (tall.asm, enemy.asm): BANKW torna a SCCMAP
b15s:   ld a,15
        ld (BANKW),a
        call sw_jphl
        ld a,SCCMAP
        ld (BANKW),a
        ret

tpk_kill_i:                             ; da enemy.asm (pagina 1) via tpk_kill_p / seg3_tr: nemico in (tpk_ep)
        ld de,(tpk_ep)
        ld hl,tpk_kill
        jp b15s

hud_kill_i:
        ld a,(p_tall)
        or a
        ret z
        ld de,0x0050
        jp hud_add

hud_win_i:
        ld a,(p_tall)
        or a
        ret z
        ld a,(p_win)            ; una sola volta (il portale puo' toccarsi con due tile)
        or a
        ret nz
        ld de,0x1000
        jp hud_add

hud_die_i:
        ld hl,r_dt
        inc (hl)
        jr nz,hdi_c
        dec (hl)
hdi_c:  ld a,(p_tall)
        or a
        ret z
        ld a,(h_life)
        or a
        ret z
        dec a                   ; a zero: game over, ma dopo l'animazione della morte (hero_die_i)
        ld (h_life),a
        jp hd_b

; ---- animazione della morte dell'eroe (blocco attivo), da play_physics a ogni fotogramma con p_dead gia' scalato (DEAD_T-1..0): un saltello,
; poi cade fino al terreno. Le pose le sceglie hd_fr (swengine.asm). Il punto della morte resta in p_oy (win_shift lo sposta con la
; finestra) e torna in p_y alla fine: li' gun_drop lascia la pistola.
; Se e' arrivato a terra, sotto TOMB_T spunta la lapide, allineata alla cella: p_climb = 1; altrimenti (vuoto, V9938) si rinasce subito.
HD_VY   equ -0x1A0              ; saltello: ~7 px
hero_die_i:
        ld a,(p_dead)
        or a
        jp z,hdy_z
        cp TOMB_T-1
        jp z,hdy_t
        ret c                   ; lapide: fermo
        cp DEAD_T-1
        jr nz,hdy_m
        ld hl,(p_y)
        ld (p_oy),hl
        ld hl,HD_VY
        ld (p_vy),hl
        xor a
        ld (p_yf),a
        ld (p_climb),a
        call cst_off            ; perde il travestimento
hdy_m:  ld a,(sw_on)            ; sprite hardware: l'eroe morto non si vede
        or a
        ret z
        ld a,(p_y+1)            ; sopra o sotto la finestra: fermo
        or a
        ret nz
        ld a,(p_y)
        cp MAPH*16
        ret nc
        ld d,a
        ld a,(p_yf)
        ld e,a
        ld hl,(p_vy)
        ld bc,GRAV
        add hl,bc
        bit 7,h
        jr z,hdy_d
        ld (p_vy),hl            ; ---- sale: si ferma contro i soffitti
        add hl,de
        jr nc,hdy_0
        ld b,h
        ld c,3
        call hdy_c
        call blocks
        jr c,hdy_0
        ld c,12
        call hdy_c
        call blocks
        jr nc,hdy_s
hdy_0:  ld hl,0
        ld (p_vy),hl
        ret
hdy_d:  ld a,h                  ; ---- scende
        cp MAXFALL >> 8
        jr c,hdy_v
        ld hl,MAXFALL
hdy_v:  ld (p_vy),hl
        add hl,de
        ld a,h
        add a,16
        ld b,a
        ld c,3
        call hdy_f
        jr c,hdy_l
        ld c,12
        call hdy_f
        jr nc,hdy_s
hdy_l:  ld a,h                  ; a terra
        and 0xF0
        ld h,a
        ld l,0
        push hl
        call hdy_0
        pop hl
hdy_s:  ld a,h
        ld (p_y),a
        ld a,l
        ld (p_yf),a
        ret
; B = y, C = scarto x -> classe del tile (HL, BC conservati)
hdy_c:  push hl
        push bc
        ld e,b
        ld d,0
        ld b,d
        ld hl,(p_x)
        add hl,bc
        call tclass
        pop bc
        pop hl
        ret
; come hdy_c per i piedi (H = y nuova): CF = 1 se il tile regge; piani attraversabili e scale solo se i piedi erano sopra
; (spuntoni e lava no: ci cade dentro)
hdy_f:  call hdy_c
        call blocks
        ret c
        cp 2
        jr z,hdy_p
        cp 5
        jr z,hdy_p
        or a
        ret
hdy_p:  ld a,(p_y)
        ld e,a
        ld a,h
        and 0xF0
        cp e
        ccf
        ret
; ---- la lapide: serve un appoggio sotto la cella del centro o, sul ciglio, di uno dei due piedi
hdy_t:  ld a,(sw_on)
        or a
        jr z,hdy_nt
        ld hl,(p_y)
        ld a,l
        and 15
        or h
        jr nz,hdy_nt            ; ancora in aria o fuori dalla finestra
        ld a,l
        cp MAPH*16
        jr nc,hdy_nt
        add a,16
        ld b,a
        ld c,8
        call hdy_g
        jr c,hdy_ok
        ld c,3
        call hdy_g
        jr c,hdy_ok
        ld c,12
        call hdy_g
        jr c,hdy_ok
hdy_nt: ld a,1                  ; niente lapide
        ld (p_dead),a
        ret
hdy_ok: ld b,0
        ld hl,(p_x)
        add hl,bc
        ld a,l
        and 0xF0
        ld l,a
        ld (p_x),hl
        ld a,1
        ld (p_climb),a
        ret
; CF = 1 se il tile a y = B, x = p_x + C regge la lapide
hdy_g:  call hdy_c
        call blocks
        ret c
        cp 2
        jr z,hdy_gy
        cp 5
        jr z,hdy_gy
        or a
        ret
hdy_gy: scf
        ret
; ---- fine
hdy_z:  ld a,(p_tall)
        or a
        jr z,hdy_r
        ld a,(h_life)
        or a
        jr z,hdi_o
hdy_r:  ld hl,(p_y)             ; cella della lapide per play_physics; se la finestra si e' spostata e ne e' uscita, niente
        ld a,h
        or a
        jr nz,hdy_rn
        ld a,l
        cp MAPH*16
        jr nc,hdy_rn
        rrca
        rrca
        rrca
        rrca
        and 15
        ld (bo_row),a
        ld hl,(p_x)
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld a,h
        ld (bo_col),a
        jr hdy_re
hdy_rn: xor a
        ld (p_climb),a
hdy_re: ld hl,(p_oy)
        ld (p_y),hl
        ret
hdi_o:  inc a                   ; game over: l'eroe resta morto (niente rinascita ne' altri colpi) finche' il ciclo di gioco finisce
        ld (p_dead),a
        ld a,AMMO0              ; game over: si torna al menu e punteggi e munizioni ripartono da zero
        ld (bl_ammo),a
        ld a,1
        ld (p_exit),a
        xor a
        ld (h_sc1),a
        ld (h_sc1+1),a
        ld (h_sc1+2),a
        ld (h_sc2),a
        ld (h_sc2+1),a
        ld (h_sc2+2),a
        ld (rl_mask),a          ; anche i reliquiari e le pagine trovati
        ld (wp_has),a           ; e la pistola: si riparte con la sola frusta
        ret

; ------------------------------------------------------------------------- disegno delle fasce (pagina 0, righe 196-211)
; BCD a 3 byte (HL, LSB per primo) -> 6 cifre ASCII + 0 in DE
hud_num:
        inc hl
        inc hl
        ld b,3
hn_l:   ld a,(hl)
        dec hl
        push af
        rrca
        rrca
        rrca
        rrca
        and 15
        add a,'0'
        ld (de),a
        inc de
        pop af
        and 15
        add a,'0'
        ld (de),a
        inc de
        djnz hn_l
        xor a
        ld (de),a
        ret

; riempie con il colore C (due pixel uguali) h_nrow righe del master a partire dalla riga A (pagina 3), tutta la larghezza (HMMV)
hud_fill:
        ld (h_tmp),a
        ld hl,P
        ld b,15
        xor a
hf_z:   ld (hl),a
        inc hl
        djnz hf_z
        ld a,(h_tmp)
        ld (P+6),a              ; DY = riga (pagina 0: le fasce stanno nelle righe 192-207)
        xor a
        ld (P+7),a
        ld a,1
        ld (P+9),a              ; NX = 256
        ld a,(h_nrow)
        ld (P+10),a
        ld a,c
        ld (P+12),a
        ld a,0xC0
        ld (P+14),a
        ld hl,P
        jp vdp_cmd

hud_draw_i:
        xor a                   ; disegno completo: tutte le cifre insieme
        ld (h_one),a
        ld a,0x1F               ; disegno completo: entrambe le fasce, filetti e copia nelle viste
        ld (h_dirty),a
        ld hl,h_sh1             ; le ombre dei numeri: tutto da ridisegnare
        ld de,h_sh1+1
        ld bc,17
        ld (hl),0xFF
        ldir
        ld a,0xFF               ; le fasce cambiano: tutte le viste da ricopiare
        ld (h_lr),a
        ld (h_lr+1),a
        ld (h_lr+2),a
        ld a,16                 ; sfondo nero: 16 righe (le due fasce)
        ld (h_nrow),a
        ld c,0x11
        ld a,196
        call hud_fill
        call vdp_wait
        ld a,1                  ; riga 212 (sotto la fascia alta) del colore dello sfondo: se la ISR cambia R#23 a meta' della prima riga
        ld (h_nrow),a           ; di gioco, la parte sinistra mostra ancora questa riga (prima era marrone: trattino sotto il filetto blu)
        ld c,0
        ld a,212
        call hud_fill
        call vdp_wait
        ld a,1                  ; R#14 = 1: pagina 0, riga >= 128
        di
        out (0x99),a
        ld a,0x8E
        out (0x99),a
        call vei
        ; ---- fascia alta: 1UP 000000 HI 000500 2UP 000000
        ld hl,s_1up
        ld bc,0x0100
        ld d,1
        call hud_str
        call hd_n1
        ld hl,s_hi
        ld bc,0x0C00
        ld d,2
        call hud_str
        call hd_n2
        ld hl,s_2up
        ld bc,0x1600
        ld d,3
        call hud_str
        call hd_n3
        call hd_bot             ; fascia bassa: LIFE cuori AMMO caselle KEY chiave nn
        call hd_filetti
        xor a
        ld (h_dirty),a
        ret

; fascia bassa completa (anche per ripristinarla dopo un avviso)
hd_bot:
        ld hl,s_life
        ld bc,0x0101
        ld d,1
        call hud_str
        call hd_life
        call hd_ammo            ; (cb_c: colore dell'etichetta COP)
        ld hl,(p_cst)
        ld a,h
        or l
        ld hl,(wp_lbl)          ; AMMO / WHIP: l'arma scelta (bullets.asm, segmento 14)
        ld d,1
        jr z,hb_l
        ld hl,(cb_c)            ; travestito: COP, del colore di 1UP o 2UP
        ld d,l
        ld hl,s_cop
hb_l:   ld bc,0x0C01
        call hud_str
        ld hl,s_key
        ld bc,0x1701
        ld d,1
        call hud_str
        ld hl,s_keyi
        ld bc,0x1B01
        ld d,0
        call hud_str
        ld a,0xFF
        ld (h_lr),a             ; ombra invalidata: le cifre della chiave si ridisegnano
        jp hd_keys

; ---- pezzi della fascia (usati dal disegno completo e dall'aggiornamento parziale)
hd_n1:
        ld hl,h_sc1
        ld de,h_sh1
        ld b,5
        jr hd_numd
hd_n2:
        ld hl,h_hi
        ld de,h_sh2
        ld b,15
        jr hd_numd
hd_n3:
        ld hl,h_sc2
        ld de,h_sh3
        ld b,26
; HL = BCD a 3 byte, DE = ombra (6 byte: cio' che e' disegnato), B = colonna: si ridisegnano solo le cifre cambiate
hd_numd:
        push bc
        push de
        ld de,h_buf
        call hud_num
        pop de
        pop bc
        ld hl,h_buf
        ld a,6
        ld (h_tmp),a
hnd_l:  ld a,(de)
        cp (hl)
        jr z,hnd_n
        ld a,(hl)
        ld (de),a
        ld (h_b2),a
        xor a
        ld (h_b2+1),a
        ld a,(h_dirty)
        or 8                    ; fascia alta cambiata
        ld (h_dirty),a
        push hl
        push de
        push bc
        ld hl,h_b2
        ld c,0                  ; fascia alta
        ld d,0                  ; schema bianco
        call hud_str
        pop bc
        pop de
        pop hl
        ld a,(h_one)
        or a
        jr z,hnd_n
        ld (h_more),a           ; aggiornamento parziale: una cifra per fotogramma, le altre al prossimo
        ret
hnd_n:  inc hl
        inc de
        inc b
        ld a,(h_tmp)
        dec a
        ld (h_tmp),a
        jr nz,hnd_l
        ret
hd_life:                        ; cuori nelle 5 caselle (vuote = spazi)
        ld a,(h_life)
        ld de,'`'*256+' '
        ld bc,0x0601
        jr hd_cells
hd_ammo:                        ; munizioni: caselle piene / vuote; con la frusta in mano (etichetta WHIP) il disegno della frusta
        ld hl,(p_cst)           ; travestito: al posto delle munizioni la barra del tempo che resta
        ld a,h
        or l
        jr z,ha_w
        ld hl,h_dirty
        set 4,(hl)
        ld hl,cb_draw
        jp b15s
ha_w:   ld (cb_w),a
        ld hl,(wp_lbl)
        ld de,s_wwhp
        or a
        sbc hl,de
        jr nz,ha_gun
        ld hl,h_dirty
        set 4,(hl)
        ld hl,s_whpic
        ld bc,0x1101
        ld d,0
        jp hud_str
ha_gun: ld a,(bl_ammo)
        ld de,'c'*256+'b'
        ld bc,0x1101
; A = quante caselle piene (su 5), D = glifo pieno, E = vuoto, B/C = colonna/fascia
hd_cells:
        push bc
        ld c,a
        ld hl,h_dirty
        set 4,(hl)
        ld hl,h_buf
        ld b,5
hc_l:   ld a,c
        or a
        ld a,d
        jr nz,hc_f
        ld a,e
hc_f:   ld (hl),a
        inc hl
        ld a,c
        or a
        jr z,hc_k
        dec c
hc_k:   djnz hc_l
        ld (hl),0
        pop bc
        ld hl,h_buf
        ld d,0
        jp hud_str
hd_keys:
        ld a,(p_keys)           ; due cifre decimali
        ld b,0
hk_t:   cp 10
        jr c,hk_u
        sub 10
        inc b
        jr hk_t
hk_u:   ld c,a
        ld a,b
        add a,'0'
        ld (h_buf),a
        ld a,c
        add a,'0'
        ld (h_buf+1),a
        ld hl,h_lr              ; ombra: si ridisegna solo se le cifre sono cambiate
        ld a,(h_buf)
        cp (hl)
        jr nz,hk_d
        inc hl
        ld a,(h_buf+1)
        cp (hl)
        ret z
hk_d:   ld a,(h_buf)
        ld (h_lr),a
        ld a,(h_buf+1)
        ld (h_lr+1),a
        ld hl,h_dirty
        set 4,(hl)              ; fascia bassa cambiata
        xor a
        ld (h_buf+2),a
        ld hl,h_buf
        ld bc,0x1D01
        ld d,0
        call hud_str
        ret

; aggiornamento parziale (h_dirty: bit0 punteggi + chiavi, bit1 vite): ridisegna solo i glifi cambiati, senza riempire le fasce
hud_upd_i:
        ld a,1
        ld (h_one),a
        xor a
        ld (h_more),a
        call vdp_wait
        ld a,1
        di
        out (0x99),a
        ld a,0x8E
        out (0x99),a
        call vei
        ld a,(h_dirty)
        bit 5,a                 ; avviso: la fascia bassa diventa il messaggio
        jr z,hu_nb
        ld hl,(bn_s)
        ld bc,0x0001
        ld d,1
        call hud_str
        ld hl,h_dirty
        res 5,(hl)
        set 4,(hl)
hu_nb:  ld a,(h_dirty)
        bit 6,a                 ; fine dell'avviso: si ripristina la fascia bassa
        jr z,hu_nr
        and 0xBF
        ld (h_dirty),a
        ld a,8                  ; fascia bassa pulita (sfondo nero) e ridisegnata
        ld (h_nrow),a
        ld c,0x11
        ld a,196
        call hud_fill
        call vdp_wait
        call hd_bot
hu_nr:  ld a,(h_dirty)
        bit 0,a
        jr z,hu_l
        call hd_n1
        ld a,(h_more)
        or a
        jr nz,hu_l
        call hd_n2
        ld a,(h_more)
        or a
        jr nz,hu_l
        call hd_n3
        ld a,(h_more)
        or a
        jr nz,hu_l
        call hd_keys_g
hu_l:   ld a,(bn_t)             ; con l'avviso a schermo la fascia bassa non si tocca
        or a
        jr nz,hu_f
        ld a,(h_dirty)
        bit 1,a
        call nz,hd_life
        ld a,(h_dirty)
        bit 2,a
        call nz,hd_ammo
hu_f:   call hd_filetti
        ld a,(h_more)
        or a
        ret z
        ld a,1                  ; restano cifre: il prossimo fotogramma continua
        ld (h_dirty),a
        ret

hd_keys_g:                      ; con l'avviso a schermo la fascia bassa non si tocca (si ridisegna alla fine)
        ld a,(bn_t)
        or a
        ret nz
        jp hd_keys

hd_filetti:                     ; filetti blu solo sulle fasce ridisegnate (bit 3 = alta, bit 4 = bassa); la bassa va copiata nelle viste
        call vdp_wait
        ld a,1
        ld (h_nrow),a
        ld a,(h_dirty)
        bit 3,a
        jr z,hf_nt
        ld a,204+7
        ld c,0xEE
        call hud_fill
hf_nt:  ld a,(h_dirty)
        bit 4,a
        jr z,hf_nb
        ld a,196
        ld c,0xEE
        call hud_fill
        call hud_sync
hf_nb:  xor a
        ld (h_dirty),a
        ret

; HL = stringa, B = colonna (glifi 0-31), C = fascia (0 alta, 1 bassa), D = schema (0 bianco, 1 etichetta, 2 HI, 3 2UP)
hud_str:
        ld a,14                 ; il font dell'HUD sta nel segmento 14 (finestra 8000)
        ld (BANKW),a
        ld a,d
        add a,a
        ld e,a
        ld d,0
        push hl
        ld hl,hs_sch
        add hl,de
        ld a,(hl)
        ld (h_f1),a
        inc hl
        ld a,(hl)
        ld (h_f2),a
        pop hl
        ld a,c
        ld (h_line),a
        ld a,b
        ld (h_col),a
hs_l:   ld a,(hl)
        or a
        jr z,hs_e
        inc hl
        push hl
        call hud_glyph
        ld hl,h_col
        inc (hl)
        pop hl
        jr hs_l
hs_e:   ld a,SCCMAP
        ld (BANKW),a
        ret

; schemi: riempimento righe 0-3, riempimento righe 4-7
hs_sch: db 15,15,  11,7,  9,12,  14,13

; A = codice ASCII -> glifo 8x8 alla colonna h_col della fascia h_line
hud_glyph:
        sub 32
        ld e,a
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl               ; * 32
        ld bc,hudfont
        add hl,bc
        ld a,e
        cp 64
        ld a,0
        jr nc,hg_n
        inc a                   ; lettere: si ricolora l'indice 15
hg_n:   ld (h_rm),a
        ld a,(h_col)            ; indirizzo di riga: 0x1800 + fascia*0x400 + colonna*4
        add a,a
        add a,a
        ld e,a
        ld a,(h_line)
        or a
        ld a,0x26               ; fascia alta: righe 204-211; bassa: righe 196-203
        jr z,hg_a
        ld a,0x22
hg_a:   ld d,a
        ld (h_ad),de
        ld a,8
        ld (h_rows),a
hg_r:   ld a,(h_rows)
        cp 5
        ld a,(h_f1)
        jr nc,hg_f
        ld a,(h_f2)
hg_f:   ld (h_fill),a
        ld de,(h_ad)
        ld a,e
        di
        out (0x99),a
        ld a,d
        or 0x40
        out (0x99),a
        call vei
        ld b,4
hg_b:   ld a,(hl)
        inc hl
        ld c,a
        ld a,(h_rm)
        or a
        jr z,hg_o
        ld a,c
        rrca
        rrca
        rrca
        rrca
        and 15
        cp 15
        jr nz,hg_hi
        ld a,(h_fill)
hg_hi:  add a,a
        add a,a
        add a,a
        add a,a
        ld d,a
        ld a,c
        and 15
        cp 15
        jr nz,hg_lo
        ld a,(h_fill)
hg_lo:  or d
        ld c,a
hg_o:   ld a,c
        out (0x98),a
        djnz hg_b
        ld de,(h_ad)
        ld a,e
        add a,128
        ld e,a
        jr nc,hg_nc
        inc d
hg_nc:  ld (h_ad),de
        push hl
        ld hl,h_rows
        dec (hl)
        pop hl
        jp nz,hg_r
        ret

s_1up:  db "1UP",0
s_2up:  db "2UP",0
s_hi:   db "HI",0
s_life: db "LIFE",0
s_key:  db "KEY",0
s_cop:  db "COP",0
s_keyi: db "a",0
s_whpic: db "#$%&@",0           ; i 5 glifi del disegno della frusta (tools/gen_hudfont.py, WHIP_HUD)


; copia la fascia bassa (256x8: pagina 0 righe 196-203) nelle pagine 1 e 2: l'HUD basso si vede nella pagina mostrata, senza cambiare pagina a meta' schermo
hud_sync:
        ld a,1
hs_pg:  ld (h_pg),a
        ld hl,P
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),196             ; SY = 196 (pagina 0)
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0               ; DX = 0
        inc hl
        ld (hl),0
        inc hl
        ld (hl),196             ; DY = 196 della pagina h_pg
        inc hl
        ld a,(h_pg)
        ld (hl),a
        inc hl
        ld (hl),0               ; NX = 256
        inc hl
        ld (hl),1
        inc hl
        ld (hl),8               ; NY = 8
        inc hl
        ld (hl),0
        inc hl
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),0xD0            ; HMMM
        ld hl,P
        call vdp_cmd
        ld a,(h_pg)
        inc a
        cp 3
        jr c,hs_pg
        ret

; ogni fotogramma (da sw_update_i): ridisegna se serve e sincronizza le viste
hud_frame_i:
        IFDEF DBGIN
        ld hl,dbg_in
        call b14c
        ENDIF
        ld a,(p_win)            ; il tempo corre fino alla vittoria
        or a
        jr nz,hf_n
        ld hl,(r_t)
        inc hl
        ld a,h
        or l
        jr z,hf_n               ; (satura a 65535)
        ld (r_t),hl
hf_n:   ld a,(p_tall)
        or a
        ret z
        ld a,(bn_t)
        or a
        jr z,hf_d
        dec a
        ld (bn_t),a
        jr nz,hf_d
        ld hl,h_dirty           ; scaduto: ripristino della fascia bassa
        set 6,(hl)
hf_d:   ld a,(h_dirty)
        or a
        ret z
        jp hud_upd_i

; da sw_fill_i: disegno completo e sincronizzazione
hud_fill_all_i:
        ld a,(p_tall)
        or a
        ret z
        jp hud_draw_i

; ------------------------------------------------------------------------- classifica (modulo netscore.asm, segmento 15)
; Ingresso da pagina 1 (swspr.asm: lb_call): A = indice del livello della campagna, bit 7 = solo classifica.
; Il modulo (circa 1 KB) si copia in REC, che dopo la partita e' libero (il livello e' gia' stato decodificato).
; La copia la fa un frammento in RAM: il codice del segmento 3 non puo' cambiare la finestra A000 sotto i propri piedi.
lb_i:   rlca                    ; bit 7 = solo classifica (altrimenti: risultato, solo se si ha vinto)
        and 1
        jr nz,lb_go
        ld a,(p_win)
        or a
        ret z
        ld a,3                  ; prima l'invio al server (il tempo certificato non deve comprendere il riepilogo)
        call lb_go
        ld hl,sum_main          ; riepilogo di fine livello (summary.asm)
        call b14c
        xor a                   ; poi il risultato: il modulo e' ancora in REC con l'esito dell'invio, non va ricaricato
        ld (lb_act),a
        jp REC
lb_go:  ld (lb_act),a           ; 1 classifica, 2 ticket di avvio, 3 invio della corsa
        ld hl,(lb_sid)
        ld a,h
        or l
        jr nz,lb_k
        ld a,(cp_sel)
        ld l,a
        ld h,0x80
lb_k:   ld (lb_lvl),hl
        ld hl,lb_stub_rom
        ld de,lb_stub
        ld bc,lb_stub_end-lb_stub_rom
        ldir
        call lb_stub
        jp REC
lb_stub_rom:                    ; codice senza riferimenti a etichette: funziona dalla copia in lb_stub
        ld a,NETSEG
        ld (0xB000),a
        ld hl,0xA000
        ld de,REC
        ld bc,NETSC_LEN
        ldir
        ld a,3
        ld (0xB000),a
        ret
lb_stub_end:
