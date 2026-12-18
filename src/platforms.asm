; platforms.asm - piattaforme mobili (ALLINEAMENTO 7.8). Incluso da bullets.asm: codice in coda al segmento 14 (finestra 8000).
; Tavola 32x8 = due oggetti software 16x16 (frame SWF_PLAT e +1), oggetti 13-16, al massimo 2 per livello.
; Nel livello si segnano con un tile marcatore (T_PLATH / T_PLATV: la tavola parte da li' e occupa 2 caselle): pl_init lo toglie da BIG e
; calcola il percorso fino al primo tile non vuoto (H: a destra, max 12 caselle; V: in basso, max 6). La tavola sta nella meta' inferiore
; della casella (y = riga*16+8). Il moto dipende solo dal tempo (fase = passo 0..periodo-1, sosta PLW agli estremi): H fa 2 px ogni due
; fotogrammi, V 1 px per fotogramma. Si sale solo dall'alto (i piedi passano dalla cima della tavola); chi e' sopra e' trasportato.
; Voce di PLT (8 byte): tipo (0 vuota, 1 H, 2 V), R passi, x0 (2), y0 del mondo (2), fase, periodo.

; inizio livello (da tall_init_i, prima di caricare la finestra): marcatori -> PLT
pl_init:
        ld hl,tpk_init          ; nemici parcheggiati / abbattuti: azzerati (tpark.asm, segmento 15)
        call b15c
        xor a
        ld (pl_t),a
        ld (bs_on),a
        ld hl,BIG
        ld bc,BIGW*BIGH
plx_l:  ld a,(hl)
        cp T_PLATH
        jr z,plx_f
        cp T_PLATV
        jr z,plx_f
        cp T_BOSS
        jr z,plx_b
        cp T_CHREL
        ld d,0
        jr z,plx_q
        cp T_PAGE
        jr nz,plx_n
        ld d,4
plx_q:  push bc                 ; reliquiario / pagina gia' trovati in questa partita: non ricompaiono
        ld a,(cp_sel)
        and 3
        add a,d
        ld b,a
        inc b
        ld a,(rl_mask)
plx_r:  rrca
        djnz plx_r
        pop bc
        jr nc,plx_n
        ld (hl),0
        ld a,d                  ; reliquiario: via anche la meta' destra del forziere (M25), che si aprirebbe da sola
        or a
        jr nz,plx_n
        inc hl
        ld a,(hl)
        cp T_M25
        jr nz,plx_k
        ld (hl),0
plx_k:  dec hl
        jr plx_n
plx_f:  call plx_add
        jr plx_n
plx_b:  call bos_add
plx_n:  inc hl
        dec bc
        ld a,b
        or c
        jr nz,plx_l
        ret

; HL = cella del marcatore in BIG
plx_add:
        push bc
        push hl
        ld d,(hl)
        ld (hl),0
        ld ix,PLT
        ld a,(ix+0)
        or a
        jr z,plx_s
        ld ix,PLT+8
        ld a,(ix+0)
        or a
        jp nz,plx_x             ; due piattaforme gia' presenti: il marcatore sparisce e basta
plx_s:  ld a,d
        sub T_PLATH-1
        ld (ix+0),a             ; 1 = H, 2 = V
        ld bc,BIG
        or a
        sbc hl,bc               ; riga*64 + colonna
        ld a,l
        and 63
        ld e,a                  ; E = colonna
        add hl,hl
        add hl,hl
        ld d,h                  ; D = riga
        ld l,e
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld (ix+2),l
        ld (ix+3),h
        ld l,d
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld bc,8
        add hl,bc
        ld (ix+4),l
        ld (ix+5),h
        xor a
        ld (ix+6),a
        pop hl
        push hl
        ld a,(ix+0)
        cp 2
        jr z,plx_v
        inc hl                  ; H: caselle libere a destra della tavola (da colonna+2)
        inc hl
        inc e
        inc e
        ld b,0
plx_hl: ld a,e
        cp 64
        jr nc,plx_hd
        ld a,b
        cp 12
        jr nc,plx_hd
        ld a,(hl)
        or a
        jr nz,plx_hd
        inc hl
        inc e
        inc b
        jr plx_hl
plx_hd: ld a,b
        add a,a
        add a,a
        add a,a                 ; passi = caselle * 8 (2 px a passo)
        jr plx_rs
plx_v:  ld c,d                  ; V: righe libere sotto, su entrambe le colonne
        ld b,0
        ld de,64
plx_vl: ld a,c
        cp 31
        jr nc,plx_vd
        ld a,b
        cp 6
        jr nc,plx_vd
        add hl,de
        ld a,(hl)
        or a
        jr nz,plx_vd
        inc hl
        ld a,(hl)
        dec hl
        or a
        jr nz,plx_vd
        inc b
        inc c
        jr plx_vl
plx_vd: ld a,b
        add a,a
        add a,a
        add a,a
        add a,a                 ; passi = righe * 16 (1 px a passo)
plx_rs: ld (ix+1),a
        add a,PLW
        add a,a
        ld (ix+7),a             ; periodo = 2 * (R + sosta)
plx_x:  pop hl
        pop bc
        ret

; A = fase del passo successivo della piattaforma IX (H: avanza solo a fotogrammi alterni)
plx_nx: ld c,(ix+6)
        ld a,(ix+0)
        cp 1
        jr nz,plx_na
        ld a,(pl_t)
        rrca
        jr c,plx_na
        ld a,c
        ret
plx_na: ld a,c
        inc a
        cp (ix+7)
        ret c
        xor a
        ret

; A = fase -> A = spostamento in passi dall'inizio
plx_o:  cp (ix+1)
        ret c
        sub (ix+1)
        cp PLW
        jr nc,plx_od
        ld a,(ix+1)
        ret
plx_od: sub PLW
        ld c,a
        ld a,(ix+1)
        sub c
        ret nc
        xor a
        ret

; piattaforma IX, A = fase -> HL = x del mondo, DE = y nella finestra (con segno)
plx_pos:
        call plx_o
        ld c,a
        ld b,0
        ld l,(ix+2)
        ld h,(ix+3)
        ld e,(ix+4)
        ld d,(ix+5)
        ld a,(ix+0)
        cp 1
        jr nz,plx_pv
        sla c
        rl b
        add hl,bc
        jr plx_pw
plx_pv: ex de,hl
        add hl,bc
        ex de,hl
plx_pw: push hl
        ld a,(p_cr)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld b,h
        ld c,l
        ex de,hl
        or a
        sbc hl,bc
        ex de,hl
        pop hl
        ret

; dopo il movimento di un eroe vivo (play_physics): trasporto e atterraggio
plat_x: ld a,(p_tall)
        or a
        ret z
        push iy
        ld iy,pl_on
        ld a,(p_two)
        or a
        jr z,plp_i
        ld a,(p_cur)
        ld e,a
        ld d,0
        add iy,de
plp_i:  ld ix,PLT
        ld b,1
plp_lp: ld a,(ix+0)
        or a
        jr z,plp_nx
        push bc
        call plx_one
        pop bc
        jr c,plp_hit
plp_nx: ld de,8
        add ix,de
        inc b
        ld a,b
        cp 3
        jr c,plp_lp
        ld (iy+0),0
        pop iy
        ret
plp_hit:
        ld (iy+0),b
        pop iy
        ret

; CF = 1 se l'eroe sta sulla piattaforma IX (B = numero 1/2; IY = il suo pl_on)
plx_one:
        push bc                 ; B = numero della piattaforma: plx_pos lo sporca (con p_cr = 0 valeva 0 = pl_on a riposo: l'eroe veniva trasportato)
        ld a,(ix+6)
        call plx_pos
        ld (pz_x0),hl
        ld (pz_y0),de
        call plx_nx
        call plx_pos
        ld (pz_x1),hl
        ld (pz_y1),de
        ld hl,(pz_y0)
        ld (pz_ref),hl
        pop bc
        ld a,(iy+0)
        cp b
        jr nz,po_nc
        ld hl,(pz_y1)           ; era sopra: trasportato dello spostamento della tavola
        ld (pz_ref),hl
        ld de,(pz_x0)
        ld hl,(pz_x1)
        or a
        sbc hl,de
        ex de,hl
        ld hl,(p_x)
        add hl,de
        ld (p_x),hl
        ld hl,(pz_y1)
        ld de,(pz_y0)
        or a
        sbc hl,de
        ex de,hl
        ld hl,(p_y)
        add hl,de
        ld (p_y),hl
        ld hl,(p_oy)
        add hl,de
        ld (p_oy),hl
po_nc:  ld hl,(p_vy)
        bit 7,h
        jr nz,po_no             ; in salita
        ld hl,(p_x)             ; [x+3, x+12] interseca [x1, x1+31]  <=>  0 <= x+12-x1 < 41
        ld de,12
        add hl,de
        ld de,(pz_x1)
        or a
        sbc hl,de
        jr c,po_no
        ld a,h
        or a
        jr nz,po_no
        ld a,l
        cp 41
        jr nc,po_no
        ld hl,(p_y)             ; piedi (y+16) a 0..7 px sotto la cima
        ld de,16
        add hl,de
        ld de,(pz_y1)
        or a
        sbc hl,de
        jr c,po_no
        ld a,h
        or a
        jr nz,po_no
        ld a,l
        cp 8
        jr nc,po_no
        ld hl,(p_oy)            ; ... e prima stavano sopra la tavola
        ld de,16
        add hl,de
        ld de,(pz_ref)
        or a
        sbc hl,de
        jr z,po_ok
        jr nc,po_no
po_ok:  ld hl,(pz_y1)
        ld de,-16
        add hl,de
        ld (p_y),hl
        ld hl,0
        ld (p_vy),hl
        xor a
        ld (p_yf),a
        inc a
        ld (p_ground),a
        scf
        ret
po_no:  or a
        ret

; ogni fotogramma (da bm_tick): avanza le fasi e scrive gli oggetti 13-16
pl_tick:
        ld hl,SWO+52
        ld (pz_dp),hl
        ld a,(p_tall)
        or a
        jr z,pk_hide
        ld ix,PLT
        ld b,2
pk_l:   push bc
        ld a,(ix+0)
        or a
        jr z,pk_h
        call plx_nx
        ld (ix+6),a
        call plx_pos
        bit 7,d
        jr nz,pk_h
        ld a,d
        or a
        jr nz,pk_h
        ld a,e
        cp 177
        jr nc,pk_h
        ld (pz_y1),a
        ld de,(pz_dp)
        ld a,SWF_PLAT
        ld (de),a
        inc de
        ld a,l
        ld (de),a
        inc de
        ld a,h
        ld (de),a
        inc de
        ld a,(pz_y1)
        ld (de),a
        inc de
        ld a,SWF_PLAT+1
        ld (de),a
        inc de
        ld bc,16
        add hl,bc
        ld a,l
        ld (de),a
        inc de
        ld a,h
        ld (de),a
        inc de
        ld a,(pz_y1)
        ld (de),a
        jr pk_n
pk_h:   ld hl,(pz_dp)
        ld (hl),0xFF
        ld de,4
        add hl,de
        ld (hl),0xFF
pk_n:   ld hl,(pz_dp)
        ld de,8
        add hl,de
        ld (pz_dp),hl
        ld de,8
        add ix,de
        pop bc
        djnz pk_l
        ld a,0xFF               ; oggetto 17 (colpo del boss): nascosto, lo riscrive bsh_run
        ld (SWO+68),a
        ld hl,pl_t
        inc (hl)
        ret
pk_hide:
        ld hl,SWO+52
        ld b,4
pk_hl:  ld (hl),0xFF
        inc hl
        inc hl
        inc hl
        inc hl
        djnz pk_hl
        ret

