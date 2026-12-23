; marquee.asm - ultima riga del menu: i tasti da usare e i crediti scorrono come un'insegna a caratteri (segmento 14, finestra 8000).
; mq_tick e' chiamata a ogni fotogramma dal menu (menu.asm) tramite mq_t3 (hud.asm, segmento 3) e b14c. Per i primi ~4 secondi resta la riga fissa
; disegnata da mn_draw; poi la finestra di 29 caratteri avanza di un carattere ogni 10 fotogrammi sul testo circolare mq_txt.
; Stato in FBUF (la magia 0xA5 dice se e' stato inizializzato: il menu puo' essere riaperto, l'editor riusa FBUF e la sovrascrive).
mq_p    equ FBUF+0xB8           ; offset della finestra in mq_txt
mq_t    equ FBUF+0xB9           ; fotogrammi dall'ultimo passo
mq_d    equ FBUF+0xBA           ; passi da attendere prima di cominciare a scorrere
mq_m    equ FBUF+0xBB           ; 0xA5 = stato valido
mq_b    equ FBUF+0xBC           ; fotogrammi per il lampeggio di PUSH SPACE KEY (bit 5 = visibile; mn_draw lo mette a 31)
MQ_W    equ 29                  ; caratteri visibili (16..248 px)

mq_tick:
        ld hl,mq_b              ; PUSH SPACE KEY: 32 fotogrammi acceso, 32 spento
        inc (hl)
        ld a,(hl)
        and 31
        call z,mq_push
        ld a,(mq_m)
        cp 0xA5
        jr z,mq_r
        ld a,0xA5
        ld (mq_m),a
        xor a
        ld (mq_p),a
        ld (mq_t),a
        ld a,20
        ld (mq_d),a             ; 20 passi da 10 fotogrammi: riga fissa per ~4 s
mq_r:   ld hl,mq_t
        inc (hl)
        ld a,(hl)
        cp 10
        ret c
        ld (hl),0
        ld hl,mq_d
        ld a,(hl)
        or a
        jr z,mq_s
        dec (hl)
        ret
mq_s:   ld a,(mq_p)             ; avanza di un carattere (a capo sul terminatore)
        inc a
        ld e,a
        ld d,0
        ld hl,mq_txt
        add hl,de
        ld a,(hl)
        or a
        ld a,e
        jr nz,mq_o
        xor a
mq_o:   ld (mq_p),a
        ld e,a
        ld d,0
        ld hl,mq_txt
        add hl,de               ; HL = primo carattere della finestra
        ld a,0x31               ; print_char deve lasciare mappato il segmento 14 (questo codice)
        ld (pc_bk),a
        ld a,PA_ICE             ; font arcade come il resto del menu (arcdraw.asm)
        ld (pa_on),a
        push hl
        ld hl,16
        ld (GRPACX),hl
        ld hl,200
        ld (GRPACY),hl
        pop hl
        ld b,MQ_W
mq_l:   ld a,(hl)
        or a
        jr nz,mq_c
        ld hl,mq_txt            ; il testo e' circolare
        ld a,(hl)
mq_c:   inc hl
        call print_char         ; (conserva BC, DE, HL; GRPACX avanza di 8)
        call mq_mus
        djnz mq_l
        xor a
        ld (pc_bk),a
        ld (pa_on),a
        ret

mq_txt: db "UP/DOWN SELECT  ENTER CONFIRM  ESC BACK     ***     } 2026 NICOLA BROGELLI - FAUSTO PRACEK     ***     ",0   ; '}' = copyright nel font arcade

mq_push:
        ld a,(mq_b)
        and 32
        ld hl,mq_ps
        jr nz,mp_s
        ld hl,mq_pb
mp_s:   ld a,0x31               ; print_char deve lasciare mappato il segmento 14
        ld (pc_bk),a
        ld a,PA_FIRE
        ld (pa_on),a
        push hl
        ld hl,72
        ld (GRPACX),hl
        ld hl,88
        ld (GRPACY),hl
        pop hl
        call print_str
        call mq_mus
        xor a
        ld (pc_bk),a
        ld (pa_on),a
        ret

; le stampe di qui durano piu' di un fotogramma: se intanto e' passato un vblank la musica del menu (menumus.asm) avanza lo stesso.
; Conserva BC e HL (non DE); la finestra A000 torna al segmento 3 (mq_t3)
mq_mus: in a,(0x99)
        rlca
        ret nc
        push hl
        push bc
        ld a,MUSSEG
        ld (0xB000),a
        ld c,14
        call mm_tick
        ld a,3
        ld (0xB000),a
        pop bc
        pop hl
        ret

mq_ps:  db "PUSH SPACE KEY",0
mq_pb:  db "              ",0
