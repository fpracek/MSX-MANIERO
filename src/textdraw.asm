; textdraw.asm - stampa del testo con il font del gioco (textfont.inc, tools/gen_textfont.py) al posto del font del BIOS.
; Incluso da bullets.asm (segmento 14, finestra 8000). Chiamato da print_char (editor.asm), che mappa il segmento 14 e lascia le
; interruzioni disabilitate. C = carattere. Come GRPPRT: posizione GRPACX/GRPACY (pixel), colore FORCLR, pagina ACPAGE, sfondo
; opaco (cella 8x8 con BAKCLR); GRPACX avanza di 8. Scrive direttamente in VRAM (SCREEN 5: 2 pixel per byte,
; quindi x pari). Scratch: CE60-CE6B.
pc_gp   equ 0xCE60              ; 2 byte: puntatore alla riga del glifo
pc_ad   equ 0xCE62              ; 2 byte: indirizzo VRAM nella pagina (y*128 + x/2)
pc_r14  equ 0xCE64              ; pagina * 2
pc_n    equ 0xCE65              ; righe ancora da scrivere
pc_fc   equ 0xCE66              ; colore di primo piano (0-15)
pc_bk   equ 0xCE67              ; valore da xorare con SCCMAP per ripristinare BANKW dopo la stampa (0 = SCC; 0x31 = resta il segmento 14)
pc_buf  equ 0xCE68              ; 4 byte: una riga di 8 pixel
ACPAGE  equ 0xFAF6

pc_draw:
        push bc
        call vdp_wait           ; un comando VDP (p_clear...) in corso scriverebbe sopra il glifo
        pop bc
        ld a,c
        sub 32
        cp 95
        jr c,pd_g
        xor a                   ; fuori dal set: spazio
pd_g:   ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,textfont
        add hl,de
        ld (pc_gp),hl
        ld a,(FORCLR)
        and 15
        ld (pc_fc),a
        ld a,(GRPACY)
        ld b,a
        srl a
        ld h,a                  ; H = y / 2
        ld a,b
        rrca
        and 0x80                ; bit 7 di L = y & 1  (y * 128 = (y / 2) * 256 + (y & 1) * 128)
        ld l,a
        ld a,(GRPACX)
        srl a
        or l
        ld l,a
        ld (pc_ad),hl
        ld a,(ACPAGE)
        add a,a
        ld (pc_r14),a
        ld a,8
        ld (pc_n),a
pd_row: ld hl,(pc_gp)
        ld e,(hl)
        inc hl
        ld (pc_gp),hl
        ld a,(pc_fc)
        ld d,a                  ; D = colore dei pixel accesi
        ld a,(BAKCLR)
        and 15
        ld c,a                  ; C = colore di sfondo (come GRPPRT, la cella e' opaca)
        ld hl,pc_buf
        ld b,4
pd_px:  rlc e
        ld a,c
        jr nc,pd_h
        ld a,d
pd_h:   rlca
        rlca
        rlca
        rlca
        ld (hl),a
        rlc e
        ld a,c
        jr nc,pd_l
        ld a,d
pd_l:   or (hl)
        ld (hl),a
        inc hl
        djnz pd_px
        ld hl,(pc_ad)
        ld a,h                  ; R#14 = pagina * 2 + bit 14 dell'indirizzo
        rlca
        rlca
        and 1
        ld b,a
        ld a,(pc_r14)
        or b
        out (0x99),a
        ld a,0x8E
        out (0x99),a
        ld a,l
        out (0x99),a
        ld a,h
        and 0x3F
        or 0x40
        out (0x99),a            ; scrittura
        ld hl,pc_buf
        ld b,4
        ld c,0x98
        otir
        ld hl,(pc_ad)
        ld de,128
        add hl,de
        ld (pc_ad),hl
        ld a,(pc_n)
        dec a
        ld (pc_n),a
        jp nz,pd_row
        ld hl,(GRPACX)
        ld de,8
        add hl,de
        ld (GRPACX),hl
        ret

        include "textfont.inc"
