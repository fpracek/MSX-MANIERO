; summary.asm - riepilogo di fine livello in stile sala giochi anni 80 (font arcade, arcdraw.asm). Segmento 32, finestra 8000;
; si entra con fx32 (editor.asm, pagina 1) da sum_main (bullets.asm) e, per mx_scores, da menu2.asm. Mentre gira, pc_bk = SM_BK: print_char
; e le dissolvenze (fx15) mappano i segmenti 14 / 15 e poi rimettono il 32. Dirette si chiamano solo routine della pagina 1 e del segmento 3.
SUMSEG  equ 32
SM_BK   equ SCCMAP^SUMSEG
; Dopo la vittoria, prima del risultato / classifica:
;   1UP punteggio  HI record  2UP punteggio          (h_sc1, h_hi, h_sc2)
;   ---------------------------------------
;   STAGE nn  CLEAR!
;   icona  COINS       prese/totale   +10 l'una    (totale = monete-tile del livello, bm_tot da bm_init)
;   icona  BONUS COIN  0/1 o 1/1      +100
;   icona  ENEMIES     nemici         +50 l'uno
;   icona  CHESTS      forzieri
;   icona  DIARY PAGE  0/1 o 1/1
;   icona  RELIC       0/1 o 1/1
;   icona  LIVES LOST  vite perse
;   PERFECT!  +1000   (moneta bonus presa e nessuna vita persa: i punti si aggiungono qui)
;   PUSH SPACE KEY    (lampeggia)
;   ---------------------------------------
;   LIFE cuori   AMMO caselle   KEY nn
; Le icone sono i tile del gioco (LMMM trasparente dalle righe del tileset in VRAM, trow_tab). Si chiude con SPAZIO / INVIO / ESC.
; Forziere e reliquiario sono larghi due tile (meta' sinistra T_M24 / T_CHREL + meta' destra T_M25): si disegnano a x 16 e 32,
; cosi' restano centrati come le altre icone (x 24-39).
; Contatori: ch_n (forzieri aperti) e lv_f (bit 0 pagina, bit 1 reliquiario di questo livello) si azzerano in bm_init.
bm_tot  equ 0xE3D8              ; monete-tile del livello (bm_init)
sm_bt   equ 0xE3AC              ; fotogrammi per il lampeggio di PUSH SPACE KEY
sm_pf   equ 0xE3AD              ; 1 = PERFECT
SM_Y0   equ 30                  ; y della prima riga di voci (17 righe di passo)
SM_DY   equ 17

sm_main:
        ld a,SM_BK              ; print_char deve rimappare il segmento 32 (questo codice)
        ld (pc_bk),a
        call sm_body
        xor a
        ld (pc_bk),a
        ld (pa_on),a
        ret

sm_body:
        call hide_cursor
        call scr_new            ; dissolvenza tra le schermate (fade.asm)
        ld a,15
        ld (FORCLR),a
        ld a,1
        ld (BAKCLR),a
        ld hl,sm_l1             ; righe azzurre sotto la fascia alta e sopra quella bassa
        call vdp_cmd
        ld hl,sm_l2
        call vdp_cmd
        ld hl,sm_l3
        call vdp_cmd
        ld hl,sm_l4
        call vdp_cmd
        xor a                   ; PERFECT: prima di disegnare, cosi' il punteggio in alto lo comprende
        ld (sm_pf),a
        ld a,(bm_st)
        cp 2
        jr nz,sm_np
        ld a,(r_dt)
        or a
        jr nz,sm_np
        inc a
        ld (sm_pf),a
        ld de,0x1000
        call hud_add
        ld a,SFX_PERF+1
        ld (bl_snd),a
sm_np:
; ---- fascia alta: 1UP 000000 HI 000000 2UP 000000
        ld hl,sm_s1up
        call sm_pr
        ld hl,h_sc1
        call sm_bcd
        ld hl,sm_shi
        call sm_fire
        ld hl,h_hi
        call sm_bcd
        ld hl,sm_s2up
        call sm_fire
        ld hl,h_sc2
        call sm_bcd
