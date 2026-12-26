; campaign.asm - i livelli fissi (cp_n) della campagna, sempre presenti nella ROM (segmento 6, tools/make_levels.py).
; Directory: byte 0 = numero di livelli, poi voci da 20 byte: offset(2), lunghezza(2), titolo(16).
; Si giocano come i livelli scaricati (play_foreign): non toccano il lavoro dell'editor.
CAMPSEG equ 6
cp_n    equ 5
cp_sel  equ FBUF+0xB1
cp_done equ FBUF+0xB2           ; 2 byte: bit i = livello i superato (solo in questa sessione)

do_campaign:
        ld hl,0
        ld (lb_sid),hl          ; livelli della campagna (non del server)
        call hide_cursor
        ld a,(p_ring)
        or a
        jp z,cp_nov             ; i livelli alti (scorrimento verticale, HUD) richiedono il V9958
        ld a,(o_net)
        or a
        jr z,cp_off
        call NETRT+9            ; online: connessione e stanza
        or a
        ret nz
        ld a,(o_slot)
        or a
        jr z,cp_off             ; slot 0 = host: sceglie il livello
        jr cp_guest
cp_off: xor a
        ld (cp_sel),a
        call cp_draw
cp_loop:
        call vwait
        ld a,8
        ld hl,v_prev8
        call edge
        ld (v_e8),a
        ld a,7
        ld hl,v_prev7
        call edge
        ld (v_e7),a
        bit 2,a                 ; ESC: indietro
        jr nz,cp_esc
        bit 7,a                 ; INVIO
        jr nz,cp_play
        bit 3,a                 ; TAB: classifica del livello selezionato
        jp nz,cp_tab
        ld a,(v_e8)
        bit 0,a                 ; SPAZIO
        jr nz,cp_play
        bit 5,a
        jr nz,cp_up
        bit 6,a
        jr nz,cp_dn
        jr cp_loop
cp_up:  ld a,(cp_sel)
        or a
        jr z,cp_loop
        ld e,0xFF
        jr cp_mv
cp_dn:  ld a,(cp_sel)
        cp cp_n-1
        jr nc,cp_loop
        ld e,1
cp_mv:  ld a,(cp_sel)
        add a,e
        ld (cp_sel),a
        call cp_list            ; la voce scelta passa ai colori del fuoco
        jr cp_loop

cp_esc: ld a,(o_net)
        or a
        ret z
        jp NETRT+15             ; online: chiude la sessione UDP

cp_guest:
        call NETRT+21           ; ospite: attende il livello scelto dall'host (cp_sel)
        or a
        jr z,cp_pl0
        jp NETRT+15
cp_play:
        ld hl,cp_gate_x         ; livello bloccato se il precedente non e' superato (msg32.asm): avviso e ritorno all'elenco
        call fx32
        dec c
        jp z,cp_a0
        ld a,(o_net)
        or a
        jr z,cp_pl0
        ld a,(cp_sel)
        call NETRT+18           ; host: il partner parte (START/ACK)
        or a
        jr nz,cp_again
cp_pl0: ld a,CAMPSEG
        ld (0xB000),a
        ld hl,0xA001            ; voce della directory
        ld a,(cp_sel)
        or a
        jr z,cpp_e
        ld de,20
cpp_l:  add hl,de
        dec a
        jr nz,cpp_l
