; spike.asm - spike del gioco in due da remoto: misura la latenza reale del percorso MSX -> UNAPI -> server -> (peer) in fotogrammi.
; Fase 1: PING (eco del server), 200 fotogrammi. Fase 2: INPUT inoltrato a un peer che lo rimanda (net/server/relaypeer.py), 300 fotogrammi.
; Risultati in RAM (V = 0xDE00): +0 = 0x55 a fine prova; +1 slot, +2 giocatori; +4/+5 inviati/ricevuti fase 1; +6/+7 fase 2;
; +8/+9 JIFFY trascorsi fase 1/fase 2; istogrammi di RTT (in fotogrammi, 0..15+) a +0x20 (fase 1) e +0x30 (fase 2).
        output "spike.rom"
CHPUT    equ 0x00A2
INITXT   equ 0x006C
EXTBIO   equ 0xFFCA
ARG      equ 0xF847
JIFFY    equ 0xFC9E
V        equ 0xDE00
TXBUF    equ 0xD800
RXBUF    equ 0xD900
SENDJ    equ 0xDC00          ; JIFFY di invio per ogni seq (256 byte)
ROOM     equ 1
        org 0x4000
        db "AB"
        dw start,0,0,0,0,0,0
start:  ld hl,payload
        ld de,0xC000
        ld bc,cl_end-0xC000
        ldir
        jp 0xC000
payload:
        disp 0xC000
main:   di
        ld sp,0xF380
        call INITXT
        ei
        ld hl,0xDA00
        ld de,0xDA01
        ld bc,0x0645
        ld (hl),0
        ldir
        ld hl,msg_title
        call prints
        call setarg
        xor a
        ld b,a
        ld de,0x2222
        call EXTBIO
        ld a,b
        or a
        jp z,fin
        call setarg
        ld a,1
        ld de,0x2222
        call EXTBIO
        ld (u_slotb),a
        ld (u_entry),hl
        ld hl,srv_name
        ld b,0
        ld a,6
        call ucall
        call dnswait
        ld hl,0xFFFF
        ld b,0
        ld a,8
        call ucall
        or a
        jp nz,fin
        ld a,b
        ld (conn),a
        ; --- JOIN ---
        ld a,0x10
        call hdr
        ld a,ROOM
        ld (TXBUF+2),a
        ld bc,3
        call txn
        or a
        jp nz,fin
        ld a,(RXBUF+3)
        ld (slot),a
        ld (V+1),a
        ld a,(RXBUF+4)
        ld (V+2),a
        ld hl,msg_join
        call prints
        ; --- fase 1: PING ---
        ld a,0x12
        ld (ptype),a
        ld hl,200
        ld (nfr),hl
        ld hl,V+4
        ld (pcnt),hl
        ld hl,V+0x20
        ld (phist),hl
        ld a,0x92
        ld (rtype),a
        ld a,0xDA
        ld (rtth),a
        ld a,1
        ld (roff),a
        call phase
        ld a,(JIFFY)
        ld hl,jstart
        sub (hl)
        ld (V+8),a
        ; --- fase 2: INPUT inoltrato ---
        ld a,0x11
        ld (ptype),a
        ld hl,300
        ld (nfr),hl
        ld hl,V+6
        ld (pcnt),hl
        ld hl,V+0x30
        ld (phist),hl
        ld a,0x93
        ld (rtype),a
        ld a,0xDB
        ld (rtth),a
        ld a,2
        ld (roff),a
        call phase
        ld a,(JIFFY)
        ld hl,jstart
        sub (hl)
        ld (V+9),a
fin:    ld a,0x55
        ld (V),a
        ld hl,msg_end
        call prints
.h:     halt
        jr .h

; una fase: nfr fotogrammi; ogni fotogramma = halt, invia, svuota la coda di ricezione
phase:  xor a
        ld (seq),a
        ld a,(JIFFY)
        ld (jstart),a
.fr:    halt
        ld a,(seq)
        ld l,a
        ld h,SENDJ>>8
        ld a,(JIFFY)
        ld (hl),a
        ld a,(ptype)
        ld (TXBUF),a
        cp 0x12
        jr z,.ping
        ld a,ROOM               ; 11 room slot seq 0 n=1 in
        ld (TXBUF+1),a
        ld a,(slot)
        ld (TXBUF+2),a
        ld a,(seq)
        ld (TXBUF+3),a
        xor a
        ld (TXBUF+4),a
        inc a
        ld (TXBUF+5),a
        ld a,0x80
        ld (TXBUF+6),a
        ld bc,7
        jr .snd
