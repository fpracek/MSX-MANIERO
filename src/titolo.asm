; titolo.asm - nome del livello (tasto U dell'editor). Segmento 3, finestra A000; ingresso in pagina 1: ask_title (swspr.asm).
; Mostra una schermata di testo con il titolo corrente (o_title, RAM in netonline.asm; vuoto alla conferma = "Draft"); si digita (max 15
; caratteri), BS cancella, INVIO conferma, ESC annulla. Uscita: v_tres = 0 confermato, 1 annullato. Il titolo finisce nel blob
; (intestazione, byte 8..23) e quindi nell'elenco dei livelli del server.
ask_title_i:
        call hide_cursor
        call scr_new            ; dissolvenza tra le schermate (fade.asm)
        ld a,15
        ld (FORCLR),a
        ld a,1
        ld (BAKCLR),a
        ld hl,8
        ld (GRPACX),hl
        ld hl,6
        ld (GRPACY),hl
        ld hl,at_s1
        call print_str
        ld hl,8
        ld (GRPACX),hl
        ld hl,90
        ld (GRPACY),hl
        ld hl,at_s2
        call print_str
        ld hl,8
        ld (GRPACX),hl
        ld hl,106
        ld (GRPACY),hl
        ld hl,at_s3
        call print_str
        ld hl,8
        ld (GRPACX),hl
        ld hl,122
        ld (GRPACY),hl
        ld hl,at_s4
        call print_str
        ld hl,ns_prev           ; i tasti gia' premuti all'ingresso non contano
        ld de,ns_prev+1
        ld bc,5
        ld (hl),0xFF
        ldir
        call at_show
at_loop:
        call vwait
        ld a,8
        ld hl,v_prev8
        call edge
        ld (v_e8),a
        ld a,7
        ld hl,v_prev7
        call edge
        ld (v_e7),a
        bit 2,a                 ; ESC
        jr nz,at_esc
        bit 7,a                 ; INVIO
        jr nz,at_ok
        bit 5,a                 ; BS
        jr nz,at_bs
        ld a,(v_e8)
        ld b,' '
        bit 0,a                 ; SPAZIO
        jr nz,at_add
        call ns_scan
        or a
        jr z,at_loop
        cp 33
        jr c,at_loop
        cp 127
        jr nc,at_loop
        ld b,a
at_add: ld hl,o_title
        call strlen
        cp 15
        jr nc,at_loop
        ld e,a
        ld d,0
        add hl,de
        ld (hl),b
        inc hl
        ld (hl),0
        call at_show
        jr at_loop
at_bs:  ld hl,o_title
        call strlen
        or a
        jr z,at_loop
        dec a
        ld e,a
        ld d,0
        add hl,de
        ld (hl),0
        call at_show
        jr at_loop
at_ok:  ld a,(o_title)
        or a
        call z,at_def
        xor a
        jr at_end
at_esc: ld a,1
at_end: ld (v_tres),a
        ld a,1
        ld (v_redr),a
        ld (v_dirty),a
        ld a,(v_tres)           ; i flag tornano al chiamante attraverso il trampolino: NZ = annullato
        or a
        ret

at_def: ld hl,at_dflt           ; titolo vuoto -> "Draft"
        ld de,o_title
        ld bc,6
        ldir
        ret

at_show:
        ld hl,8
        ld (GRPACX),hl
        ld hl,50
        ld (GRPACY),hl
        ld hl,o_title
        call print_str
        ld a,'_'
        call print_char
        ld a,' '
        jp print_char

at_s1:  db "LEVEL NAME",0
at_s2:  db "Name, 15 characters max",0
at_s3:  db "ENTER publish  ESC cancel",0
at_s4:  db "(empty = Draft)",0
at_dflt: db "Draft",0
