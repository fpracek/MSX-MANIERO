; menu2.asm - voci, sottomenu e disegno della schermata iniziale (segmento 2, finestra 8000; da menu.asm con k2c, pc_bk = 0x3D).
;   principale: PLAY > (1 PLAYER, 2 PLAYERS)   ONLINE > (PLAY ONLINE, SERVER LEVELS > (1 PLAYER, 2 PLAYERS), NETWORK SETTINGS)
;               CREATE LEVELS                  OPTIONS > (REDEFINE KEYS, MUSIC: ON/OFF, SOUND FX: ON/OFF)
; INVIO / SPAZIO sceglie, ESC o BACK torna al menu di sopra (con il cursore sulla voce da cui si era entrati). Le azioni tornano a
; menu.asm in mn_act; MUSIC / SOUND FX si salvano in flash (azione 6) quando si esce da OPTIONS.
mn_sv   equ 0xED01              ; 2 byte: voce scelta nel menu 0 / 2 quando si e' entrati in un sottomenu (liberi tra ISRTAB e SFXRAM)
mn_sel  equ 0xED03              ; voce scelta
        ASSERT mn_sv > ISRTAB+256 && mn_sel < SFXRAM
mn_id   equ KMAP+37             ; menu mostrato (0-4)
mn_rd   equ KMAP+38             ; disegno da fare: 1 tutto lo schermo, 2 solo le voci
mn_act  equ KMAP+39             ; azione per menu.asm (0 nessuna, 1 campagna, 2 editor, 3 server, 4 rete, 5 tasti, 6 salva opzioni)
mn_dty  equ KMAP+40             ; 1 = MUSIC / SOUND FX cambiati (si salvano uscendo da OPTIONS)
        ASSERT mn_dty < ISRADR
