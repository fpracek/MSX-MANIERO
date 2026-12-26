; netscore.asm - classifica per livello: risultato dopo la vittoria (con invio al server) e tabella dei migliori.
; Vive nel segmento 15 (finestra A000) e si esegue in RAM a REC, caricato da lb_i (hud.asm). Chiama le routine UNAPI del modulo
; di rete residente (hdr, txn, n_open, n_close) e le routine di stampa della pagina 1. Protocollo: net/server/scores.py.
;
; Ingresso (REC): lb_lvl = livello (0x8000 | indice della campagna), lb_act = 0 risultato / 1 solo classifica / 2 ticket / 3 invio.
; Dopo la vittoria lb_i chiama prima l'azione 3 (invio senza toccare lo schermo: il server confronta il tempo con il suo orologio, quindi
; non si puo' aspettare che il giocatore chiuda il riepilogo), poi il riepilogo, poi l'azione 0 SENZA ricaricare il modulo: l'esito
; (lbm_res, lbm_rb) e la sessione di rete (lbm_opened, lbm_net) restano nelle variabili qui in fondo.
; Statistiche della partita: r_t (fotogrammi), r_it (oggetti), r_dt (vite perse), raccolte da hud.asm.
; Punti (calcolati dal server): 5000 + 100 a oggetto - 400 a vita persa - 5 a secondo.
NETSEG  equ 15
        disp REC
lbm_start:
        ei
        ld a,(lb_act)
        cp 2
        jp z,lbm_tick           ; all'avvio del livello: solo il ticket, lo schermo non si tocca
        cp 3
        jp z,lbm_send           ; appena vinto: invio della corsa, lo schermo non si tocca
        call hide_cursor        ; gli sprite del gioco (striscia blu dell'HUD) non devono restare
        call scr_new            ; dissolvenza tra le schermate (fade.asm)
        ld a,15
        ld (FORCLR),a
        ld a,1
        ld (BAKCLR),a
        xor a
        ld (lbm_pg),a
        ld a,(lb_act)
        or a
        jp nz,lbm_view

; ---- risultato della partita
        ld a,6
        ld hl,s_clear
        call o_msg
        call lbm_time
        ld a,24
        ld hl,s_time
        call o_msg
        ld a,(lbm_min)
        call print_num2
        ld a,':'
        call print_char
        ld a,(lbm_sec)
        call print_num2
        ld a,'.'
        call print_char
        ld a,(lbm_ten)
        add a,'0'
        call print_char
        ld a,36
        ld hl,s_items
        call o_msg
        ld a,(r_it)
        call lbm_byte
        ld a,48
        ld hl,s_lives
        call o_msg
        ld a,(r_dt)
        call lbm_byte
        call fade_in            ; visibile prima di usare la rete
        ld a,(lbm_res)          ; esito dell'invio (azione 3)
        cp LR_USER
        jr nz,lbm_cred
        ld a,66
        ld hl,s_nouser
        call o_msg
        ld a,76
        ld hl,s_nouser2
        call o_msg
        call lbm_open            ; la tabella si puo' vedere anche senza utente
        jr z,lbm_tab
        jr lbm_wait
lbm_cred:
        cp LR_NET
        jr z,lbm_nonet
        call lbm_show
        jr lbm_tab
lbm_nonet:
        ld a,66
        ld hl,s_nonet
        call o_msg
        jr lbm_wait              ; senza rete niente tabella
lbm_view:
        ld a,6
        ld hl,s_title
        call o_msg
        ld hl,(lb_lvl)
        bit 7,h
        jr nz,lv_c
        ld hl,s_slvl            ; livello del server: "SERVER LEVEL <id>"
        call print_str
        ld hl,(lb_lvl)
        jr lv_p
lv_c:   ld hl,s_lvl
        call print_str
        ld a,(lb_lvl)           ; campagna: indice + 1
        inc a
        ld l,a
        ld h,0
lv_p:   call printdec16
        call fade_in            ; visibile prima di usare la rete
        call lbm_open
        jr nz,lbm_nonet2
lbm_tab: ld a,(lbm_net)           ; lbm_net = 0: la rete non e' stata aperta
        or a
        jr z,lbm_wait
        ld a,96
        ld (lbm_ty),a
        ld a,(lb_act)
        or a
        jr z,lbm_t1
        ld a,22
        ld (lbm_ty),a
lbm_t1:  call lbm_page
        jr lbm_keys
lbm_nonet2:
        ld a,40
        ld hl,s_nonet
        call o_msg

; ---- attesa tasti: ESC/INVIO esce, sinistra/destra cambia pagina
lbm_wait:
lbm_keys:
        ei
        halt
        ld a,8
        ld hl,v_prev8
        call edge
        ld b,a
        ld a,7
        ld hl,v_prev7
        push bc
        call edge
        pop bc
        and 0x84                ; ESC o INVIO
        jr nz,lbm_exit
        ld a,(lbm_net)
        or a
        jr z,lbm_keys
        bit 4,b                 ; sinistra
        jr z,lbm_nl
        ld a,(lbm_pg)
        or a
        jr z,lbm_keys
        dec a
        ld (lbm_pg),a
        call lbm_page
        jr lbm_keys
lbm_nl:  bit 7,b                 ; destra
        jr z,lbm_keys
        ld a,(lbm_pg)
        inc a
        ld e,a
        ld d,0
        ld hl,(lbm_tot)          ; pagine da 8 voci: c'e' una pagina successiva se (pg+1)*8 < totale
        ld a,e
        add a,a
        add a,a
        add a,a
        ld c,a
        ld b,0
        or a
        sbc hl,bc
        jr z,lbm_keys
        jr c,lbm_keys
        ld a,e
        ld (lbm_pg),a
        call lbm_page
        jr lbm_keys
lbm_exit:
        ld a,(lbm_opened)        ; chiude solo la sessione aperta qui (online la tiene la partita)
        or a
        call nz,n_close
        ei
        ret

; A = 0..255 -> decimale
lbm_byte:
        ld l,a
        ld h,0
        jp printdec16

; ---- rete: A = 0 (Z) ok. Online la sessione e' gia' aperta dalla partita.
lbm_open:
        ei
        ld a,(o_net)
        or a
        jr nz,no_have
        call n_open
        ld (lbm_err),a          ; codice di n_open (1 niente UNAPI, 2 DNS, 3 UDP)
        or a
        ret nz
        ld a,1
        ld (lbm_opened),a
no_have:
        ld a,1
        ld (lbm_net),a
        xor a
        ret

lbm_fill:                       ; A = codice richiesta -> TXBUF: op rid user12 key16 level2 cat1 room1
        call hdr
        ld hl,SETREC+0x36       ; utente
        ld de,TXBUF+2
        ld bc,12
        ldir
        ld hl,SETREC+0x42       ; chiave
        ld bc,16
        ldir
        ld hl,(lb_lvl)
        ld (TXBUF+30),hl
        ld a,(o_net)
        or a
        ld a,3                  ; coppia online
        jr nz,nsb_c
        ld a,(p_two)
        or a
        ld a,2                  ; due giocatori sullo stesso computer
        jr nz,nsb_c
        ld a,1
nsb_c:  ld (TXBUF+32),a
        ld a,(o_room)
        ld (TXBUF+33),a
        ret

; ---- all'avvio del livello: ticket che certifica il tempo (il server annota l'ora). Silenzioso; senza utente o rete lb_tk = 0
lbm_tick:
        xor a
        ld (lbm_opened),a
        ld hl,0
        ld (lb_tk),hl
        ld (lb_tk+2),hl
        ld a,(SETREC+0x36)
        or a
        jr z,lt_end
        call lbm_open
        jr nz,lt_end
        ld a,0x22
        call lbm_fill
        ld bc,34
        call txn
        or a
        jr nz,lt_close
        ld a,(RXBUF+2)
        or a
        jr nz,lt_close
        ld hl,RXBUF+3
        ld de,lb_tk
        ld bc,4
        ldir
