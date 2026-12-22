; bshot.asm - il colpo del boss (ALLINEAMENTO 7.7: "boss che spara"). Vive nel segmento 15, offset 0x1000 (finestra 8000 = 0x9000):
; si entra da boss.asm (segmento 14) con b15c (hud.asm, segmento 3), che mappa il segmento 15 in 8000 e lo rimette a 14 al ritorno.
; Codice autonomo: niente chiamate ad altri segmenti ne' a BANKW. Un solo colpo alla volta (oggetto software 17), solo in fase 2-3
; (vita < 6): ogni 128 fotogrammi parte dal boss, nel verso in cui guarda, a 4 px per fotogramma, all'altezza del tronco di un eroe in piedi
; (si salta). Vive 70 fotogrammi (280 px). Tocco = l'eroe perde una vita (come il tocco del boss: bh_hurt).
bsh_on  equ 0xCE58              ; 1 = in volo
bsh_x   equ 0xCE59              ; 2 byte: x del mondo (pari), angolo in alto a sinistra della cella 16x16
bsh_y   equ 0xCE5B              ; 2 byte: y del mondo
bsh_d   equ 0xCE5D              ; 0 destra, 1 sinistra
bsh_t   equ 0xCE5E              ; fotogrammi di volo residui
bsh_w   equ 0xCE5F              ; 2 byte: y nella finestra (gli eroi hanno la y nella finestra)
SWO_BSH equ SWO+68

bsh_run:
        ld a,(bsh_on)
        or a
        jr nz,bsh_mv
        ld a,(bs_hp)            ; solo fase 2-3
        cp 6
        ret nc
        ld a,(bs_tm)
        and 127
        ret nz
        ld a,(bs_dir)
        ld (bsh_d),a
        ld hl,(bs_x)
        ld de,24
        or a
        jr z,bsh_sx
        ld de,-8
bsh_sx: add hl,de
        ld (bsh_x),hl
        ld hl,(bs_y)
        ld de,16
        add hl,de
        ld (bsh_y),hl
        ld a,70
        ld (bsh_t),a
        ld a,1
        ld (bsh_on),a
        ret
bsh_mv: ld hl,bsh_t
        dec (hl)
        jr nz,bsh_go
        xor a
        ld (bsh_on),a
        ret
bsh_go: ld hl,(bsh_x)
        ld de,4
        ld a,(bsh_d)
        or a
        jr z,bsh_mx
        ld de,-4
bsh_mx: add hl,de
        ld (bsh_x),hl
        ld a,(p_cr)             ; y nella finestra
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ex de,hl
        ld hl,(bsh_y)
        or a
        sbc hl,de
        ld (bsh_w),hl
        ; ---- contro gli eroi
        ld a,(p_two)
        or a
        jr nz,bsh_2
        ld hl,(p_x)
        ld de,(p_y)
        ld iy,p_dead
        call bsh_h
        jr bsh_dr
bsh_2:  ld hl,(HS0+HO_X)
        ld de,(HS0+HO_Y)
        ld iy,HS0+HO_DEAD
        call bsh_h
        ld hl,(HS1+HO_X)
        ld de,(HS1+HO_Y)
        ld iy,HS1+HO_DEAD
        call bsh_h
        ; ---- disegno: oggetto 17
bsh_dr: ld a,(bsh_on)
        or a
        ret z
        ld hl,(bsh_w)
        ld a,h
        or a
        ret nz
        ld a,l
        cp 177
        ret nc
        ld (SWO_BSH+3),a
        ld hl,(bsh_x)
        ld (SWO_BSH+1),hl
        ld a,SWF_BUL
        ld (SWO_BSH),a
        ret

; HL = x, DE = y dell'eroe, IY = il suo "morto": colpito se |dx| < 12 e |dy| < 12 (cella 16x16 contro eroe 16x16, margini 4 px)
bsh_h:  ld a,(iy+0)
        or a
        ret nz
        ld bc,(bsh_x)
        or a
        sbc hl,bc
        ld bc,12
        add hl,bc
        ld a,h
        or a
        ret nz
        ld a,l
        cp 24
        ret nc
        ld hl,(bsh_w)
        ex de,hl
        or a
        sbc hl,de
        ld bc,12
        add hl,bc
        ld a,h
        or a
        ret nz
        ld a,l
        cp 24
        ret nc
        call inv_iy             ; appena rinato: il colpo passa oltre
        ret nz
        ld (iy+0),DEAD_T
        ld a,1
        ld (bl_die),a
        ld a,SFX_DIE+1
        ld (bl_snd),a
        xor a
        ld (bsh_on),a
        ret

; ---- torce animate (ALLINEAMENTO 5.5): ogni fotogramma si esamina una riga della finestra (contatore & 15, solo 0-11) nelle colonne
; visibili e le torce (T_TORCH / T_TORCH2) si portano al fotogramma di fase ((contatore >> 4) & 1) con settile (ridisegna in tutte le viste).
; Ogni riga cambia al suo turno, quindi le torce di righe diverse non lampeggiano insieme.
trc_t   equ 0xCE61              ; tile di fase
trc_c   equ 0xCE62              ; colonna in esame
trc_n   equ 0xCE63              ; colonne da esaminare
trc_q   equ 0xCE64              ; contatore dei fotogrammi (p_tick non avanza nei livelli senza nemici)
trc_run:
        ld a,(p_tall)
        or a
        ret z
        ld hl,trc_q
        inc (hl)
        ld a,(hl)
        ld c,a
        and 15
        cp 12
        ret nc
        ld (bo_row),a
        ld a,T_TORCH
        bit 4,c
        jr z,trc_f
        ld a,T_TORCH2
trc_f:  ld (trc_t),a
        ld hl,(p_cam)
        srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        ld a,l
        ld (trc_c),a
        ld a,17
        ld (trc_n),a
trc_l:  ld a,(trc_c)
        cp 64
        ret nc                  ; oltre la mappa alta
        ld (bo_col),a
        call tile_ptr
        ld a,(hl)
        cp T_TORCH
        jr z,trc_k
        cp T_TORCH2
        jr nz,trc_x
trc_k:  ld b,a
        ld a,(trc_t)
        cp b
        jr z,trc_x
        scf                     ; CF = 1: da cambiare in (bo_col, bo_row) con il tile trc_t (lo fa bm_tick dal segmento 14: con il
        ret                     ; segmento 15 in 8000 il ridisegno della cella, che si aspetta il 14, si blocca)
trc_x:  ld hl,trc_c
        inc (hl)
        ld hl,trc_n
        dec (hl)
        jr nz,trc_l
        or a
        ret
bshot_end:
