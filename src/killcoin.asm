; killcoin.asm - moneta lasciata da un nemico abbattuto (segmento 15, dopo tpark.asm; cn_tick si chiama con b15c da bm_tick).
; Il nemico ucciso (balzo o proiettile: tpk_kill) diventa una voce ENT di tipo E_COIN nello stesso posto: prima muore, poi la moneta salta in alto, ricade, rimbalza
; sul terreno e resta li' finche' un eroe la tocca (+10 punti, vale per la munizione ogni 5 monete: cn_get in bullets.asm) o scade.
; Usa l'oggetto software del nemico (SWO 0-7), quindi non costa disegni in piu'. Non e' una moneta-tile: bm_left / bm_tot non cambiano.
; Se esce dalla finestra dei livelli alti sparisce (tpk_park), per non togliere posti ai nemici parcheggiati.
; Codice autonomo: niente chiamate ad altri segmenti ne' a BANKW.
;   ENT: 0 tipo, 1-2 x, 3 y, 7 tempo residuo (un'unita' ogni 2 fotogrammi)
;   ENP: 0 = 0xFF (l'IA di capi e sentinelle la ignora), 1-2 velocita' y (8.8 con segno), 3 frazione di y
E_COIN  equ 3
;   Prima della moneta c'e' l'animazione della morte (ENP+4 = fotogrammi che mancano, ENP+5 = sprite): nemico schiacciato, che se era in
;   aria intanto cade, poi nuvola, sbuffo e schegge. In questa fase non fa male, non si colpisce e non si raccoglie. Livelli piatti: alla
;   fine sparisce (niente moneta).
CN_DIE  equ 28                  ; durata dell'animazione: 11 fotogrammi schiacciato, 5 + 5 + 6 per le tre pose della nuvola
CN_PUF  equ 16                  ; da qui in giu': nuvola
CN_TIME equ 255                 ; durata: 510 fotogrammi
CN_WAIT equ 12                  ; unita' iniziali in cui non si raccoglie (chi salta sul nemico la prenderebbe senza vederla)
CN_BLNK equ 48                  ; ultime unita': lampeggia
CN_VY   equ -0x300              ; salto iniziale: ~22 px
CN_G    equ 0x30
cn_g    equ tpk_k               ; raccolta in questo fotogramma: 0 no, 1 / 2 = giocatore

; HL = nemico (ENT) appena abbattuto: diventa una moneta
cn_new: push hl
        ld c,(hl)               ; sprite: quello delle proprieta' (ENT+5) o, se 0, quello del tipo
        ld de,5
        add hl,de
        ld a,(hl)
        or a
        jr nz,cn_n1
        ld a,c
cn_n1:  dec a
        ld c,a
        pop hl
        ld (hl),E_COIN
        ld de,7
        add hl,de
        ld (hl),CN_TIME
        ld de,ENP-ENT-7
        add hl,de
        ld (hl),0xFF
        inc hl
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),CN_DIE
        inc hl
        ld (hl),c
        ret

; ogni fotogramma, dopo sw_objs (di cui corregge le voci SWO). CF = 1: una moneta raccolta dal giocatore cn_g
cn_tick:
        xor a
        ld (cn_g),a
        ld ix,ENT
        ld hl,SWO
        ld b,E_MAX
cn_l:   push bc
        push hl
        ld a,(ix+0)
        cp E_COIN
        call z,cn_one
        pop hl
        ld de,4
        add hl,de
        ld e,8
        add ix,de
        pop bc
        djnz cn_l
        ld a,(cn_g)
        or a
        ret z
        scf
        ret

; IX = moneta, HL = sua voce SWO
cn_one: push hl
        push ix
        pop hl
        ld de,ENP-ENT
        add hl,de
        push hl
        pop iy
        ld a,(iy+4)
        or a
        jr z,cn_cn
        dec (iy+4)              ; sta morendo
        jr z,cn_dz
        cp CN_PUF+2
        jr nc,cn_mv             ; schiacciato: solo la gravita'
        jp cn_drw
cn_dz:  ld a,(p_tall)
        or a
        jp z,cn_del
        ld (iy+1),CN_VY & 255   ; finita: salta fuori la moneta
        ld (iy+2),(CN_VY >> 8) & 255
        ld (iy+3),0
cn_cn:  ld a,(p_tick)
        rrca
        jr c,cn_mv
        dec (ix+7)
        jp z,cn_del             ; scaduta
cn_mv:  ld l,(iy+1)             ; gravita', con velocita' di caduta limitata a 4 px
        ld h,(iy+2)
        ld de,CN_G
        add hl,de
        bit 7,h
        jr nz,cn_v
        ld a,h
        cp 4
        jr c,cn_v
        ld hl,0x0400
