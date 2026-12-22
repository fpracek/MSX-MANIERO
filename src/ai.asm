; ai.asm - IA estese dei nemici (ALLINEAMENTO 6.2 / 6.3). Incluso da bullets.asm: coda del segmento 14 (finestra 8000).
; gob_update (enemy.asm) lo chiama per il dormiglione (1) e i comportamenti >= 4 attraverso ai_i (swai.asm, segmento 3) e b14c; qui IX = entita' (ENT), IY = sue
; proprieta' (ENP). L'esito va in ai_r: 0 = il goblin cammina come pattuglia (con la direzione scelta qui), 1 = resta fermo (solo gravita'),
; 2 = nessuna gravita' (il nemico si muove da se', sulle scale).
;   4 SENTRY   sentinella: sta ferma e guarda l'eroe; quando lo vede (stessa fila, entro il rilevamento) da' l'allarme: suona (SFX_ALARM) e tutti i
;              nemici che pattugliano o dormono diventano inseguitori con raggio 15 tile (una volta sola)
;   5 CLIMBER  percorso fisso: pattuglia, a una scala la sale (si ferma coi piedi sulla cima, come l'eroe), pattuglia sul piano di sopra e,
;              ripassando sopra la cima della scala, la scende; poi riprende sul piano di sotto. A meta' scala sceglie su/giu' a caso.
;              Stato in ix+7 (1 su, 2 giu'), pausa dopo la scala: stato 3, contatore in ix+6. La cima di una scala regge i nemici (enemy.asm)
;   6 LEADER   come l'inseguitore: segue l'eroe se e' entro il rilevamento, altrimenti pattuglia
;   7 FOLLOWER segue il primo LEADER vivo (si ferma a meno di 24 px); senza capo diventa inseguitore
; Dal segmento 14 non si chiamano routine che cambiano BANKW: il suono dell'allarme resta in bl_snd.

ai_x:
        xor a
        ld (ai_r),a
        ld a,(iy+0)
        cp 5
        jp z,ax_clm
        cp 6
        jp z,ax_lead
        cp 7
        jp z,ax_fol
        cp 1
        jr z,ax_slp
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
        dec hl
        dec hl
        dec hl
        dec hl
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
; Che non oltrepassi il limite del raggio lo garantisce gob_update (enemy.asm).
ax_slp: call ax_see
        jr nc,axz_far
        ld (iy+7),GS_WAIT
        ld (ix+4),b             ; verso l'eroe; ai_r = 0: cammina
        ret
axz_far:ld a,1
        ld (ai_r),a             ; fermo (solo gravita')
        ld l,(ix+1)             ; HL = x - partenza
        ld h,(ix+2)
        ld e,(iy+5)
        ld d,(iy+6)
        or a
        sbc hl,de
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
axz_ret:ld b,1                  ; si torna a casa: a sinistra se e' a destra della partenza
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
        ret
axz_go: ld (ix+4),b
        xor a
        ld (ai_r),a             ; cammina verso casa
        ret

; ---- capo
ax_lead:
        call ep_near            ; C = 1 se l'eroe e' entro il rilevamento, B = 1 se e' a sinistra
        ld a,c
        or a
        ret z
        ld (ix+4),b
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
        ld (iy+0),2             ; nessun capo: diventa inseguitore
        ret
axf_f:  inc de                  ; x del capo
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
axf_m:  ld (ix+4),b
        ret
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
        ld hl,(p_y)
        ld e,(ix+3)
        ld d,0
        or a
        sbc hl,de
        bit 7,h
        jr z,axs_p
        call neg_hl
axs_p:  ld a,h
        or a
        jr nz,axs_n
        ld a,l
        cp 20
        ret
axs_n:  or a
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
