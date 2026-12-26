; story.asm - storia (ALLINEAMENTO 1.2 / 5.2): cartelli dei capitoli, introduzione e finale. Segmento 2, finestra 8000, insieme ai suoi
; testi (storytext.inc). Ingresso da pagina 1 (swspr.asm: story, con k2c): C = 0 cartello del capitolo (con l'introduzione al primo
; livello), C = 1 finale dopo l'ultimo livello (solo a boss sconfitto). pc_bk = 0x3D: print_char e le dissolvenze tornano a questo segmento.
story_x:
        ld a,HEROSEG            ; campaign.asm chiama con CAMPSEG nella finestra A000: il gioco si aspetta HEROSEG
        ld (0xB000),a
        ld a,0x3D
        ld (pc_bk),a
        ld a,c
        call st_body
        xor a
        ld (pc_bk),a            ; (k2c rimette SCCMAP)
        ret

st_body:
        or a
        jr nz,stb_f
        ld a,(cp_sel)
        or a
        jr nz,stb_b
        call st_clr
        ld hl,st_intro
        ld d,30
        call st_ls
        ld b,0
        call st_wait
stb_b:  call st_clr
        ld a,(cp_sel)
        cp 9                    ; fino a 9 capitoli: oltre il quinto sono livelli bonus (testo generico)
        jr c,stb_c
        ld a,8
stb_c:
        add a,a
        ld e,a
        ld d,0
        ld hl,st_ch
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld d,60
        call st_ls
        ld b,150
        jp st_wait
stb_f:  ld a,(p_win)
        or a
        ret z
        ld a,(cp_sel)
        cp cp_n-1               ; ultimo livello della campagna: quello del boss
        ret nz
        call st_clr
        ld a,(rl_mask)
        and 0xF0
        cp 0xF0
        ld hl,st_fin_f
        jr z,stf_g
        ld hl,st_fin_s
stf_g:  ld d,24
        call st_ls
        ld a,d
        add a,8
        ld hl,st_rel
        call o_msg
        ld a,(rl_mask)
        call st_pc
        ld hl,st_pag
        call print_str
        ld a,(rl_mask)
        rrca
        rrca
        rrca
        rrca
        call st_pc
        ld hl,st_of
        call print_str
        ld c,4
stf_w:  ld b,0
        call st_wait
        ret c
        dec c
        jr nz,stf_w
        ret

st_clr: call hide_cursor
        call scr_new            ; dissolvenza (fade.asm)
        call fade_in            ; la pagina vuota torna visibile: poi il testo si scrive un carattere alla volta (o_type)
        xor a
        ld (ty_skip),a
        ld a,15
        ld (FORCLR),a
        ld a,1
        ld (BAKCLR),a
        ret

; HL = righe consecutive (blocco chiuso da uno 0 in piu'), D = y della prima -> D = y della riga successiva all'ultima
st_ls:  ld a,(hl)
        or a
        ret z
        push de
        ld a,d
        call o_type             ; a macchina da scrivere (editor.asm)
        pop de
        inc hl
        ld a,d
        add a,12
        ld d,a
        jr st_ls

; stampa il numero di bit alti nel nibble basso di A
st_pc:  ld b,0
        ld c,4
stp_l:  rrca
        jr nc,stp_n
        inc b
stp_n:  dec c
        jr nz,stp_l
        ld a,b
        add a,'0'
        jp print_char

; attende B fotogrammi (0 = 256) o un tasto (SPAZIO / INVIO / ESC): CF = 1 se premuto. In rete solo il tempo. Prima ignora i tasti ancora
; premuti dalla schermata precedente (15 fotogrammi).
st_wait:
        push bc
        ld b,15
stw_s:  ei
        halt
        djnz stw_s
        ld a,8
        ld hl,v_prev8
        call edge
        ld a,7
        ld hl,v_prev7
        call edge
        pop bc
stw_l:  ei
        halt
        ld a,(o_net)
        or a
        jr nz,stw_n
        push bc
        ld a,8
        ld hl,v_prev8
        call edge
        and 1
        jr nz,stw_k
        ld a,7
        ld hl,v_prev7
        call edge
        and 0x84
stw_k:  pop bc
        jr z,stw_n
        scf
        ret
stw_n:  djnz stw_l
        or a
        ret
