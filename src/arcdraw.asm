; arcdraw.asm - stampa con il font arcade (arcfont.inc, tools/gen_arcfont.py) per la schermata iniziale. Segmento 15, finestra 8000
; (incluso dopo ai.asm). print_char (editor.asm) passa qui al posto di pc_draw quando pa_on != 0. Stesse regole di pc_draw: C = carattere,
; posizione GRPACX/GRPACY, pagina ACPAGE, cella opaca con BAKCLR, x pari; GRPACX avanza di 8 (16 a doppia dimensione).
; Il colore non e' FORCLR ma una rampa di 8 indici di palette, uno per riga del glifo (sfumatura stile sala giochi anni 80).
; pa_on: bit 0-2 = rampa (PA_FIRE...), bit 7 = doppia dimensione (16x16). Il menu lo accende e lo spegne attorno alle stampe.
; Scratch: pc_gp, pc_ad, pc_r14, pc_n (textdraw.asm) e pa_rp.
pa_on   equ 0xCE6C
pa_rp   equ 0xCE6D              ; 2 byte: puntatore nella rampa
PA_FIRE equ 1
PA_ICE  equ 2
PA_CHROME equ 3
PA_PINK equ 4
PA_DIM  equ 5
PA_BIG  equ 0x80

pa_draw:
        push bc
        call vdp_wait
        pop bc
        ld a,c
        sub 32
        cp 96
        jr c,ad_g
        xor a                   ; fuori dal set: spazio
ad_g:   ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,arcfont
        add hl,de
        ld (pc_gp),hl
        ld a,(pa_on)
        and 7
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,pa_ramps-8        ; la rampa 1 e' la prima
        add hl,de
        ld (pa_rp),hl
        ld a,(GRPACY)
        ld b,a
        srl a
        ld h,a                  ; H = y / 2
        ld a,b
        rrca
        and 0x80                ; bit 7 di L = y & 1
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
ad_row: ld hl,(pc_gp)
        ld e,(hl)               ; E = riga del glifo (8 rlc la riportano com'era)
        inc hl
        ld (pc_gp),hl
        ld hl,(pa_rp)
        ld d,(hl)               ; D = colore di questa riga
        inc hl
        ld (pa_rp),hl
        ld a,(BAKCLR)
        and 15
        ld c,a                  ; C = sfondo
        ld a,(pa_on)
        rla
        jr c,ad_dr
        call ad_vset
        ld b,4                  ; 8 pixel = 4 byte
ad_4:   rlc e
        ld a,c
        jr nc,ad_4a
        ld a,d
ad_4a:  rlca
        rlca
        rlca
        rlca
        ld h,a
        rlc e
        ld a,c
        jr nc,ad_4b
        ld a,d
ad_4b:  or h
        out (0x98),a
        djnz ad_4
        jr ad_nx
ad_dr:  call ad_vset             ; doppia dimensione: ogni riga due volte, ogni pixel due volte
        call ad_8
        call ad_vset
        call ad_8
ad_nx:  ld hl,pc_n
        dec (hl)
        jp nz,ad_row
        ld a,(pa_on)
        rla
        ld de,8
        jr nc,ad_ad
        ld e,16
ad_ad:  ld hl,(GRPACX)
        add hl,de
        ld (GRPACX),hl
        ret

ad_8:   ld b,8                  ; 8 pixel larghi 2 = 8 byte
ad_8l:  rlc e
        ld a,c
        jr nc,ad_8a
        ld a,d
ad_8a:  ld h,a
        rlca
        rlca
        rlca
        rlca
        or h
        out (0x98),a
        djnz ad_8l
        ret

; indirizzo di scrittura VRAM = pc_ad, poi pc_ad += 128 (riga sotto). Conserva BC, DE.
ad_vset: ld hl,(pc_ad)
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
        out (0x99),a
        push bc
        ld bc,128
        add hl,bc
        pop bc
        ld (pc_ad),hl
        ret

; rampe: un indice di palette per riga del glifo (palette del gioco: 11 giallo, 7 arancio, 12 rosso, 15 bianco, 14/13 azzurro/blu,
; 10 grigio, 9 rosa, 8 viola)
pa_ramps:
        db 11,11,7,7,7,7,12,12          ; PA_FIRE
        db 15,15,14,14,14,14,13,13      ; PA_ICE
        db 15,15,15,15,10,10,10,10      ; PA_CHROME
        db 15,9,9,9,9,8,8,8             ; PA_PINK
        db 3,3,3,3,3,3,3,3              ; PA_DIM (cuori / munizioni mancanti)

        include "arcfont.inc"
