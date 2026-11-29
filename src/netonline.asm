; netonline.asm - gioco in due da remoto (relay sul server). Incluso da netpub.asm: gira in RAM (NETRT), perche' chiama UNAPI.
;
; Lockstep con ritardo di OD fotogrammi: ogni macchina simula entrambi gli eroi; a ogni fotogramma manda i propri tasti
; (con gli ultimi 8 ridondanti) e usa quelli del fotogramma f-OD, aspettando se non sono ancora arrivati.
; Lo slot 0 (host) e' l'eroe 1, lo slot 1 l'eroe 2. Il bit 1 dei tasti = "esco" (ESC): vale per entrambi allo stesso fotogramma.
; Pacchetti: INPUT = 11 room slot fr_lo fr_hi n in[n] (il server lo inoltra come 93 slot fr_lo fr_hi n in[n]);
; fr = 0xFFFF START (in[0] = livello), 0xFFFE ACK.
OD      equ 5
o_lbuf  equ 0xE280               ; 3 anelli da 64 byte (liberi tra SETREC e NETRT): tasti locali, tasti del partner, etichette
o_rbuf  equ 0xE2C0
o_rtag  equ 0xE300

net_o_lobby:
        call hide_cursor
        ld hl,p_clear
        call vdp_cmd
        ld a,15
        ld (FORCLR),a
        ld a,1
        ld (BAKCLR),a
        ld a,6
        ld hl,s_otitle
        call o_msg
        ld a,40
        ld hl,s_oconn
        call o_msg
        xor a
        ld (o_lost),a
        ei
        call n_open
        or a
        jp nz,ol_err
ol_join:
        ld a,0x10
        call hdr
        ld a,(o_room)
        ld (TXBUF+2),a
        ld bc,3
        call txn
        or a
        jp nz,ol_tmo
        ld a,(RXBUF+2)
        or a
        jr nz,ol_full
        ld a,(RXBUF+3)
        ld (o_slot),a
        ld a,(RXBUF+4)
        cp 2
        jr nc,ol_ready
        ld a,40
        ld hl,s_owait
        call o_msg
        ld a,(o_room)
        add a,'0'
        call print_char
        ld hl,s_owait2
        call print_str
        ld a,60
ol_k:   ld (o_t),a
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
        bit 2,a                 ; ESC
        jr nz,ol_esc
        bit 4,b                 ; sinistra: stanza precedente
        jr z,ol_r
        ld a,(o_room)
        cp 1
        jr z,ol_r
        dec a
        ld (o_room),a
        jr ol_join
ol_r:   bit 7,b                 ; destra: stanza successiva
        jr z,ol_n
        ld a,(o_room)
        cp 9
        jr z,ol_n
        inc a
        ld (o_room),a
        jr ol_join
ol_n:   ld a,(o_t)
        dec a
        jr nz,ol_k
        jp ol_join
ol_ready:
        ld a,40
        ld hl,s_oready
        call o_msg
        call net_o_reset
        di
        xor a
        ret
ol_full: ld hl,s_ofull
        jr ol_e
ol_tmo: ld hl,s_otmo
        jr ol_e
ol_err: ld hl,s_oerr
ol_e:   ld a,40
        call o_msg
ol_w:   ei
        halt
        ld a,7
        ld hl,v_prev7
        call edge
        and 0x84                ; ESC o INVIO
        jr z,ol_w
ol_esc: call n_close
        di
        ld a,1
        ret

; A = y, HL = testo (terminato da 0) -> a x = 8
o_msg:  ld e,a
        ld d,0
        ld (GRPACY),de
        ld de,8
        ld (GRPACX),de
        jp print_str

net_o_close:
        ei
        call n_close
        di
        ret

net_o_reset:
        ld hl,o_lbuf
        ld de,o_lbuf+1
        ld bc,127
        ld (hl),0
        ldir
        ld hl,o_rtag
        ld b,64
        ld c,0
or_t:   ld a,c
        xor 1                   ; tag che non puo' coincidere con nessun fotogramma della propria casella
        ld (hl),a
        inc hl
        inc c
        djnz or_t
        xor a
        ld (o_nf),a
        ld (o_nq),a
        ld (o_run),a
        ld a,OD
        ld (o_warm),a
        ret

; (host) A = livello: manda START finche' il partner non risponde con ACK. A = 0 ok
net_o_start:
        ld (o_lvl),a
        xor a
        ld (o_ack),a
        ld a,120
        ld hl,s_ostart
        call o_msg
        ld hl,300
        ld (o_wt),hl
        ei
