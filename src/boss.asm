; boss.asm - il colonnello (ALLINEAMENTO 7.7). Incluso da bullets.asm: coda del segmento 14 (finestra 8000).
; Un solo boss per livello, segnato nel livello dal tile marcatore T_BOSS (angolo in alto a sinistra dei 32x32 px): pl_init lo toglie
; da BIG e chiama bos_add. Pattuglia l'arena (192 px a destra del marcatore, sul pavimento sotto le sue 2 righe). Sprite 32x32 =
; quattro quadranti nei piani software 13-16 (gli stessi delle piattaforme: nei livelli col boss non ce ne sono; pl_tick li nasconde
; ogni fotogramma e bos_tick li riscrive se il boss e' vivo). 8 punti vita: fase 1 (vita > 5) pattuglia lenta, fase 2 (vita > 2)
; pattuglia veloce, fase 3 carica verso l'eroe. +200 a colpo, +5000 e vittoria alla sconfitta. Colpi: proiettili (BUL) o balzo dall'alto
; (eroe in discesa con i piedi nella meta' alta); tocco altrimenti = l'eroe perde una vita. Dopo un colpo 45 fotogrammi di invulnerabilita'
; (lampeggia). Durante lo scontro, chi non ha munizioni ne riceve una ogni 256 fotogrammi (~4 s). In fase 2-3 spara (bshot.asm, segmento 15).
bs_on   equ 0xCE40              ; 0 assente, 1 vivo, 2 sconfitto
bs_x    equ 0xCE41              ; 2 byte: x del mondo (pari)
bs_y    equ 0xCE43              ; 2 byte: y del mondo (riga * 16)
bs_hp   equ 0xCE45
bs_dir  equ 0xCE46              ; 0 destra, 1 sinistra
bs_inv  equ 0xCE47
bs_xmin equ 0xCE48              ; 2 byte
bs_xmax equ 0xCE4A              ; 2 byte
bs_tm   equ 0xCE4C
bs_yw   equ 0xCE4D              ; 2 byte: y nella finestra (con segno)
bs_hx   equ 0xCE4F              ; 2 byte: eroe in esame
bs_hy   equ 0xCE51              ; 2 byte
bs_vp   equ 0xCE53              ; 2 byte: puntatore alla sua vy
bs_dp   equ 0xCE55              ; 2 byte: puntatore al suo "morto"

; HL = cella del marcatore in BIG (da pl_init: conserva HL e BC)
bos_add:
        push bc
        push hl
        ld (hl),0
        ld bc,BIG
        or a
        sbc hl,bc               ; riga*64 + colonna
        ld a,l
        and 63
        ld e,a
        add hl,hl
        add hl,hl
        ld d,h                  ; D = riga
        ld l,e
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld (bs_x),hl
        ld (bs_xmin),hl
        ld bc,192
        add hl,bc
        ld (bs_xmax),hl
        ld l,d
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld (bs_y),hl
        ld a,8
        ld (bs_hp),a
        xor a
        ld (bs_dir),a
        ld (bs_inv),a
        ld (bs_tm),a
        ld (bsh_on),a
        inc a
        ld (bs_on),a
        pop hl
        pop bc
        ret

; ogni fotogramma (da bm_tick, dopo pl_tick)
bos_tick:
        ld a,(p_tall)
        or a
        ret z
        ld a,(bs_on)
        cp 1
        ret nz
        ld hl,bs_tm
        inc (hl)
        ld a,(hl)
        or a
        jr nz,bs_nm
        ld a,(bl_ammo)          ; ogni 256 fotogrammi: una munizione a chi e' a secco
        or a
        jr nz,bs_nm
        inc a
        ld (bl_ammo),a
        ld hl,h_dirty
        set 2,(hl)
bs_nm:  ld a,(bs_inv)
        or a
        jr z,bs_mv
        dec a
        ld (bs_inv),a
bs_mv:  ld a,(bs_hp)            ; passo in px: fase 1 = 2 a fotogrammi alterni, fase 2 = 2, fase 3 = 2 / 4 (carica)
        ld b,2
        cp 6
        jr nc,bs_s1
        cp 3
        jr nc,bs_s2
        ld a,(bs_tm)
        and 32
        jr z,bs_s2
        ld b,4
        call bs_aim             ; carica verso l'eroe
        jr bs_s2
bs_s1:  ld a,(bs_tm)
        rrca
        jr c,bs_dr
bs_s2:  ld hl,(bs_x)
        ld c,b
        ld b,0
        ld a,(bs_dir)
        or a
        jr nz,bs_lf
        add hl,bc
        ld de,(bs_xmax)
        ld a,l
        sub e
        ld a,h
        sbc a,d
        jr c,bs_st
        ld hl,(bs_xmax)
        ld a,1
        ld (bs_dir),a
        jr bs_st
bs_lf:   or a
        sbc hl,bc
        ld de,(bs_xmin)
        ld a,l
        sub e
        ld a,h
        sbc a,d
        jr nc,bs_st
        ld hl,(bs_xmin)
        xor a
        ld (bs_dir),a
bs_st:  ld (bs_x),hl
bs_dr:  ld a,(p_cr)             ; y nella finestra
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ex de,hl
        ld hl,(bs_y)
        or a
        sbc hl,de
        ld (bs_yw),hl
        call bs_bul
        ld hl,bsh_run
        call b15c               ; colpo del boss (bshot.asm, segmento 15)
        ld a,(bs_on)
        cp 1
        ret nz
        ld a,(p_two)
        or a
        jr nz,bs_2p
        ld hl,(p_x)
        ld de,(p_y)
        ld bc,p_vy
        ld iy,p_dead
        call bs_hero
        jr bs_draw
bs_2p:  ld hl,(HS0+HO_X)
        ld de,(HS0+HO_Y)
        ld bc,HS0+HO_VY
        ld iy,HS0+HO_DEAD
        call bs_hero
        ld a,(bs_on)
        cp 1
        ret nz
        ld hl,(HS1+HO_X)
        ld de,(HS1+HO_Y)
        ld bc,HS1+HO_VY
        ld iy,HS1+HO_DEAD
        call bs_hero
bs_draw:
        ld a,(bs_on)
        cp 1
        ret nz
        ld a,(bs_inv)
        and 4
        ret nz                  ; lampeggia dopo un colpo
        ld hl,(bs_yw)
        bit 7,h
        ret nz
        ld a,h
        or a
        ret nz
        ld a,l
        cp 161
        ret nc
        ld c,a                  ; C = y
        ld a,(bs_dir)
        add a,a
        add a,a
        add a,SWF_BOSS
        ld b,a                  ; B = frame del quadrante alto sinistro (poi +1 alto destro, +2 basso sinistro, +3 basso destro)
        ld ix,SWO+52
        ld hl,(bs_x)
        ld (ix+1),l
        ld (ix+2),h
        ld (ix+9),l
        ld (ix+10),h
        ld de,16
        add hl,de
        ld (ix+5),l
        ld (ix+6),h
        ld (ix+13),l
        ld (ix+14),h
        ld (ix+0),b
        inc b
        ld (ix+4),b
        inc b
        ld (ix+8),b
        inc b
        ld (ix+12),b
        ld (ix+3),c
        ld (ix+7),c
        ld a,c
        add a,16
        ld (ix+11),a
        ld (ix+15),a
        ret

; la carica: il boss si gira verso il primo eroe (B si conserva)
bs_aim:
        ld a,(p_cst)            ; travestito: non lo cerca
        or a
        ret nz
        ld a,(p_two)
        or a
        ld hl,(p_x)
        jr z,ba_c
        ld hl,(HS0+HO_X)
ba_c:   ld de,(bs_x)
        or a
        sbc hl,de
        ld de,8
        or a
        sbc hl,de
        xor a
        bit 7,h
        jr z,ba_s
        inc a
ba_s:   ld (bs_dir),a
        ret

; HL = x, DE = y, BC = puntatore alla vy, IY = puntatore al suo "morto" (eroe in esame)
bs_hero:
        ld (bs_vp),bc
        ld a,(iy+0)
        or a
        ret nz
        push de
        ld de,(bs_x)
        or a
        sbc hl,de
        ld de,8
        or a
        sbc hl,de
        bit 7,h
        jr z,bh_p
        call neg_hl
bh_p:   ld a,h
        or a
        jr nz,bh_no
        ld a,l
        cp 20
        jr nc,bh_no
        pop hl                  ; y dell'eroe
        ld de,(bs_yw)
        or a
        sbc hl,de
        ld de,12
        add hl,de
        ld a,h
        or a
        ret nz
        ld a,l
        cp 42
        ret nc
        ld c,a                  ; C = distanza verticale + 12: < 10 = piedi nella meta' alta
        ld hl,(bs_vp)
        inc hl
        bit 7,(hl)
        jr nz,bh_hurt           ; in salita
        ld a,c
        cp 10
        jr nc,bh_hurt
        ld hl,(bs_vp)           ; balzo sul boss: l'eroe rimbalza
        ld (hl),0x80
        inc hl
        ld (hl),0xFC
        call cst_iy             ; (addio travestimento)
        ld a,(bs_inv)
        or a
        ret nz
        jp bs_hit
bh_hurt:
        call inv_iy             ; appena rinato
        ret nz
        ld (iy+0),DEAD_T
        ld a,1
        ld (bl_die),a
        ld a,SFX_DIE+1
        ld (bl_snd),a
        ret
bh_no:  pop de
        ret

; proiettili degli eroi (BUL) contro il boss
bs_bul:
        ld ix,BUL
        ld b,2
bb_l:   push bc
        ld a,(ix+0)
        or a
        jr z,bb_n
        ld l,(ix+1)
        ld h,(ix+2)
        ld de,(bs_x)
        or a
        sbc hl,de
        ld de,8
        or a
        sbc hl,de
        bit 7,h
        jr z,bb_p
        call neg_hl
bb_p:   ld a,h
        or a
        jr nz,bb_n
        ld a,l
        cp 20
        jr nc,bb_n
        ld a,(ix+3)
        ld l,a
        ld h,0
        ld de,(bs_yw)
        or a
        sbc hl,de
        ld de,8
        add hl,de
        ld a,h
        or a
        jr nz,bb_n
        ld a,l
        cp 32
        jr nc,bb_n
        ld (ix+0),0
        ld a,(bs_inv)
        or a
        call z,bs_hit
bb_n:   pop bc
        ld de,5
        add ix,de
        djnz bb_l
        ret

; un colpo al boss: +200, invulnerabile 45 fotogrammi; a vita 0: sconfitto, +5000 e vittoria (come la porta)
bs_hit:
        push ix
        push iy
        ld a,45
        ld (bs_inv),a
        ld de,0x0200
        call hud_add
        ld a,SFX_STOMP+1
        ld (bl_snd),a
        ld hl,bs_hp
        dec (hl)
        jr nz,bh_e
        ld a,2
        ld (bs_on),a
        ld de,0x5000
        call hud_add
        call hud_win_i
        ld a,1
        ld (p_win),a
        ld (p_exit),a
        ld a,SFX_WIN+1
        ld (bl_snd),a
bh_e:   pop iy
        pop ix
        ret