lt_close:
        ld a,(lbm_opened)
        or a
        call nz,n_close
lt_end: di
        ret

; ---- appena vinto: invia la corsa senza toccare lo schermo. Esito in lbm_res: stato del server (0 = ok, piazzamento in lbm_rb) o LR_xxx
LR_USER equ 0xFC                ; nessun utente nelle impostazioni
LR_NET  equ 0xFD                ; rete non disponibile
LR_TICK equ 0xFE                ; nessun ticket di avvio
LR_TMO  equ 0xFF                ; il server non risponde (e' il codice di txn)
lbm_send:
        xor a
        ld (lbm_opened),a
        ld (lbm_net),a
        call lbm_time           ; (lbm_hz)
        call lbm_subm
        ld (lbm_res),a
        di                      ; come all'uscita dalla partita
        ret
lbm_subm:
        ld a,(SETREC+0x36)      ; utente delle impostazioni di rete
        or a
        ld a,LR_USER
        ret z
        call lbm_open           ; la sessione resta aperta fino all'uscita dalla schermata del risultato
        ld a,LR_NET
        ret nz
        ld hl,(lb_tk)           ; senza ticket di avvio il tempo non e' certificabile
        ld a,h
        or l
        ld hl,(lb_tk+2)
        or h
        or l
        ld a,LR_TICK
        ret z
        ld a,0x20
        call lbm_fill
        ld a,(lbm_hz)
        ld (TXBUF+34),a
        ld hl,(r_t)
        ld (TXBUF+35),hl
        ld a,(r_it)
        ld (TXBUF+37),a
        ld a,(r_dt)
        ld (TXBUF+38),a
        ld hl,lb_tk             ; il ticket vale una volta sola
        ld de,TXBUF+39
        ld bc,4
        ldir
        ld hl,0
        ld (lb_tk),hl
        ld (lb_tk+2),hl
        ld bc,43
        call txn
        or a
        ret nz                  ; LR_TMO
        ld hl,RXBUF+3
        ld de,lbm_rb
        ld bc,7
        ldir
        ld a,(RXBUF+2)
        ret

; ---- mostra l'esito dell'invio
lbm_show:
        ld a,(lbm_res)
        or a
        jr nz,nsb_st
        ld a,66
        ld hl,s_rank
        call o_msg
        ld hl,(lbm_rb)
        call printdec16
        ld hl,s_of
        call print_str
        ld hl,(lbm_rb+2)
        call printdec16
        ld hl,s_sp
        call print_str
        ld a,(lbm_rb+6)
        or a
        ld hl,s_blank8
        jr z,nsb_b
        ld hl,s_best
nsb_b:  call print_str
        ld a,76
        ld hl,s_score
        call o_msg
        ld hl,(lbm_rb+4)
        call printdec16
        ld hl,s_pts
        jp print_str
nsb_st: cp LR_TMO
        ld hl,s_tmo
        jr z,nsb_m
        cp LR_TICK
        ld hl,s_nocert
        jr z,nsb_m
        cp 1
        ld hl,s_auth
        jr z,nsb_m
        cp 11
        ld hl,s_short
        jr z,nsb_m
        cp 12
        ld hl,s_notk
        jr z,nsb_m
        cp 13
        ld hl,s_tmis
        jr z,nsb_m
        ld hl,s_refused
nsb_m:  ld a,66
        jp o_msg

; ---- una pagina della tabella: richiesta (livello, categoria, pagina) e disegno di 8 righe
lbm_page:
        ld a,0x21
        call hdr
        ld hl,(lb_lvl)
        ld (TXBUF+2),hl
        ld a,(o_net)
        ld b,a
        ld a,(p_two)
        or b
        ld a,1                  ; classifica dei soli
        jr z,np_c
        ld a,2                  ; classifica delle coppie
np_c:   ld (TXBUF+4),a
        ld a,(lbm_pg)
        ld (TXBUF+5),a
        ld bc,6
        call txn
        or a
        jr nz,np_err
        ld a,(RXBUF+2)
        or a
        jr nz,np_err
        ld hl,(RXBUF+3)
        ld (lbm_tot),hl
        ld a,(RXBUF+5)
        ld (lbm_cnt),a
        ld a,(lbm_ty)
        ld hl,s_head
        call o_msg
        ld a,(lbm_ty)
        add a,100               ; piede: sotto le 8 righe
        ld hl,s_foot
        call o_msg
        ld hl,RXBUF+6
        ld a,(lbm_ty)
        add a,10
        ld (lbm_y),a
        ld a,(lbm_pg)
        add a,a
        add a,a
        add a,a
        ld (lbm_rk),a            ; posizione della prima riga - 1
        ld b,8
np_row: push bc
        ld a,8
        sub b
        ld c,a                  ; C = indice di riga 0..7
        ld a,(lbm_cnt)
        cp c
        jr z,np_blank
        jr c,np_blank
        call lbm_row             ; HL = record, avanza di 19 byte
        jr np_next
np_blank:
        ld a,(lbm_y)
        ld hl,s_blankrow
        call o_msg
np_next:
        ld a,(lbm_y)
        add a,10
        ld (lbm_y),a
        pop bc
        djnz np_row
        ret
np_err: ld a,(lbm_ty)
        add a,10
        ld hl,s_noboard
        jp o_msg

; HL = record (name12 points2 min sec ten items deaths); disegna a y = lbm_y e avanza HL di 19
lbm_row: push hl
        ld a,(lbm_y)
        ld hl,s_blankrow        ; cancella la riga
        call o_msg
        ld a,(lbm_rk)
        inc a
        ld (lbm_rk),a
        ld l,a
        ld h,0
        ld a,(lbm_y)
        call lbm_atx             ; x = 8
        call printdec16
        pop hl
        push hl
        ld de,lbm_nm
        ld bc,12
        ldir
        xor a
        ld (de),a
        ld hl,32
        call lbm_at
        ld hl,lbm_nm
        call print_str
        pop hl
        ld de,12
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        push hl
        ex de,hl
        ld de,136
        call lbm_atde
        call printdec16
        pop hl
        ld c,(hl)               ; minuti
        inc hl
        ld b,(hl)               ; secondi
        inc hl
        push hl
        push bc
        ld de,176
        call lbm_atde
        pop bc
        push bc
        ld l,c
        ld h,0
        call printdec16
        ld a,':'
        call print_char
        pop bc
        ld a,b
        call print_num2
        pop hl
        inc hl                  ; decimi: non mostrati
        ld a,(hl)
        inc hl
        push hl
        push af
        ld de,216
        call lbm_atde
        pop af
        call lbm_byte
        pop hl
        ld a,(hl)
        inc hl
        push hl
        push af
        ld de,240
        call lbm_atde
        pop af
        call lbm_byte
        pop hl
        ret
lbm_atx: ld (GRPACY),a           ; A = y, x = 8 (non tocca HL/DE/BC)
        xor a
        ld (GRPACY+1),a
        ld (GRPACX+1),a
        ld a,8
        ld (GRPACX),a
        ret
lbm_at:  ld a,(lbm_y)             ; HL = x, y = lbm_y
        ld (GRPACY),a
        xor a
        ld (GRPACY+1),a
        ld (GRPACX),hl
        ret
lbm_atde:
        ld a,(lbm_y)             ; DE = x
        ld (GRPACY),a
        xor a
        ld (GRPACY+1),a
        ld (GRPACX),de
        ret

; ---- tempo di gioco: r_t fotogrammi -> lbm_min:lbm_sec.lbm_ten (50 o 60 Hz secondo il BIOS: bit 7 di 002BH = 50 Hz)
lbm_time:
        ld a,(0x002B)
        rlca
        ld a,50
        jr c,nt_h
        ld a,60
nt_h:   ld (lbm_hz),a
        ld c,a
        ld hl,(r_t)
        ld de,0
nt_l:   ld a,h
        or a
        jr nz,nt_s
        ld a,l
        cp c
        jr c,nt_e
nt_s:   ld a,l
        sub c
        ld l,a
        jr nc,nt_n
        dec h
nt_n:   inc de
        jr nt_l
nt_e:   ld a,c                  ; fotogrammi residui (L) -> decimi: L/5 a 50 Hz, L/6 a 60 Hz
        cp 50
        ld c,5
        jr z,nt_d
        ld c,6
nt_d:   ld b,0
nt_t:   ld a,l
        cp c
        jr c,nt_f
        sub c
        ld l,a
        inc b
        jr nt_t
nt_f:   ld a,b
        ld (lbm_ten),a
        ex de,hl                ; HL = secondi totali
        ld b,0
nt_m:   ld a,h
        or a
        jr nz,nt_ms
        ld a,l
        cp 60
        jr c,nt_z
nt_ms:  ld de,60
        or a
        sbc hl,de
        inc b
        jr nt_m
nt_z:   ld a,l
        ld (lbm_sec),a
        ld a,b
        ld (lbm_min),a
        ret

s_clear:   db "LEVEL CLEARED!",0
s_time:    db "Time        ",0
s_items:   db "Items       ",0
s_lives:   db "Lives lost  ",0
s_title:   db "LEADERBOARD - ",0
s_lvl:     db "LEVEL ",0
s_slvl:    db "SERVER LEVEL ",0
s_nocert:  db "No certified start - not ranked",0
s_notk:    db "Run not certified (no ticket)  ",0
s_tmis:    db "Time does not match the clock ",0
s_nouser:  db "Set your user name and key in  ",0
s_nouser2: db "NETWORK SETTINGS to join the ranking",0
s_nonet:   db "Network not available          ",0
s_tmo:     db "Server not answering           ",0
s_auth:    db "Wrong user/key in net settings ",0
s_short:   db "Run too short - not ranked     ",0
s_refused: db "Server refused the score       ",0
s_rank:    db "Rank ",0
s_of:      db " of ",0
s_sp:      db "   ",0
s_best:    db "NEW BEST",0
s_blank8:  db "        ",0
s_score:   db "Score ",0
s_pts:     db " points        ",0
s_noboard: db "No ranking available        ",0
s_head:    db "#  NAME         PTS  TIME I  L",0
s_foot:    db "LEFT/RIGHT page  ESC/ENTER exit",0
s_blankrow: db "                              ",0
; variabili (in RAM, come il resto del modulo)
lbm_pg:     db 0
lbm_err:    db 0
lbm_opened: db 0
lbm_net:    db 0
lbm_ty:     db 0
lbm_y:      db 0
lbm_rk:     db 0
lbm_cnt:    db 0
lbm_hz:     db 50
lbm_min:    db 0
lbm_sec:    db 0
lbm_ten:    db 0
lbm_tot:    dw 0
lbm_res:    db LR_NET               ; esito dell'invio
lbm_rb:     ds 7                    ; risposta del server: piazzamento (2), totale (2), punti (2), nuovo record (1)
lbm_nm:     ds 13
netscore_end:
        ent
NETSC_LEN equ netscore_end-lbm_start