os_l:   ld a,0xFF
        call o_sendctl
        halt
        call o_drain
        ld a,(o_ack)
        or a
        jr nz,os_ok
        ld a,7
        ld hl,v_prev7
        call edge
        bit 2,a
        jr nz,os_no
        ld hl,(o_wt)
        dec hl
        ld (o_wt),hl
        ld a,h
        or l
        jr nz,os_l
os_no:  di
        ld a,1
        ret
os_ok:  call net_o_reset
        di
        xor a
        ret

; (ospite) attende START; uscita A = 0 (livello in cp_sel), 1 = ESC
net_o_guest:
        xor a
        ld (o_gst),a
        ld a,120
        ld hl,s_oguest
        call o_msg
        ei
og_l:   halt
        ld a,7
        ld hl,v_prev7
        call edge
        bit 2,a
        jr nz,og_x
        call o_drain
        ld a,(o_gst)
        or a
        jr z,og_l
        ld a,(o_lvl)
        ld (cp_sel),a
        call net_o_reset
        di
        xor a
        ret
og_x:   di
        ld a,1
        ret

; A = fr_lo: pacchetto di controllo (fr_hi = 0xFF, un byte = livello)
o_sendctl:
        ld (TXBUF+3),a
        ld a,0x11
        ld (TXBUF),a
        ld a,(o_room)
        ld (TXBUF+1),a
        ld a,(o_slot)
        ld (TXBUF+2),a
        ld a,0xFF
        ld (TXBUF+4),a
        ld a,1
        ld (TXBUF+5),a
        ld a,(o_lvl)
        ld (TXBUF+6),a
        ld hl,TXBUF
        ld bc,7
        jp net_send

; svuota i datagrammi in arrivo: tasti -> o_rbuf/o_rtag, controlli -> o_gst / o_ack
o_drain:
        ld a,4                  ; al massimo 4 datagrammi per chiamata (la ISR deve restare breve)
        ld (o_dc),a
od_p:   ld a,(o_dc)
        dec a
        ret m
        ld (o_dc),a
        call net_poll2
        ret z
        ld a,(RXBUF)
        cp 0x93
        jr nz,od_p
        ld a,(RXBUF+3)
        cp 0xFF
        jr z,od_ctl
        ld a,(RXBUF+4)
        or a
        jr z,od_p
        cp 9
        jr nc,od_p
        ld b,a
        ld a,(RXBUF+2)
        inc a
        sub b
        ld c,a                  ; primo fotogramma del pacchetto
        ld hl,RXBUF+5
od_i:   ld a,c
        and 63
        ld e,a
        ld d,0
        push hl
        ld a,(hl)
        and 0xF3                ; (solo i tasti e il bit "esco")
        ld hl,o_rbuf
        add hl,de
        ld (hl),a
        ld hl,o_rtag
        add hl,de
        ld (hl),c
        pop hl
        inc hl
        inc c
        djnz od_i
        jr od_p
od_ctl: ld a,(RXBUF+2)
        cp 0xFE
        jr nz,od_st
        ld a,1
        ld (o_ack),a
        jr od_p
