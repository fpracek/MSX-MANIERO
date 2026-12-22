; ai.asm - IA estese dei nemici (ALLINEAMENTO 6.2 / 6.3). Incluso da bullets.asm: coda del segmento 14 (finestra 8000).
; gob_update (enemy.asm) lo chiama per tutte le IA tranne la pattuglia (0) attraverso ai_i (swai.asm, segmento 3) e b14c; qui IX = entita' (ENT), IY = sue
; proprieta' (ENP). L'esito va in ai_r: 0 = il goblin cammina come pattuglia (con la direzione scelta qui), 1 = resta fermo (solo gravita'),
; 2 = nessuna gravita' (il nemico si muove da se', sulle scale).
;   4 SENTRY   sentinella: sta ferma e guarda l'eroe; quando lo vede (stessa fila, entro il rilevamento) da' l'allarme: suona (SFX_ALARM) e tutti i
;              nemici che pattugliano o dormono diventano inseguitori con raggio 15 tile (una volta sola)
;   5 CLIMBER  percorso fisso: pattuglia, a una scala la sale (si ferma coi piedi sulla cima, come l'eroe), pattuglia sul piano di sopra e,
;              ripassando sopra la cima della scala, la scende; poi riprende sul piano di sotto. A meta' scala sceglie su/giu' a caso.
;              Stato in ix+7 (1 su, 2 giu'), pausa dopo la scala: stato 3, contatore in ix+6. La cima di una scala regge i nemici (enemy.asm)
;   6 LEADER   si comporta come l'inseguitore (ax_chs: allerta, velocita' doppia); i seguaci vanno con lui
;   7 FOLLOWER segue il primo LEADER vivo (si ferma a meno di 24 px), a velocita' doppia se il capo e' in allerta; capo fuori dalla finestra
;              (livelli alti): pattuglia; tutti i capi abbattuti: diventa inseguitore
; Dal segmento 14 non si chiamano routine che cambiano BANKW: il suono dell'allarme resta in bl_snd.

ai_x:
        xor a
        ld (ai_r),a
        ld a,(iy+0)
        cp 5
        jp z,ax_clm
        cp 6
        jp z,ax_chs             ; capo = inseguitore
        cp 7
        jp z,ax_fol
        cp 1
        jr z,ax_slp
        cp 3
        jp z,ax_cow
        cp 2
        jp z,ax_chs
        cp 4
        ret nz                  ; valore ignoto: pattuglia
; ---- sentinella
        call ax_see
        ld a,1
        ld (ai_r),a             ; sempre ferma
        ret nc
        ld (ix+4),b             ; guarda l'eroe
        ld a,(iy+7)
        cp 0xFF
        ret z                   ; allarme gia' dato
        ld (iy+7),0xFF
        ld a,SFX_ALARM+1
        ld (bl_snd),a
        ld hl,ENP
        ld de,ENT
        ld b,E_MAX
ax_w:   ld a,(de)
        or a
        jr z,ax_wn
        ld a,(hl)
        cp 2
        jr nc,ax_wn             ; solo pattuglia (0) e dormiglione (1)
        ld (hl),2
        inc hl
        inc hl
        inc hl
        inc hl
        ld (hl),240             ; rilevamento 15 tile
        inc hl
        inc hl
        inc hl
        ld (hl),GC_WAIT         ; gia' in allerta
        ld a,l
        sub 7
        ld l,a
ax_wn:  ld a,l
        add a,8
        ld l,a
        ld a,e
        add a,8
        ld e,a
        djnz ax_w
        ret

; ---- dormiglione: attacca solo se vede l'eroe (entro il rilevamento e sulla stessa fila, come la sentinella); altrimenti fermo.
; Lontano da casa, dopo GS_WAIT (IY+7, contato ogni 2 fotogrammi: ~5 s) torna alla posizione di partenza e li' si riaddormenta.
; Il limite del tragitto lo fa rispettare ax_go.
ax_slp: call ax_see
        jr nc,axz_far
        ld (iy+7),GS_WAIT
        ld (ix+4),b             ; verso l'eroe
        jp ax_go
axz_far:ld a,1
        ld (ai_r),a             ; fermo (solo gravita')
        call ax_hd
        ld a,h
        or l
        ret z                   ; a casa: dorme
        ld a,(iy+7)
        or a
        jr z,axz_ret
        ld a,(p_tick)           ; in attesa
        and 1
        ret nz
        dec (iy+7)
        ret
axz_ret:call ax_hd               ; si torna a casa: a sinistra se e' a destra della partenza
        ld b,1
        bit 7,h
        jr z,axz_p
        call neg_hl
        ld b,0
axz_p:  ld a,h
        or a
        jr nz,axz_go
        ld a,l
        cp 3
        jr nc,axz_go
        ld a,(iy+5)             ; ormai a casa (velocita' 3 fa passi da 2 px): ci si mette esattamente
        ld (ix+1),a
        ld a,(iy+6)
        ld (ix+2),a
        ld (iy+7),0             ; pauroso: riprende la pattuglia
        ret
axz_go: ld (ix+4),b             ; cammina verso casa, poi ax_go
; un movimento nella direzione gia' scelta, alla velocita' del nemico: davanti a muri, bordi e al limite del tragitto si ferma SENZA girarsi
; (gb_step e la pattuglia invece girano il nemico: con l'IA che lo rigira subito, verso e posa cambierebbero a ogni fotogramma)
ax_go:  ld a,1
        ld (ai_r),a             ; al resto pensa solo la gravita'
        ld a,(iy+1)
        cp 1
        jr nz,axg_1
        ld a,(p_tick)           ; velocita' 1: un passo ogni 2 fotogrammi
        rrca
        ret c
axg_1:  call axg_s
        ld a,(iy+1)
        cp 3
        ret nz                  ; velocita' 3: due passi
axg_s:  ld l,(ix+1)
        ld h,(ix+2)
        push hl
        ld a,(ix+4)
        push af
        call gb_step
        pop af
        ld (ix+4),a
        pop hl
        ld a,(iy+2)
        or a
        ret z                   ; raggio illimitato
        push hl
        call gb_out
        pop hl
        ret nc
        ld a,c                  ; oltre il limite: si annulla il passo, a meno che non stia rientrando
        xor (ix+4)
        rrca
        ret c
        ld (ix+1),l
        ld (ix+2),h
        ret

; HL = x - partenza
ax_hd:  ld l,(ix+1)
        ld h,(ix+2)
        ld e,(iy+5)
        ld d,(iy+6)
        or a
        sbc hl,de
        ret

; ---- pauroso: pattuglia finche' l'eroe non si avvicina (distanza orizzontale entro il rilevamento, verticale sotto GC_DY); allora fugge dalla
; parte opposta fino al limite del tragitto (o a un muro / bordo). Li' e' alle strette: per ~2 s ignora la paura e va verso l'eroe, poi, se e'
; ancora vicino, torna a fuggire. Quando l'eroe e' fuori portata aspetta ~5 s, torna alla partenza e riprende la pattuglia.
; Stato in IY+7: pari = pattuglia (i valori iniziali di ep_spawn sono pari), dispari > GC_WAIT = carica, altri dispari > 1 = attesa,
; 1 = ritorno. La carica scende da GC_CHG a GC_WAIT, cioe' finisce da se' in fuga o attesa
GC_DY   equ 48
ax_cow: call ep_near            ; C = 1 se l'eroe e' vicino, B = 1 se e' a sinistra, HL = |dx|
        ld a,(iy+7)
        rrca
        jr nc,axw_n             ; pattuglia
        rlca
        cp GC_WAIT+1
        jr c,axw_n
        ld a,h                  ; carica: verso l'eroe, ma se ce l'ha addosso (salta sopra) tiene il verso, senza tremolare
        or a
        jr nz,axw_t
        ld a,l
        cp 8
        jr c,axw_c
axw_t:  ld (ix+4),b
axw_c:  call axw_dc
        jp ax_go
axw_n:  ld a,c
        or a
        jr z,axw_far
        call ax_dy
        cp GC_DY
        jr nc,axw_far
        ld (iy+7),GC_WAIT
        ld a,b                  ; B = 1: eroe a sinistra -> si fugge a destra
        xor 1
        ld (ix+4),a
        ld a,(ix+1)
        push af
        call ax_go
        pop af
        cp (ix+1)
        ret nz                  ; si e' mosso: continua a fuggire
        ld a,(iy+1)
        dec a
        jr nz,axw_k
        ld a,(p_tick)           ; velocita' 1: nei fotogrammi dispari sta fermo comunque
        rrca
        ret c
axw_k:  ld (iy+7),GC_CHG        ; alle strette: si carica l'eroe
        ret
axw_far:bit 0,(iy+7)
        ret z                   ; ai_r = 0: pattuglia
        ld a,1
        ld (ai_r),a             ; fermo (solo gravita')
        ld a,(iy+7)
        dec a
        jp z,axz_ret
axw_dc: ld a,(p_tick)           ; conto alla rovescia: -2 ogni 4 fotogrammi
        and 3
        ret nz
        dec (iy+7)
        dec (iy+7)
        ret

; ---- inseguitore: pattuglia finche' non avvista l'eroe (entro il rilevamento e sulla stessa fila: non attraverso il pavimento, per
; esempio mentre sale una scala); allora entra in allerta e cammina a velocita' doppia, sempre entro il tragitto e SENZA MAI FERMARSI: se vede l'eroe gli va incontro, se non lo vede prosegue
; lungo il tragitto (agli estremi si gira). L'allerta finisce dopo ~5 s di fila senza vedere l'eroe: torna la pattuglia normale.
; Stato in IY+7: pari = pattuglia; dispari = allerta: fino a GC_WAIT conto alla rovescia (ricaricato finche' l'eroe si vede), oltre GC_WAIT
; "tira dritto": eroe visibile ma non raggiungibile (oltre il limite o un muro, o proprio sopra), per un po' non ci si gira verso di lui
GC_BNC  equ GC_WAIT+30          ; dopo un estremo: ~1 s
GC_PAS  equ GC_WAIT+14          ; passando sotto / sopra l'eroe: ~0,5 s
ax_chs: call ep_near            ; C = 1 se l'eroe e' vicino, B = 1 se e' a sinistra, HL = |dx|
        ld a,c
        or a
        jr z,axh_no
        push hl
        call ax_dy
        pop hl
        cp 20                   ; stessa fila, come ax_see; un salto lo nasconde un attimo, ma l'allerta resta
        jr nc,axh_no
        ld a,(iy+7)             ; eroe visibile
        rrca
        jr nc,axh_st
        rlca
        cp GC_WAIT+1
        jr c,axh_st
        ld a,(ix+4)             ; tira dritto, a meno che l'eroe non sia gia' da quella parte
        cp b
        jr z,axh_st
        call axw_dc
        jr axh_w
axh_st: ld a,h
        or a
        jr nz,axh_1
        ld a,l
        cp 8
        jr nc,axh_1
        ld (iy+7),GC_PAS        ; proprio sopra o sotto: prosegue
        jr axh_w
axh_1:  ld (iy+7),GC_WAIT
        ld (ix+4),b             ; verso l'eroe
        jr axh_w
axh_no: bit 0,(iy+7)
        ret z                   ; ai_r = 0: pattuglia
        call axw_dc
        ld c,0                  ; non visibile
        ld a,(iy+7)
        dec a
        jr nz,axh_w
        ld (iy+7),a             ; allerta finita (0): pattuglia
        ret
axh_w:  ld a,1                  ; cammina a velocita' doppia: 1, 2 o 4 px a fotogramma (pattuglia: 1/2, 1, 2)
        ld (ai_r),a             ; al resto pensa solo la gravita'
        push bc
        ld a,(ix+1)
        push af
        call ax_run
        pop af
        pop bc
        cp (ix+1)
        ret nz
        ld a,(ix+4)             ; non si e' mosso: e' a un estremo (limite, muro, bordo) e si gira
        xor 1
        ld (ix+4),a
        bit 0,c
        ret z
        ld (iy+7),GC_BNC        ; l'eroe si vede ma di la' non si passa
        ret

; passi di un fotogramma a velocita' doppia, nella direzione gia' scelta (ax_go: velocita' normale)
ax_run: ld a,(iy+1)
        ld b,4
        cp 3
        jr z,axh_l
        ld b,2
        cp 2
        jr z,axh_l
        ld b,1
axh_l:  push bc
        call axg_s
        pop bc
        djnz axh_l
        ret

; ---- seguace
ax_fol: ld hl,ENP
        ld de,ENT
        ld b,E_MAX
axf_l:  ld a,(de)
        or a
        jr z,axf_n
        ld a,(hl)
        cp 6
        jr z,axf_f
axf_n:  ld a,l
        add a,8
        ld l,a
        ld a,e
        add a,8
        ld e,a
        djnz axf_l
; nessun capo in ENT: nei livelli alti puo' essere solo fuori dalla finestra (parcheggiato o da far comparire)
        ld a,(p_tall)
        or a
        jr z,axf_d
        ld a,(ept_n)            ; capi del livello (record EPT) contro capi abbattuti (tpk_ld, tpark.asm)
        or a
        jr z,axf_d
        ld b,a
        ld c,0
        ld hl,EPT+2
        ld de,EP_LEN
axf_c:  ld a,(hl)
        cp 6
        jr nz,axf_c1
        inc c
axf_c1: add hl,de
        djnz axf_c
        ld a,(tpk_ld)
        cp c
        ret c                   ; un capo e' ancora vivo: intanto pattuglia (ai_r = 0)
axf_d:  ld (iy+0),2             ; capi tutti abbattuti: diventa inseguitore
        ret
axf_f:  ld a,l                  ; HL = ENP del capo: +7 dispari = in allerta
        add a,7
        ld l,a
        ld a,(hl)
        and 1
        ld c,a
        inc de                  ; x del capo
        ld a,(de)
        ld l,a
        inc de
        ld a,(de)
        ld h,a
        ld e,(ix+1)
        ld d,(ix+2)
        or a
        sbc hl,de               ; capo - io
        ld b,0
        bit 7,h
        jr z,axf_p
        call neg_hl
        ld b,1
axf_p:  ld a,h
        or a
        jr nz,axf_m
        ld a,l
        cp 24
        jr c,axf_s
axf_m:  ld (ix+4),b             ; verso il capo, senza girarsi ai limiti
        bit 0,c
        jp z,ax_go
        ld a,1
        ld (ai_r),a
        jp ax_run               ; capo in allerta: velocita' doppia
axf_s:  ld a,1                  ; vicino al capo: fermo
        ld (ai_r),a
        ret

; ---- scalatore
ax_clm: ld a,(ix+7)
        cp 1
        jp z,axc_up
        cp 2
        jp z,axc_dn
        cp 3
        jr nz,axc_go
        dec (ix+6)              ; pausa dopo una scala (stato 3, contatore in ix+6)
        ret nz
        ld (ix+7),0
        ret
axc_go: ld bc,0x0808            ; punto centrale: gia' su una scala?
        call ax_p
        cp 5
        jr z,axc_in
        ld bc,0x0810            ; sopra la cima di una scala (appoggiato su di essa): si scende
        call ax_p
        cp 5
        jr nz,axc_ah
        ld a,2
        jr axc_st
axc_ah: ld b,24                 ; una scala subito davanti (nel verso di marcia): ci si avvicina di 1 px
        bit 0,(ix+4)
        jr z,axc_s
        ld b,-8
axc_s:  ld c,8
        call ax_p
        cp 5
        ret nz                  ; niente scala: pattuglia normale
        ld e,(ix+1)
        ld d,(ix+2)
        bit 0,(ix+4)
        jr nz,axc_l
        inc de
        jr axc_m
axc_l:  dec de
axc_m:  ld (ix+1),e
        ld (ix+2),d
        jr axc_ok
axc_in: ld bc,0x08F8            ; sopra la testa c'e' ancora scala?
        call ax_p
        sub 5
        ld d,a                  ; D = 0: si puo' salire
        ld bc,0x0818            ; sotto i piedi?
        call ax_p
        sub 5                   ; A = 0: si puo' scendere
        ld e,a
        ld a,d
        or a
        jr nz,axc_d1
        ld a,e
        or a
        jr nz,axc_u1
        ld a,(p_tick)           ; a meta' scala: su o giu' a seconda del momento
        and 2
        jr nz,axc_d
axc_u1: ld a,1
        jr axc_st
axc_d1: ld a,e
        or a
        jr nz,axc_no
axc_d:  ld a,2
axc_st: ld (ix+7),a
axc_ok: ld a,2
        ld (ai_r),a
        ret
axc_no: ld (ix+7),3             ; scala di una sola casella: si ignora per un po'
        ld (ix+6),60
        ret
axc_up: ld bc,0x0807            ; appena sopra il centro
        call ax_p
        cp 5
        jr nz,axc_top
        dec (ix+3)
        jr axc_ok
axc_top:ld a,(ix+3)             ; in cima: i piedi sulla cima della scala (la scala arriva al piano, come per l'eroe)
        add a,7
        and 0xF0
        ld (ix+3),a
        jr axc_end
axc_dn: ld bc,0x0810            ; sotto i piedi
        call ax_p
        cp 5
        jr nz,axc_end
        inc (ix+3)
        jr axc_ok
axc_end:
        ld (ix+7),3             ; fine della scala: pausa e gravita'
        ld (ix+6),90
        ld a,1
        ld (ai_r),a
        ret

; classe del tile al punto (x + B, y + C) del nemico IX; B e C con segno -> A = classe (tclass)
ax_p:   ld a,b
        ld e,a
        add a,a
        sbc a,a
        ld d,a
        ld l,(ix+1)
        ld h,(ix+2)
        add hl,de
        push hl
        ld a,c
        ld e,a
        add a,a
        sbc a,a
        ld d,a
        ld l,(ix+3)
        ld h,0
        add hl,de
        ex de,hl
        pop hl
        jp tclass

; CF = 1 se l'eroe e' visibile dalla sentinella IX: entro il rilevamento in orizzontale e a meno di 20 px in verticale; B = 1 se a sinistra
ax_see: call ep_near
        ld a,c
        or a
        ret z
        call ax_dy
        cp 20
        ret

; A = |y eroe - y nemico| (al massimo 255); conserva B
ax_dy:  ld hl,(p_y)
        ld e,(ix+3)
        ld d,0
        or a
        sbc hl,de
        bit 7,h
        jr z,axs_p
        call neg_hl
axs_p:  ld a,h
        or a
        ld a,l
        ret z
        ld a,255
        ret

; ept_prune (props.asm): toglie i record EPT senza nemico sulla mappa. Spostata qui da swai.asm (segmento 3 pieno).
        IFNDEF DBGIN
epp_x:
        xor a
        ld (ept_i),a
epp_l:  ld a,(ept_i)
        ld hl,ept_n
        cp (hl)
        ret nc
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,EPT
        add hl,de
        push hl
        inc hl
        inc hl
        ld a,(hl)
        dec hl
        dec hl
        cp EP_BONUS             ; il record della moneta bonus non ha un nemico: si tiene
        jr z,epp_k
        ld b,(hl)
        inc hl
        ld h,(hl)               ; riga
        ld l,0
        srl h
        rr l                    ; riga * 128
        ld e,b
        ld d,0
        add hl,de
        ld de,MAP
        add hl,de
        ld a,(hl)
        cp T_GOBLIN
        jr z,epp_k
        cp T_BAT
        jr z,epp_k
        pop de                  ; da togliere: ci si copia sopra l'ultimo record
        ld hl,ept_n
        dec (hl)
        ld a,(hl)
        add a,a
        add a,a
        add a,a
        ld l,a
        ld h,EPT>>8
        ld bc,EP_LEN
        ldir
        jr epp_l
epp_k:  pop hl
        ld hl,ept_i
        inc (hl)
        jr epp_l

        ENDIF

        IFDEF DBGIN
; ---- DIAGNOSTICA (solo con -DDBGIN): a ogni cambio degli ingressi mostra nella fascia bassa "Kxx Jyy"
; K = riga 8 della tastiera (bit0 spazio, 4 sinistra, 5 su, 6 giu', 7 destra; premuto = 1), J = joystick 1 (bit0 su, 1 giu', 2 sinistra, 3 destra, 4 A, 5 B)
dbg_l   equ 0xE3FA              ; 2 byte: ultimo K, J
dbg_in:
        ld a,8
        call readrow
        cpl
        and 0xF1
        ld c,a
        ld a,15
        out (0xA0),a
        in a,(0xA2)
        and 0xBF
        out (0xA1),a
        ld a,14
        out (0xA0),a
        in a,(0xA2)
        cpl
        and 0x3F
        ld e,a
        ld hl,(dbg_l)
        ld a,l
        cp c
        jr nz,dbg_ch
        ld a,h
        cp e
        ret z
dbg_ch: ld l,c
        ld h,e
        ld (dbg_l),hl
        ld hl,h_buf
        ld (hl),'K'
        inc hl
        ld a,c
        call dbg_hx
        ld (hl),' '
        inc hl
        ld (hl),'J'
        inc hl
        ld a,e
        call dbg_hx
        ld (hl),0
        ld hl,h_buf
        ld (bn_s),hl
        ld a,60
        ld (bn_t),a
        ld hl,h_dirty
        set 5,(hl)
        ret
dbg_hx: push af
        rrca
        rrca
        rrca
        rrca
        call dbg_nb
        pop af
dbg_nb: and 15
        add a,'0'
        cp '9'+1
        jr c,dbg_ok
        add a,7
dbg_ok: ld (hl),a
        inc hl
        ret
        ENDIF
