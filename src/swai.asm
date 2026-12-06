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


; ---- dissolvenze (ALLINEAMENTO 5.4): la palette si scrive dalla ROM (palette) scalata di A/8, A = 0 (nero) .. 8 (normale)
pal_i:  ld c,a
        ld a,i                  ; P/V = IFF2: gli interrupt si riabilitano solo se erano attivi
        push af
        di
        xor a
        ld e,16
        call wrreg
        ld hl,palette
        ld b,16
pl_c:   push bc
        ld a,(hl)               ; rosso (bit 6-4) e blu (bit 2-0)
        inc hl
        ld e,(hl)               ; verde
        inc hl
        push hl
        push af
        ld a,e
        and 7
        call pl_sc
        ld e,a                  ; E = verde scalato
        pop af
        push af
        and 7
        call pl_sc
        ld l,a                  ; L = blu scalato
        pop af
        rrca
        rrca
        rrca
        rrca
        and 7
        call pl_sc
        add a,a
        add a,a
        add a,a
        add a,a
        or l
        out (0x9A),a
        ld a,e
        out (0x9A),a
        pop hl
        pop bc
        djnz pl_c
        pop af
        ret po
        ei
        ret

; A = componente 0..7, C = luminosita' 0..8 -> A = (A * C + 4) / 8
pl_sc:  ld d,a
        ld b,c
        ld a,4
        inc b
        jr pl_s2
pl_s1:  add a,d
pl_s2:  djnz pl_s1
        rrca
        rrca
        rrca
        and 0x1F
        ret

; dissolvenza in entrata (8 passi da 2 fotogrammi), all'avvio della prova
pal_in_i:
        ld c,0
pi_f:   push bc
        ld a,c
        call pal_i
        call vwait
        call vwait
        pop bc
        inc c
        ld a,c
        cp 9
        jr nz,pi_f
        ret
