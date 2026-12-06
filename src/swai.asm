; swai.asm - segmento 3: ingressi per le routine dei nemici che vivono nel segmento 14 (swprops.asm, ai.asm) e ept_prune
; (spostata qui da props.asm per liberare la pagina 1).

; editor delle proprieta' (swprops.asm, segmento 14): print_char non deve rimappare l'SCC ma restare nel segmento 14
do_eprops_i:
        ld a,0x31
        ld (pc_bk),a
        ld hl,ep_ui
        call b14c
        xor a
        ld (pc_bk),a
        ret

; IA estese (ai.asm), chiamate da gob_update con IX = entita', IY = sue proprieta', A = tipo di IA (>= 4). Esito in ai_r.
ai_i:
        push ix
        push iy
        ld hl,ai_x
        call b14c
        pop iy
        pop ix
        ret

ept_prune_i:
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