cpp_e:  ld e,(hl)
        inc hl
        ld d,(hl)
        inc hl
        ld c,(hl)
        inc hl
        ld b,(hl)
        ld (n_glen),bc
        ld hl,0xA000
        add hl,de
        ld de,REC
        ldir                    ; il blob va in REC, poi come un livello scaricato
        xor a
        call story              ; cartello del capitolo (al primo livello anche l'introduzione)
        call play_foreign
        ld a,(p_win)
        or a
        jr z,cp_again
        ld a,(cp_sel)           ; superato: segna il livello
        ld b,a
        ld hl,1
        or a
        jr z,cpd_s
cpd_l:  add hl,hl
        djnz cpd_l
cpd_s:  ld a,(cp_done)
        or l
        ld (cp_done),a
        ld a,(cp_done+1)
        or h
        ld (cp_done+1),a
        call cp_save            ; i progressi restano nella flash (record impostazioni)
        xor a
        call lb_call            ; risultato (tempo, oggetti, vite perse) e invio alla classifica
        ld a,1
        call story              ; finale (solo dopo l'ultimo livello)
cp_again:
        ld a,(o_net)
        or a
        jr z,cp_a0
        ld a,(o_lost)
        or a
        jr nz,cp_lost
        ld a,(o_slot)
        or a
        jp nz,cp_guest          ; l'ospite aspetta il livello successivo dell'host
cp_a0:  call hide_cursor
        call cp_draw
        jp cp_loop

cp_lost:
        call NETRT+15           ; partner scomparso: messaggio e ritorno al menu
        call scr_new
        ld hl,16
        ld (GRPACX),hl
        ld hl,90
        ld (GRPACY),hl
        ld hl,s_cplost
        call print_str
cl_w:   ei
        halt
        ld a,7
        ld hl,v_prev7
        call edge
        and 0x84                ; ESC o INVIO
        jr z,cl_w
        ret
s_cplost: db "Connection lost - ENTER",0
s_otitle: db "ONLINE - 2 PLAYERS",0
s_oconn:  db "Connecting to the server...      ",0
s_owait:  db "ROOM ",0
s_owait2: db " - waiting for player 2 (LEFT/RIGHT: room)  ",0
s_oready: db "Player 2 is here!                ",0
s_ofull:  db "Room is full - ESC/ENTER          ",0
s_otmo:   db "Server not answering - ESC/ENTER ",0
s_oerr:   db "No UNAPI network card - ESC/ENTER",0
s_ostart: db "Waiting for player 2...",0
s_oguest: db "Waiting for the host to pick a level",0

cp_y:   ld b,a                  ; y = 22 + indice*14 -> GRPACY
        ld a,22
        ld d,b
        inc d
cy_l:   dec d
        jr z,cy_d
        add a,14
        jr cy_l
cy_d:   ld l,a
        ld h,0
        ld (GRPACY),hl
        ret

cp_tab: ld a,0x80             ; (il livello lo ricava lb_i da cp_sel)
        call lb_call
        jp cp_a0

cp_draw:
        call scr_new            ; dissolvenza tra le schermate (fade.asm)
        ld a,CAMPSEG
        ld (0xB000),a
        ld a,15
        ld (FORCLR),a
        ld a,1
        ld (BAKCLR),a
        ld a,PA_FIRE            ; font arcade come il menu (arcdraw.asm)
        ld (pa_on),a
        ld hl,52                ; titolo centrato
        ld (GRPACX),hl
        ld hl,6
        ld (GRPACY),hl
        ld hl,s_cptitle
        call print_str
        call cp_list
        ld a,PA_ICE
        ld (pa_on),a
        ld hl,8
        ld (GRPACX),hl
        ld hl,176
        ld (GRPACY),hl
        ld hl,s_cph1
        call print_str
        ld hl,8
        ld (GRPACX),hl
        ld hl,190
        ld (GRPACY),hl
        ld hl,s_cph2
        call print_str
        xor a
        ld (pa_on),a            ; gli altri schermi usano il font normale
        ret

; elenco dei livelli: la scelta col cursore e i colori del fuoco, le altre azzurre
cp_list:
        ld a,CAMPSEG
        ld (0xB000),a
        ld b,0
cd_l:   push bc
        ld a,(cp_sel)
        cp b
        ld a,PA_ICE
        jr nz,cd_k
        ld a,PA_FIRE
cd_k:   ld (pa_on),a
        ld a,b
        call cp_y
        pop bc
        push bc
        ld hl,8
        ld (GRPACX),hl
        ld a,(cp_sel)
        cp b
        ld a,' '
        jr nz,cd_m
        ld a,'>'
cd_m:   call print_char
        pop bc
        push bc
        ld hl,24                ; numero
        ld (GRPACX),hl
        ld l,b
        ld h,0
        inc hl
        call printdec16
        ld hl,56
        ld (GRPACX),hl
        pop bc
        push bc
        ld hl,0xA001+4          ; titolo della voce B
        ld de,20
        ld a,b
        or a
        jr z,cd_t
cd_p:   add hl,de
        dec a
        jr nz,cd_p
cd_t:   ld b,16
cd_c:   ld a,(hl)
        or a
        jr z,cd_e
        push hl
        push bc
        call print_char
        pop bc
        pop hl
        inc hl
        djnz cd_c
cd_e:   pop bc
        push bc
        ld a,b                  ; superato? bit B di cp_done
        ld hl,(cp_done)
        cp 8
        jr c,cd_b
        sub 8
        ld l,h
cd_b:   ld b,a
        inc b
        ld a,l
cd_r:   rrca
        djnz cd_r
        jr nc,cd_n
        ld hl,216
        ld (GRPACX),hl
        ld hl,s_cpdone
        call print_str
cd_n:   pop bc
        inc b
        ld a,b
        cp cp_n
        jp nz,cd_l
        xor a
        ld (pa_on),a
        ret

; MSX2 (V9938): la campagna usa sprite software e scorrimento hardware, solo V9958
cp_nov: ld hl,p_clear
        call vdp_cmd
        ld a,15
        ld (FORCLR),a
        ld a,1
        ld (BAKCLR),a
        ld hl,8
        ld (GRPACX),hl
        ld hl,80
        ld (GRPACY),hl
        ld hl,s_nov1
        call print_str
        ld hl,8
        ld (GRPACX),hl
        ld hl,96
        ld (GRPACY),hl
        ld hl,s_nov2
        call print_str
cn_w:   call vwait
        ld a,7
        call readrow
        and 0x84                ; ESC o INVIO (premuti = 0)
        cp 0x84
        jr z,cn_w
        ret
s_nov1: db "The campaign needs an MSX2+",0
s_nov2: db "(V9958). Press ESC.",0
s_cptitle: db "CAMPAIGN - ",'0'+cp_n," LEVELS",0
s_cpdone:  db "[X]",0
s_cph1:    db "UP/DOWN select  ENTER play",0
s_cph2:    db "ESC back  [X] = cleared",0

; il record impostazioni piu' recente + i progressi (SETREC+0x52/53) come nuovo record
cp_save:
        ld a,(v_flash)
        or a
        ret z
        call load_settings
        ret c                   ; nessun record impostazioni: niente da aggiornare
        ld a,(cp_done)
        ld (SETREC+0x52),a
        ld a,(cp_done+1)
        ld (SETREC+0x53),a
        jp ns_append

; all'avvio: legge i progressi dal record impostazioni
cp_load:
        xor a
        ld (cp_done),a
        ld (cp_done+1),a
        call load_settings
        jr c,cl_k
        ld a,(SETREC+0x52)
        ld (cp_done),a
        ld a,(SETREC+0x53)
        ld (cp_done+1),a
cl_k:   ld hl,kr_boot           ; tasti del giocatore 1: quelli salvati o i predefiniti (keys.asm)
        jp k2c
