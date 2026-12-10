; menu.asm - schermata iniziale (all'avvio e con F1): creare/continuare la bozza, livelli del server, impostazioni di rete.
mn_sel  equ FBUF+0xB0
mn_n    equ 6

do_menu:
        call hide_cursor
        xor a
        ld (mn_sel),a
        call mn_draw
mn_loop:
        call vwait
        ld bc,mq_t3             ; riga dei tasti che scorre, con i crediti (marquee.asm)
        call seg3_tr
        ld a,8
        ld hl,v_prev8
        call edge
        ld (v_e8),a
        ld a,7
        ld hl,v_prev7
        call edge
        ld (v_e7),a
        bit 7,a                 ; INVIO
        jr nz,mn_go
        ld a,(v_e8)
        bit 0,a                 ; SPAZIO
        jr nz,mn_go
        bit 5,a
        jr nz,mn_up
        bit 6,a
        jr nz,mn_dn
        jr mn_loop
mn_up:  ld a,(mn_sel)
        or a
        jr z,mn_loop
        dec a
        jr mn_mv
mn_dn:  ld a,(mn_sel)
        cp mn_n-1
        jr nc,mn_loop
        inc a
mn_mv:  ld (mn_sel),a
        call mn_items           ; la voce scelta passa ai colori del fuoco
        jr mn_loop
mn_go:  ld a,(mn_sel)
        or a
        jr nz,mg_1
        call do_campaign
        jr mn_back
mg_1:   cp 1
        jr z,mn_exit            ; CREATE LEVELS: si entra nell'editor
        cp 5
        jr nz,mg_2
        ld a,(o_net)            ; PLAYERS: 1 -> 2 -> ONLINE -> 1
        or a
        jr z,mg_p1
        xor a
        ld (o_net),a
        ld (p_two),a
        jr mn_back
mg_p1:  ld a,(p_two)
        or a
        jr nz,mg_p2
        inc a
        ld (p_two),a
        jr mn_back
mg_p2:  ld a,1
        ld (o_net),a            ; online: due giocatori, il partner arriva dalla rete
        jr mn_back
mg_2:   cp 2
        jr nz,mn_set
        call do_browse
        jr mn_back
mn_set: cp 4
        jr z,mn_keys
        call do_netset
mn_back:
        call hide_cursor
        call mn_draw
        jp mn_loop
; REDEFINE KEYS (keys.asm, segmento 2): il record impostazioni della flash in SETREC, la schermata, poi il record si riscrive
mn_keys:
        call load_settings
        ld hl,kr_main
        call k2c
        call ns_append
        jr mn_back
mn_exit:
        call scr_new            ; dissolvenza verso l'editor: la parte in entrata la fa il suo ciclo (edge della riga 7)
        ld a,1
        ld (v_redr),a
        ld (v_dirty),a
        ret

; schermata in stile sala giochi anni 80 (font arcade, arcdraw.asm): riga 1UP / HI-SCORE / 2UP, titolo gia' disegnato col contorno
; (titlebmp.inc, segmento 2), sottotitolo, PUSH SPACE KEY che lampeggia (marquee.asm), voci, riga che scorre in fondo
mn_draw:
        call scr_new            ; dissolvenza tra le schermate (fade.asm)
        call vdp_wait
        ld a,15
        ld (FORCLR),a
        ld a,1
        ld (BAKCLR),a
        di                      ; l'interruzione non deve trovare il segmento 2 al posto dell'SCC
        ld a,2                  ; titolo: segmento 2 nella finestra 8000, copiato riga per riga in VRAM (pagina 0)
        ld (BANKW),a
        ld hl,40*128+(256-TTL_W*2)/4   ; y = 40, centrato
        ld de,ttl_bmp
        ld b,TTL_H
mt_l:   push bc
        ld a,h                  ; indirizzo di scrittura VRAM = HL (R#14 = bit 14-15)
        rlca
        rlca
        and 3
        out (0x99),a
        ld a,0x8E
        out (0x99),a
        ld a,l
        out (0x99),a
        ld a,h
        and 0x3F
        or 0x40
        out (0x99),a
        ex de,hl
        ld bc,TTL_W*256+0x98
        otir
        ex de,hl
        ld bc,128
        add hl,bc
        pop bc
        djnz mt_l
        ld a,SCCMAP
        ld (BANKW),a
        ld hl,mn_txt
mt_t:   ld a,(hl)               ; testi fissi: x, y, colori (pa_on), stringa
        inc a
        jr z,mt_e
        ld e,(hl)
        ld d,0
        ld (GRPACX),de
        inc hl
        ld e,(hl)
        ld (GRPACY),de
        inc hl
        ld a,(hl)
        ld (pa_on),a
        inc hl
        call print_str
        inc hl
        jr mt_t
mt_e:   ld hl,mx_scores         ; punteggi veri (h_sc1, h_hi, h_sc2): summary.asm, segmento 15
        call fx15
        ld a,31
        ld (mq_b),a             ; PUSH SPACE KEY compare al prossimo fotogramma
        call mn_items
        ld a,PA_ICE
        ld (pa_on),a
        ld hl,16
        ld (GRPACX),hl
        ld hl,200
        ld (GRPACY),hl
        ld a,(v_flash)
        or a
        ld hl,s_mfoot
        jr nz,mf_p
        ld hl,s_mnoflash
mf_p:   call print_str
        xor a
        ld (pa_on),a            ; gli altri schermi usano il font normale
        ret

; voci del menu (y = 108 + 14 * voce): la scelta col cursore e la sfumatura del fuoco, le altre azzurre
mn_items:
        ld hl,s_mi0
        ld bc,108               ; B = voce, C = y
mi_l:   call mi_hdr
        ld a,b
        cp mn_n-1
        jr z,mi_pl
        call print_str
        inc hl                  ; oltre il terminatore
        ld a,c
        add a,14
        ld c,a
        inc b
        jr mi_l
mi_pl:  ld hl,s_mpl             ; ultima voce: PLAYERS: 1 / 2 / ONLINE
        call print_str
        ld a,(o_net)
        or a
        ld hl,s_monl
        jr nz,mp_o
        ld a,(p_two)
        add a,'1'
        call print_char
        ld hl,s_mpad
mp_o:   call print_str
        xor a
        ld (pa_on),a
        ret

; colori e cursore della voce B alla riga C; GRPACX pronto per il testo. Conserva BC, HL.
mi_hdr: push hl
        ld a,(mn_sel)
        cp b
        ld a,PA_ICE
        ld d,' '
        jr nz,mh_c
        ld a,PA_FIRE
        ld d,'>'
mh_c:   ld (pa_on),a
        ld l,c
        ld h,0
        ld (GRPACY),hl
        ld hl,56
        ld (GRPACX),hl
        ld a,d
        call print_char
        ld hl,72
        ld (GRPACX),hl
        pop hl
        ret

; testi fissi del menu: x, y, colori (pa_on), stringa (terminato da 0xFF). I punteggi sotto 1UP / HI-SCORE / 2UP li stampa mx_scores
mn_txt: db 28,8,PA_FIRE,"1UP",0
        db 96,8,PA_FIRE,"HI-SCORE",0
        db 204,8,PA_FIRE,"2UP",0
        db 16,72,PA_ICE,"FANTASY PLATFORMER FOR MSX2+",0
        db 0xFF
s_mi0:    db "PLAY THE CAMPAIGN",0
s_mi1:    db "CREATE LEVELS",0
s_mi2:    db "SERVER LEVELS",0
s_mi3:    db "NETWORK SETTINGS",0
s_mi4:    db "REDEFINE KEYS",0
s_mpl:    db "PLAYERS: ",0
s_monl:   db "ONLINE",0
s_mpad:   db "     ",0
s_mfoot:  db "UP/DOWN select  ENTER confirm",0
s_mnoflash: db "NO FLASH - use Yamanooto ROM",0