od_st:  ld a,(RXBUF+5)
        ld (o_lvl),a
        ld a,1
        ld (o_gst),a
        ld a,0xFE               ; ACK (anche a partita iniziata: il primo ACK puo' essere andato perso)
        call o_sendctl
        jr od_p

; invia il pacchetto dei tasti: 8 tasti fino al fotogramma o_nf
o_send:
        ld hl,TXBUF
        ld (hl),0x11
        inc hl
        ld a,(o_room)
        ld (hl),a
        inc hl
        ld a,(o_slot)
        ld (hl),a
        inc hl
        ld a,(o_lastf)
        ld (hl),a
        inc hl
        ld (hl),0
        inc hl
        ld (hl),8
        inc hl
        ld a,(o_lastf)
        sub 7
        ld c,a
        ld b,8
os_c:   ld a,c
        and 63
        ld e,a
        ld d,0
        push hl
        ld hl,o_lbuf
        add hl,de
        ld a,(hl)
        pop hl
        ld (hl),a
        inc hl
        inc c
        djnz os_c
        ld hl,TXBUF
        ld bc,14
        jp net_send

; chiamata dalla ISR di linea (irq.asm) a fine fotogramma, nella finestra libera fra l'evento 3 (riga 189) e l'evento 0 (riga 7 del
; fotogramma dopo): spedisce i tasti e svuota i datagrammi in arrivo. Le chiamate UNAPI durano 5-10 righe a interrupt disabilitati:
; fatte nel ciclo di gioco ritarderebbero gli eventi dell'HUD (righe blu che sfarfallano).
net_o_tick:
        push af
        push bc
        push de
        push hl
        push ix
        push iy
        ld a,1
        ld (o_isr),a
        ld a,(o_run)
        or a
        call nz,o_send
nt_rx:  call o_drain
        xor a
        ld (o_isr),a
        pop iy
        pop ix
        pop hl
        pop de
        pop bc
        pop af
nt_ret: ret

; in gioco, ogni fotogramma dopo read_inputs: p_in1/p_in2 vengono sostituiti dai tasti sincronizzati
net_o_frame:
        ld a,(p_in1)
        ld hl,p_in2
        or (hl)
        and 0xF1
        ld b,a
        ld a,(o_nq)
        or a
        jr z,of_nq
        set 1,b                 ; ESC: va col tasto; chiude la partita su entrambe le macchine
of_nq:  ld a,(o_nf)
        and 63
        ld e,a
        ld d,0
        ld hl,o_lbuf
        add hl,de
        ld (hl),b
        ld a,(o_nf)
        ld (o_lastf),a          ; da qui la ISR (net_o_tick, 60 volte al secondo) li spedisce al partner
        ld a,1
        ld (o_run),a
        ld hl,2400
        ld (o_wt),hl
of_chk: ld a,(o_warm)
        or a
        jr z,of_need
        dec a
        ld (o_warm),a
        ld bc,0
        jr of_apply
of_need:
        ld a,(o_nf)
        sub OD
        ld c,a                  ; fotogramma richiesto
        and 63
        ld e,a
        ld d,0
        ld hl,o_rtag
        add hl,de
        ld a,(hl)
        cp c
        jr z,of_have
        ei                      ; manca: si aspetta (la ISR spedisce e riceve)
        halt
        ld hl,(o_wt)
        dec hl
        ld (o_wt),hl
        ld a,h
        or l
        jr nz,of_need
        ld a,1                  ; partner scomparso
        ld (p_exit),a
        ld (o_lost),a
        ret
of_have:
        ld hl,o_rbuf
        add hl,de
        ld c,(hl)
        ld hl,o_lbuf
        add hl,de
        ld b,(hl)               ; B = tasti locali ritardati, C = tasti del partner
of_apply:
        ld a,b
        or c
        and 2
        jr z,of_q
        ld a,1
        ld (p_exit),a
of_q:   ld a,b
        and 0xF1
        ld b,a
        ld a,c
        and 0xF1
        ld c,a
        ld a,(o_slot)
        or a
        jr nz,of_s1
        ld a,b
        ld (p_in1),a
        ld a,c
        ld (p_in2),a
        jr of_d
of_s1:  ld a,c
        ld (p_in1),a
        ld a,b
        ld (p_in2),a
of_d:   ld a,(p_in1)
        ld (v_k8),a
        ld hl,o_nf
        inc (hl)
of_log: xor a
        ret

o_net:  db 0                    ; 1 = partita online (impostato dal menu)
o_room: db 1
o_slot: db 0
o_nf:   db 0
o_dc:   db 0
o_isr:  db 0                    ; 1 = dentro la ISR
o_run:  db 0                    ; 1 = o_lastf valido
o_lastf: db 0                   ; ultimo fotogramma con tasti locali registrati
o_nq:   db 0                    ; ESC premuto (lo imposta il ciclo di gioco)
o_warm: db 0
o_lost: db 0
o_lvl:  db 0
o_ack:  db 0
o_gst:  db 0
o_t:    db 0
o_wt:   dw 0
o_title: ds 17                  ; titolo del livello in preparazione (titolo.asm); vuoto = "Draft"
v_tres  equ o_tres
o_tres: db 0
m_exists: db "  Name already used",0     ; (in RAM: la pagina 1 e' piena)

; solo UDP_RCV (senza UDP_STATE): NZ = datagramma in RXBUF
net_poll2:
        ld a,(conn)
        ld b,a
        ld hl,RXBUF
        ld de,0x00FF
        ld a,12
        call ucall
        or a
        jr nz,np2_n
        ld a,1
        or a
        ret
np2_n:  xor a
        ret