MI_SUB  equ 0                   ; tipi di voce: sottomenu (argomento = menu)
MI_ACT  equ 1                   ;   azione (argomento: bit 0-3 azione, bit 7 = imposta giocatori: bit 4 = due, bit 5 = online;
                                ;   bit 6 = solo online spento: CREATE LEVELS tiene 1 / 2 giocatori dell'ultima PLAY per la prova)
MI_MUS  equ 2                   ;   MUSIC: ON / OFF
MI_SFX  equ 3                   ;   SOUND FX: ON / OFF
MI_BACK equ 4
MA_PL   equ 0x80
MA_2P   equ 0x10
MA_ON   equ 0x20
MA_OFF  equ 0x40
MN_Y0   equ 108                 ; y della prima voce del menu principale; nei sottomenu titolo a MN_YT e voci da MN_YS
MN_YT   equ 104
MN_YS   equ 122

mn_init:
        xor a
        ld (mn_id),a
        ld (mn_sel),a
        ld (mn_dty),a
        ld (pc_bk),a
        inc a
        ld (mn_rd),a
        ret

; un fotogramma: disegno se serve, poi i tasti
mn_step:
        ld a,0x3D
        ld (pc_bk),a
        xor a
        ld (mn_act),a
        ld a,(mn_rd)            ; disegno completo (avvio, ritorno da un'azione): la musica del menu parte dall'inizio
        dec a
        ld hl,mm_init
        call z,mm_go
        ld a,(mn_rd)
        or a
        call nz,mn_draw
        ld hl,mm_tick           ; musica (dopo il disegno, se no la prima nota resta appesa): il vblank atteso da vwait (menu.asm) ...
        call mm_go
        call mm_poll            ; ... e quello eventualmente passato durante il disegno o la riga che scorre
        ld a,8
        ld hl,v_prev8
        call edge
        ld (v_e8),a
        ld a,7
        ld hl,v_prev7
        call edge               ; (fa anche la dissolvenza in entrata)
        ld (v_e7),a
        bit 7,a                 ; INVIO
        jr nz,ms_go
        bit 2,a                 ; ESC
        jp nz,ms_bk
        ld a,(v_e8)
        bit 0,a                 ; SPAZIO
        jr nz,ms_go
        bit 5,a
        jr nz,ms_up
        bit 6,a
        jr nz,ms_dn
ms_x:   ld a,(mn_act)           ; si esce verso un'azione: musica muta (altrimenti l'SCC tiene l'ultima nota)
        or a
        ld hl,mm_off
        call nz,mm_go
        xor a
        ld (pc_bk),a
        ld (pa_on),a
        ret
ms_up:  ld a,(mn_sel)
        or a
        jp z,ms_x
        dec a
        jr ms_mv
ms_dn:  call mn_ptr
        inc hl
        ld b,(hl)               ; numero di voci
        ld a,(mn_sel)
        inc a
        cp b
        jr nc,ms_x
ms_mv:  ld (mn_sel),a
        call mn_items
        jp ms_x

ms_go:  call mn_cur             ; HL = voce scelta
        ld a,(hl)
        inc hl
        ld c,(hl)               ; argomento
        cp MI_BACK
        jp z,ms_bk
        cp MI_SUB
        jr nz,mg_a
        call mn_svp             ; sottomenu: si ricorda la voce di questo menu
        ld a,(mn_sel)
        ld (hl),a
        ld a,c
        ld (mn_id),a
        xor a
        ld (mn_sel),a
mg_r2:  ld a,2
        ld (mn_rd),a
        jp ms_x
mg_a:   cp MI_ACT
        jr nz,mg_t
        bit 6,c                 ; solo online spento
        jr z,mg_a0
        xor a
        ld (o_net),a
mg_a0:  bit 7,c                 ; giocatori: 1 / 2, online
        jr z,mg_a1
        xor a
        bit 4,c
        jr z,mg_a2
        inc a
mg_a2:  ld (p_two),a
        xor a
        bit 5,c
        jr z,mg_a3
        inc a
mg_a3:  ld (o_net),a
mg_a1:  ld a,c
        and 15
        ld (mn_act),a
        ld a,1                  ; al ritorno dall'azione si ridisegna tutto
        ld (mn_rd),a
        jp ms_x
mg_t:   ld hl,o_mus             ; MUSIC / SOUND FX: si invertono e si ridisegnano le voci
        cp MI_MUS
        jr z,mg_t1
        inc hl
mg_t1:  ld a,(hl)
        xor 1
        ld (hl),a
        ld a,1
        ld (mn_dty),a
        call mn_items
        jp ms_x

ms_bk:  ld a,(mn_id)            ; ESC / BACK: al menu di sopra (dal principale niente)
        or a
        jp z,ms_x
        call mn_ptr
        ld a,(hl)
        ld (mn_id),a
        call mn_svp
        ld a,(hl)
        ld (mn_sel),a
        ld a,(mn_dty)           ; MUSIC / SOUND FX cambiati: si salvano (menu.asm, azione 6)
        or a
        jr z,mg_r2
        xor a
        ld (mn_dty),a
        ld a,6
        ld (mn_act),a
        jr mg_r2

; musica del menu (menumus.asm, segmento 36 in A000). mm_poll: un tick se e' passato un vblank durante il disegno (nessun altro legge
; S#0 in quel tratto). mm_go: HL = routine del segmento 36; conserva BC e DE, al ritorno 8000 = segmento 2, A000 = HEROSEG
mm_poll:
        in a,(0x99)
        rlca
        ret nc
        ld hl,mm_tick
mm_go:  push bc
        push de
        ld a,MUSSEG
        ld (0xB000),a
        ld c,2                  ; segmento da rimettere in 8000
        call pc_j
        ld a,HEROSEG
        ld (0xB000),a
        pop de
        pop bc
        ret

; HL = mn_sv + mn_id / 2 (solo i menu 0 e 2 hanno sottomenu)
mn_svp: ld a,(mn_id)
        srl a
        add a,mn_sv & 0xFF
        ld l,a
        ld h,mn_sv >> 8
        ret

; HL = menu mn_id: genitore, numero di voci, x del titolo, titolo (0), voci (tipo, argomento, testo, 0)
mn_ptr: ld a,(mn_id)
        add a,a
        ld e,a
        ld d,0
        ld hl,mn_tab
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ret

; HL -> prima voce del menu (dopo l'intestazione)
mn_first:
        call mn_ptr
        inc hl
        inc hl
        inc hl
mf_l:   ld a,(hl)
        inc hl
        or a
        jr nz,mf_l
        ret

; HL -> voce mn_sel
mn_cur: call mn_first
        ld a,(mn_sel)
        or a
        ret z
        ld b,a
mc_l:   inc hl
        inc hl
mc_s:   ld a,(hl)
        inc hl
        or a
        jr nz,mc_s
        djnz mc_l
        ret

; disegno: mn_rd = 1 tutto lo schermo (titolo, punteggi, PUSH SPACE KEY, riga in basso), 2 solo la zona delle voci
mn_draw:
        cp 1
        jr nz,md_v
        call scr_new            ; dissolvenza tra le schermate (fade.asm)
        call vdp_wait
        ld a,15
        ld (FORCLR),a
        ld a,1
        ld (BAKCLR),a
        di
        ld hl,40*128+(256-TTL_W*2)/4   ; titolo gia' disegnato (titlebmp.inc, questo segmento): y = 40, centrato
        ld de,ttl_bmp
        ld b,TTL_H
mdt_l:  push bc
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
        djnz mdt_l
        ld hl,mn_txt
        call kr_tx
        ld hl,mx_scores         ; punteggi veri (h_sc1, h_hi, h_sc2): summary.asm, segmento 32
        call fx32
        ld a,31
        ld (mq_b),a             ; PUSH SPACE KEY compare al prossimo fotogramma
        ld a,(v_flash)
        or a
        ld hl,mn_ft
        jr nz,mdf
        ld hl,mn_nf
mdf:    call kr_tx
        jr md_i
md_v:   ld hl,p_mclr            ; solo le voci: si cancella la loro zona
        call vdp_cmd
md_i:   xor a
        ld (mn_rd),a

; voci del menu mn_id: la scelta col cursore e la sfumatura del fuoco, le altre azzurre
mn_items:
        call mn_ptr
        inc hl
        ld b,(hl)               ; voci
        inc hl
        ld a,(hl)               ; x del titolo (0 = nessun titolo: menu principale)
        inc hl
        ld c,MN_Y0
        or a
        jr z,mi_nt
        ld e,a
        ld d,0
        ld (GRPACX),de
        ld de,MN_YT
        ld (GRPACY),de
        ld a,PA_FIRE
        ld (pa_on),a
        call print_str
        ld c,MN_YS
mi_nt:  inc hl                  ; oltre il terminatore del titolo
        ld a,b
        ld b,0                  ; B = voce, C = y
mi_l:   push af
        push hl
        call mm_poll            ; (il disegno delle voci dura piu' di un fotogramma)
        ld a,(mn_sel)           ; colori e cursore
        cp b
        ld a,PA_ICE
        ld d,' '
        jr nz,mi_c
        ld a,PA_FIRE
        ld d,'>'
mi_c:   ld (pa_on),a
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
        ld e,(hl)               ; tipo
        inc hl
        inc hl
        call print_str
        inc hl
        ld a,e                  ; MUSIC / SOUND FX: ON / OFF
        cp MI_MUS
        jr c,mi_n
        cp MI_BACK
        jr nc,mi_n
        push hl
        ld hl,o_mus
        cp MI_MUS
        jr z,mi_o
        inc hl
mi_o:   ld a,(hl)
        or a
        ld hl,mn_off
        jr z,mi_p
        ld hl,mn_on
mi_p:   call print_str
        pop hl
mi_n:   pop af
        ld d,a
        ld a,c
        add a,14
        ld c,a
        inc b
        ld a,b
        cp d
        ld a,d
        jr c,mi_l
        xor a
        ld (pa_on),a
        ret

p_mclr: db 0,0,0,0, 0,0,100,0, 0,1, 88,0, 0x11,0,0xC0    ; HMMV nero sulle righe 100-187 (le voci)
mn_on:  db "ON ",0
mn_off: db "OFF",0
; testi fissi: x, y, colori (pa_on), stringa (terminato da 0xFF). I punteggi sotto 1UP / HI-SCORE / 2UP li stampa mx_scores
mn_txt: db 28,8,PA_FIRE,"1UP",0
        db 96,8,PA_FIRE,"HI-SCORE",0
        db 204,8,PA_FIRE,"2UP",0
        db 16,72,PA_ICE,"FANTASY PLATFORMER FOR MSX2+",0
        db 0xFF
mn_ft:  db 16,200,PA_ICE,"UP/DOWN SELECT  ENTER CONFIRM",0
        db 0xFF
mn_nf:  db 16,200,PA_ICE,"NO FLASH - USE YAMANOOTO ROM",0
        db 0xFF

mn_tab: dw mn_m0,mn_m1,mn_m2,mn_m3,mn_m4
mn_m0:  db 0,4,0,0
        db MI_SUB,1,"PLAY",0
        db MI_SUB,2,"ONLINE",0
        db MI_ACT,MA_OFF|2,"CREATE LEVELS",0
        db MI_SUB,3,"OPTIONS",0
mn_m1:  db 0,3,96,"- PLAY -",0
        db MI_ACT,MA_PL|1,"1 PLAYER",0
        db MI_ACT,MA_PL|MA_2P|1,"2 PLAYERS",0
        db MI_BACK,0,"BACK",0
mn_m2:  db 0,4,88,"- ONLINE -",0
        db MI_ACT,MA_PL|MA_2P|MA_ON|1,"PLAY ONLINE",0
        db MI_SUB,4,"SERVER LEVELS",0
        db MI_ACT,4,"NETWORK SETTINGS",0
        db MI_BACK,0,"BACK",0
mn_m3:  db 0,4,84,"- OPTIONS -",0
        db MI_ACT,5,"REDEFINE KEYS",0
        db MI_MUS,0,"MUSIC:    ",0
        db MI_SFX,0,"SOUND FX: ",0
        db MI_BACK,0,"BACK",0
mn_m4:  db 2,3,60,"- SERVER LEVELS -",0
        db MI_ACT,MA_PL|3,"1 PLAYER",0
        db MI_ACT,MA_PL|MA_2P|3,"2 PLAYERS",0
        db MI_BACK,0,"BACK",0