; ---- STAGE nn  CLEAR!
        ld hl,sm_sst
        call sm_pr
        ld hl,(lb_sid)          ; campagna: numero del livello; livello del server: "--"
        ld a,h
        or l
        jr z,sm_cn
        ld hl,sm_snn
        call print_str
        jr sm_cl
sm_cn:  ld a,(cp_sel)
        inc a
        call print_num2
sm_cl:  ld a,PA_ICE
        ld (pa_on),a
        ld hl,sm_scl
        call print_str
; ---- voci
        xor a                   ; monete: prese / totale, +10 l'una
        ld d,T_COIN
        ld hl,sm_sc
        call sm_row
        ld a,(bm_tot)
        ld hl,bm_left
        sub (hl)
        jr nc,sm_c0
        xor a
sm_c0:  push af
        call print_num3
        ld a,'/'
        call print_char
        ld a,(bm_tot)
        call print_num3
        pop af
        ld l,a
        ld h,0
        ld e,l
        ld d,h
        add hl,hl
        add hl,hl
        add hl,de
        add hl,hl               ; * 10
        call sm_pts

        ld a,1                  ; moneta bonus: 0/1 o 1/1, +100
        ld d,T_GEM
        ld hl,sm_sb
        call sm_row
        ld a,(bm_st)
        cp 2
        ld a,0
        jr nz,sm_b0
        inc a
sm_b0:  push af
        call sm_of1
        pop af
        ld hl,0
        or a
        jr z,sm_b1
        ld l,100
sm_b1:  call sm_pts

        ld a,2                  ; nemici, +50 l'uno
        ld d,T_GOBLIN
        ld hl,sm_sk
        call sm_row
        call sm_x3
        ld a,(p_kills)
        push af
        call print_num3
        pop af
        ld l,a
        ld h,0
        add hl,hl               ; 2a
        ld e,l
        ld d,h
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl               ; 32a
        ld b,9
sm_k9:  add hl,de               ; + 9 * 2a = 50a
        djnz sm_k9
        call sm_pts

        ld a,3                  ; forzieri aperti
        ld d,T_M24
        ld hl,sm_sh
        call sm_row
        call sm_x3
        ld a,(ch_n)
        call print_num3

        ld a,4                  ; pagina del diario
        ld d,T_PAGE
        ld hl,sm_sp
        call sm_row
        ld a,(lv_f)
        and 1
        call sm_of1

        ld a,5                  ; reliquiario
        ld d,T_CHREL
        ld hl,sm_sr
        call sm_row
        ld a,(lv_f)
        rrca
        and 1
        call sm_of1

        ld a,6                  ; vite perse
        ld d,T_POTION
        ld hl,sm_sl
        call sm_row
        call sm_x3
        ld a,(r_dt)
        call print_num3

        ld a,(sm_pf)
        or a
        jr z,sm_bot
        ld hl,sm_spf
        call sm_pr
        ld hl,200
        ld (GRPACX),hl
        ld hl,sm_s1k
        call print_str
; ---- fascia bassa: LIFE cuori  AMMO caselle  KEY nn
sm_bot: ld hl,sm_slf
        call sm_pr
        ld a,(h_life)
        ld c,'{'                ; cuore del font arcade ('|' vuoto)
        ld d,PA_PINK
        call sm_gauge
        ld hl,sm_sam
        call sm_fire
        ld a,(bl_ammo)
        ld c,'^'                ; casella piena del font arcade ('_' vuota)
        ld d,PA_ICE
        call sm_gauge
        ld hl,sm_sky
        call sm_fire
        ld a,PA_ICE
        ld (pa_on),a
        ld a,(p_keys)
        call print_num2
; ---- attesa: SPAZIO / INVIO / ESC; PUSH SPACE KEY lampeggia (32 fotogrammi acceso, 32 spento)
        ld a,31
        ld (sm_bt),a