.ping:  ld a,(seq)
        ld (TXBUF+1),a
        ld bc,2
.snd:   ld hl,TXBUF
        call net_send
        ld hl,(pcnt)
        inc (hl)
        ld hl,seq
        inc (hl)
.rx:    call net_poll
        jr z,.next
        ld a,(RXBUF)
        ld hl,rtype
        cp (hl)
        jr nz,.rx
        ld a,(roff)
        ld e,a
        ld d,0
        ld hl,RXBUF
        add hl,de
        ld e,(hl)               ; seq di ritorno
        ld d,SENDJ>>8
        ld a,(JIFFY)
        ex de,hl
        sub (hl)                ; RTT in fotogrammi
        ld b,a
        ld a,(rtth)
        ld h,a                  ; HL = buffer RTT grezzi + seq
        ld (hl),b
        ld a,b
        cp 15
        jr c,.ok
        ld a,15
.ok:    ld c,a
        ld b,0
        ld hl,(phist)
        add hl,bc
        inc (hl)
        ld hl,(pcnt)
        inc hl
        inc (hl)                ; ricevuti = byte successivo al contatore degli inviati
        jr .rx
.next:  ld hl,(nfr)
        dec hl
        ld (nfr),hl
        ld a,h
        or l
        jp nz,.fr
        ret

hdr:    ld (TXBUF),a
        ld a,(rid)
        inc a
        ld (rid),a
        ld (TXBUF+1),a
        ret
txn:    ld (tx_len),bc
        ld a,3
        ld (retries),a
.try:   ld hl,TXBUF
        ld bc,(tx_len)
        call net_send
        xor a
        ld (fcnt),a
.wait:  call net_poll
        jr z,.nodata
        ld a,(RXBUF+1)
        ld hl,TXBUF+1
        cp (hl)
        jr nz,.wait
        ld a,(TXBUF)
        or 0x80
        ld hl,RXBUF
        cp (hl)
        jr nz,.wait
        xor a
        ret
.nodata: halt
        ld a,(fcnt)
        inc a
        ld (fcnt),a
        cp 120
        jr c,.wait
        ld a,(retries)
        dec a
        ld (retries),a
        jr nz,.try
        ld a,0xFF
        ret
net_send:
        ld (blk_len),bc
        ld a,(conn)
        ld b,a
        ld de,blk
        ld a,11
        jp ucall
net_poll:
        ld a,(conn)
        ld b,a
        ld a,10
        call ucall
        ld a,b
        or a
        ret z
        ld a,(conn)
        ld b,a
        ld hl,RXBUF
        ld de,0x00FF
        ld a,12
        call ucall
        or a
        jr nz,.none
        ld a,1
        or a
        ret
.none:  xor a
        ret
dnswait:
        xor a
        ld (fcnt),a
.l:     ld b,0
        ld a,7
        call ucall
        or a
        ret nz
        ld a,b
        cp 2
        jr z,.ok
        halt
        ld a,(fcnt)
        inc a
        ld (fcnt),a
        cp 200
        jr c,.l
        ret
.ok:    ld (blk),hl
        ld (blk+2),de
        ret
setarg: ld hl,id_str
        ld de,ARG
        ld bc,7
        ldir
        ret
ucall:  rst 0x30
u_slotb: db 0
u_entry: dw 0
        ei
        ret
prints: ld a,(hl)
        inc hl
        or a
        ret z
        call CHPUT
        jr prints
conn:    db 0
rid:     db 0
retries: db 0
fcnt:    db 0
tx_len:  dw 0
slot:    db 0
seq:     db 0
ptype:   db 0
rtype:   db 0
roff:    db 0
nfr:     dw 0
pcnt:    dw 0
phist:   dw 0
jstart:  db 0
rtth:    db 0
blk:     db 127,0,0,1
         dw 9100
blk_len: dw 0
id_str:  db "TCP/IP",0
srv_name: db "localhost",0
msg_title: db "Spike relay 2P",13,10,0
msg_join: db "JOIN ok",13,10,0
msg_end:  db 13,10,"Fine.",0
cl_end:
        ent
        ds 0xC000-$,0xFF