cn_v:   ld (iy+1),l
        ld (iy+2),h
        ld e,(iy+3)
        ld d,(ix+3)
        bit 7,h
        jr z,cn_dn
; ---- sale: si ferma contro i soffitti e in cima alla finestra
        add hl,de
        jr c,cn_u1
        ld hl,0
cn_u1:  ld b,h
        ld c,l
        ld a,b
        call cn_cls
        call blocks
        jr c,cn_v0              ; soffitto: ricade
        jr cn_set
; ---- scende
cn_dn:  add hl,de
        ld b,h
        ld c,l
        ld a,b
        add a,16
        call cn_cls
        call blocks
        jr c,cn_lnd
        cp 0xFF                 ; sotto la finestra non si sa cosa c'e': resta ferma (come gb_grav)
        jr z,cn_v0
        cp 2                    ; piano attraversabile o cima di scala: regge solo se i piedi erano sopra
        jr z,cn_pl
        cp 5
        jr nz,cn_set
cn_pl:  ld a,b
        and 0xF0
        cp (ix+3)
        jr c,cn_set
cn_lnd: ld a,b                  ; appoggiata: y allineata al tile e rimbalzo a meta' velocita', se era abbastanza veloce
        and 0xF0
        ld b,a
        ld c,0
        ld a,(iy+2)
        or a
        jr z,cn_l0
        ld l,(iy+1)
        ld h,a
        srl h
        rr l
        call neg_hl
        jr cn_lv
cn_l0:  ld hl,0
cn_lv:  ld (iy+1),l
        ld (iy+2),h
cn_set: ld (ix+3),b
        ld (iy+3),c
        jr cn_tk
cn_v0:  xor a
        ld (iy+1),a
        ld (iy+2),a
; ---- raccolta (una per fotogramma)
cn_tk:  ld a,(ix+7)
        cp CN_TIME-CN_WAIT
        jr nc,cn_drw
        ld a,(cn_g)
        or a
        jr nz,cn_drw
        ld a,(p_two)
        or a
        jr nz,cn_2
        ld a,(p_dead)
        ld hl,(p_x)
        ld de,(p_y)
        call cn_chk
        ld a,1
        jr c,cn_got
        jr cn_drw
cn_2:   ld a,(HS0+HO_DEAD)
        ld hl,(HS0+HO_X)
        ld de,(HS0+HO_Y)
        call cn_chk
        ld a,1
        jr c,cn_got
        ld a,(HS1+HO_DEAD)
        ld hl,(HS1+HO_X)
        ld de,(HS1+HO_Y)
        call cn_chk
        ld a,2
        jr nc,cn_drw
cn_got: ld (cn_g),a
cn_del: ld (ix+0),0
cn_hid: pop hl
        ld (hl),0xFF
        ret
; ---- disegno
cn_drw: ld a,(iy+4)
        or a
        jr nz,cn_dd
        ld a,(p_tick)
        ld c,a
        ld a,(ix+7)
        cp CN_BLNK
        jr nc,cn_d1
        bit 2,c
        jr nz,cn_hid
cn_d1:  ld a,c
        rrca
        rrca
        rrca
        and 3
        add a,SWF_COIN
cn_d2:  pop hl
        ld (hl),a
        inc hl
        ld a,(ix+1)
        ld (hl),a
        inc hl
        ld a,(ix+2)
        ld (hl),a
        inc hl
        ld a,(ix+3)
        ld (hl),a
        ret

cn_dd:  cp CN_PUF+1             ; animazione della morte: A = fotogrammi che mancano
        jr nc,cn_ds
        ld c,SWF_PUFF
        cp 12
        jr nc,cn_dp
        inc c
        cp 7
        jr nc,cn_dp
        inc c
cn_dp:  ld a,c
        jr cn_d2
cn_ds:  ld a,(ix+4)             ; schiacciato: SWF_DIE + 2 * sprite + verso
        and 1
        add a,(iy+5)
        add a,(iy+5)
        add a,SWF_DIE
        jr cn_d2

; A = y nella finestra: classe del tile al centro della moneta (BC conservato)
cn_cls: push bc
        ld e,a
        ld d,0
        ld l,(ix+1)
        ld h,(ix+2)
        ld bc,8
        add hl,bc
        call tclass
        pop bc
        ret

; A = eroe morto (<> 0), HL = x, DE = y: CF = 1 se tocca la moneta (meno di 12 px su entrambi gli assi, come la moneta bonus)
cn_chk: or a
        ret nz
        push de
        ld e,(ix+1)
        ld d,(ix+2)
        call cn_ax
        pop hl
        ret nc
        ld e,(ix+3)
        ld d,0
cn_ax:  or a
        sbc hl,de
        ld de,11
        add hl,de
        ld a,h
        or a
        ret nz
        ld a,l
        cp 23
        ret