sm_wk:  ei
        halt
        ld hl,sm_bt
        inc (hl)
        ld a,(hl)
        and 31
        call z,sm_blink
        ld a,8
        ld hl,v_prev8
        call edge
        and 1
        ret nz
        ld a,7
        ld hl,v_prev7
        call edge
        and 0x84
        jr z,sm_wk
        ret

sm_blink:
        ld a,(sm_bt)
        and 32
        ld hl,sm_spk
        jr nz,sm_bk
        ld hl,sm_spb
sm_bk:  ; (stessa posizione e colori per le due stringhe)
; testo con posizione e colori: HL -> x, y, pa_on, stringa 0. Ritorna HL oltre il terminatore
sm_pr:  ld e,(hl)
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
        ret

; stringa HL con i colori del fuoco, di seguito al testo precedente
sm_fire:
        ld a,PA_FIRE
        ld (pa_on),a
        jp print_str

; punteggio BCD a 3 byte (HL, byte meno significativo per primo) in 6 cifre azzurre
sm_bcd: ld a,PA_ICE
        ld (pa_on),a
        inc hl
        inc hl
        ld b,3
sbc_l:  ld a,(hl)
        rrca
        rrca
        rrca
        rrca
        call sm_dig
        ld a,(hl)
        call sm_dig
        dec hl
        djnz sbc_l
        ret
sm_dig: and 15
        add a,'0'
        jp print_char           ; (conserva BC, DE, HL)

; voce A (0-6): icona = tile D a x 24, etichetta HL a x 48 (bianco), poi GRPACX = 128 e colori azzurri per i numeri
sm_row: push hl
        ld b,a                  ; y = SM_Y0 + A * SM_DY
        ld a,SM_Y0
        inc b
srw_y:  dec b
        jr z,srw_d
        add a,SM_DY
        jr srw_y
srw_d:  ld c,a
        push bc
        ld a,d
        cp T_M24
        jr z,srw_2
        cp T_CHREL
        jr nz,srw_1
srw_2:  ld b,16                 ; forziere su due tile: meta' sinistra a x 16, meta' destra (T_M25) a x 32
        push bc
        call sm_tilx
        pop bc
        ld b,32
        ld a,T_M25
        call sm_tilx
        jr srw_3
srw_1:  call sm_tile
srw_3:  pop bc
        ld a,c
        add a,4
        ld l,a
        ld h,0
        ld (GRPACY),hl
        ld hl,48
        ld (GRPACX),hl
        ld a,PA_CHROME
        ld (pa_on),a
        pop hl
        call print_str
        ld hl,128
        ld (GRPACX),hl
        ld a,PA_ICE
        ld (pa_on),a
        ret

; numeri a 3 cifre allineati a destra con "nnn/nnn" (x 160)
sm_x3:  ld hl,160
        ld (GRPACX),hl
        ret

; "0/1" o "1/1" (A = 0/1) allineato a destra (x 160)
sm_of1: push af
        ld hl,160
        ld (GRPACX),hl
        pop af
        add a,'0'
        call print_char
        ld hl,sm_s1
        jp print_str

; "+punti" (HL) a x 200, colori del fuoco
sm_pts: push hl
        ld hl,200
        ld (GRPACX),hl
        ld a,PA_FIRE
        ld (pa_on),a
        ld a,'+'
        call print_char
        pop hl
        jp printdec16

; A pieni su 5: carattere C con i colori D, poi i vuoti (carattere C + 1) scuri
sm_gauge:
        ld b,5
        ld e,a
sg_l:   ld a,e
        or a
        ld a,d
        ld l,c
        jr nz,sg_c
        ld a,PA_DIM
        inc l
sg_c:   ld (pa_on),a
        ld a,l
        call print_char
        ld a,e
        or a
        jr z,sg_n
        dec e
sg_n:   djnz sg_l
        ret

; tile A (16x16) a x 24 (sm_tilx: a x B), y C, copiato con trasparenza (LMMM TIMP) dalla sua riga del tileset in VRAM
sm_tile:
        ld b,24
sm_tilx:
        ld e,a
        and 15
        add a,a
        add a,a
        add a,a
        add a,a
        ld (P+0),a              ; SX
        xor a
        ld (P+1),a
        ld a,e
        push bc
        call tile_sy            ; SY assoluta (pagina * 256 + riga)
        pop bc
        ld (P+2),hl
        ld l,b
        ld h,0
        ld (P+4),hl             ; DX
        ld l,c
        ld (P+6),hl             ; DY (pagina 0)
        ld l,16
        ld (P+8),hl             ; NX
        ld (P+10),hl            ; NY
        xor a
        ld (P+12),a
        ld (P+13),a
        ld a,0x98               ; LMMM con TIMP: il colore 0 del tile resta trasparente
        ld (P+14),a
        ld hl,P
        jp vdp_cmd

; HMMV (riempimento) per le righe azzurre: SX SY DX DY NX NY CLR ARG CMD
sm_l1:  db 0,0,0,0, 8,0,11,0, 240,0,1,0, 0xEE,0,0xC0
sm_l2:  db 0,0,0,0, 8,0,12,0, 240,0,1,0, 0xDD,0,0xC0
sm_l3:  db 0,0,0,0, 8,0,174,0, 240,0,1,0, 0xEE,0,0xC0
sm_l4:  db 0,0,0,0, 8,0,175,0, 240,0,1,0, 0xDD,0,0xC0

sm_s1up: db 4,2,PA_FIRE,"1UP ",0
sm_shi:  db " HI ",0
sm_s2up: db " 2UP ",0
sm_sst:  db 64,18,PA_FIRE,"STAGE ",0
sm_snn:  db "--",0
sm_scl:  db "  CLEAR!",0
sm_sc:   db "COINS",0
sm_sb:   db "BONUS COIN",0
sm_sk:   db "ENEMIES",0
sm_sh:   db "CHESTS",0
sm_sp:   db "DIARY PAGE",0
sm_sr:   db "RELIC",0
sm_sl:   db "LIVES LOST",0
sm_s1:   db "/1",0
sm_spf:  db 48,SM_Y0+7*SM_DY,PA_FIRE,"PERFECT!",0
sm_s1k:  db "+1000",0
sm_spk:  db 72,SM_Y0+7*SM_DY+12,PA_FIRE,"PUSH SPACE KEY",0
sm_spb:  db 72,SM_Y0+7*SM_DY+12,PA_FIRE,"              ",0
sm_slf:  db 16,180,PA_FIRE,"LIFE ",0
sm_sam:  db " AMMO ",0
sm_sky:  db " KEY ",0

; punteggi della schermata iniziale (menu.asm mn_draw, con fx32): 1UP, HI, 2UP sotto le scritte, riga 16. Prima della prima partita
; (h_init != 0xA5, li azzera view_geo_i in hud.asm) valgono 000000 / 000500 / 000000, come all'inizio del gioco.
mx_scores:
        ld a,(pc_bk)            ; (si chiama dal segmento 2: al ritorno fx32 rimappa quello che dice pc_bk)
        push af
        ld a,SM_BK              ; print_char deve rimappare il segmento 32 (questo codice)
        ld (pc_bk),a
        ld a,(h_init)
        cp 0xA5
        ld hl,h_sc1
        ld de,h_hi
        ld bc,h_sc2
        jr z,mxs_p
        ld hl,mxs_z
        ld de,mxs_h
        ld bc,mxs_z
mxs_p:  push bc
        push de
        ld de,16
        ld (GRPACY),de
        ld e,16
        call mxs_n
        pop hl
        ld e,104
        call mxs_n
        pop hl
        ld e,192
        call mxs_n
        pop af
        ld (pc_bk),a
        xor a
        ld (pa_on),a
        ret
mxs_n:  ld d,0                  ; E = x, HL = punteggio BCD
        ld (GRPACX),de
        jp sm_bcd
mxs_z:  db 0,0,0
mxs_h:  db 0,5,0                ; 000500 (BCD, byte meno significativo per primo)
