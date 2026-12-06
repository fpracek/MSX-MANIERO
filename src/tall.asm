; tall.asm - livelli ALTI (come l'originale Il Maniero: 512 px di altezza) con scorrimento verticale "a finestra"
; (segmento 3, finestra A000; gli ingressi in pagina 1 stanno in swspr.asm).
;
; Il livello alto sta intero in RAM (BIG: 32 righe x 64 colonne, una riga ogni 64 byte); il motore continua a lavorare su
; MAP = una finestra di 12 righe (192 px) copiata da BIG a partire dalla riga p_cr. Quando un eroe si avvicina al bordo alto
; o basso la finestra scorre di 6 righe: la finestra si riscrive in BIG (le monete prese restano prese), si ricarica MAP, si
; ribasano le y degli eroi/checkpoint/nemici e si ridisegna (sw_fill). I nemici che escono dalla finestra spariscono e
; ricompaiono, alla posizione di partenza, quando la loro riga rientra.
; Due giocatori: la finestra scorre solo se ENTRAMBI restano visibili; altrimenti chi sta andando verso il bordo e' bloccato
; (stessa regola della camera orizzontale di swcam.asm).
BIG     equ 0xD800              ; 2 KB: dopo REC (blob, max ~700 byte per i livelli alti) e prima di TXBUF (E000)
BIGW    equ 64
BIGH    equ 32
CRMAX   equ BIGH-MAPH           ; riga massima della finestra
ENL     equ 0xC6FC              ; marcatori dei nemici estratti da BIG: 1 byte numero + 16 x (colonna | tipo<<7 (0 goblin, 1 pipistrello), riga)
; variabili: p_needk/p_cr/p_tall/p_tkey sono in swspr.asm
p_ncr   equ PXV+0x52
p_dlt   equ PXV+0x53            ; 2 byte: variazione delle y (px) dovuta allo scorrimento
p_ymin  equ PXV+0x55            ; 2 byte
p_ymax  equ PXV+0x57            ; 2 byte
p_nrd   equ PXV+0x59            ; 1 = non ridisegnare (chiamato da respawn)
p_ti    equ PXV+0x5A
p_tj    equ PXV+0x5B
p_tlo   equ PXV+0x5C
p_thi   equ PXV+0x5D
p_flat  equ V+0xFF              ; 1 = livello piatto 128x12 giocato col motore alto (stesso HUD arcade): BIG = meta' sinistra (righe 0-11) e destra (righe 16-27)

; ------------------------------------------------------------------------- decodifica del blob (h > 12)
tall_decode_i:
        ld a,(REC+24)           ; n_ent
        ld (ept_n),a
        add a,a
        add a,a
        add a,a
        ld c,a
        ld b,0
        ld hl,REC+25
        or a
        jr z,td_ne
        ld de,EPT
        push bc
        ldir                    ; record dei nemici (riga = riga di BIG)
        pop bc
        jr td_go
td_ne:  add hl,bc
td_go:  ld de,BIG+1            ; una colonna davanti al livello (muro, vedi td_w): lo schermo nasconde 8 px a sinistra (R#25 MSK)
        ld bc,BIGW*BIGH-1       ; (la colonna 63 di ogni riga e' vuota: i livelli alti sono larghi 32)
td_lp:  ld a,(hl)
        inc hl
        bit 7,a
        jr nz,td_run
        ld (de),a
        inc de
        dec bc
        ld a,b
        or c
        jr nz,td_lp
        jr td_san
td_run: and 0x7F
        ld (v_rt),a
        ld a,(hl)
        inc hl
        ld (v_rn),a
td_r2:  ld a,(v_rt)
        ld (de),a
        inc de
        dec bc
        ld a,b
        or c
        jr z,td_san
        ld a,(v_rn)
        dec a
        ld (v_rn),a
        jr nz,td_r2
        jr td_lp
td_san: ld hl,BIG
        ld bc,BIGW*BIGH
td_s:   ld a,(hl)
        cp T_COUNT
        jr c,td_k
        ld (hl),0
td_k:   inc hl
        dec bc
        ld a,b
        or c
        jr nz,td_s
        ld hl,BIG               ; colonna 0 = muro (mai visibile: la camera parte da 8), cosi' l'eroe non cade nel vuoto
        ld de,BIGW
        ld b,BIGH
        ld a,T_BRICK
td_w:   ld (hl),a
        add hl,de
        djnz td_w
        ld a,1
        ld (p_tall),a
        xor a
        ld (p_flat),a
        ld (p_nrd),a
        ld (p_cr),a
        ret

; ------------------------------------------------------------------------- avvio: finestra attorno alla partenza
tall_init_i:
        ld a,(p_tall)
        or a
        jr nz,ti_t
        ld a,(p_ring)           ; livello piatto: solo V9958 (il motore alto usa gli sprite software)
        or a
        ret z
        call flat_conv
ti_t:   xor a
        ld (PLT),a              ; piattaforme mobili: nessuna (le crea pl_init sotto)
        ld (PLT+8),a
        ld (pl_on),a
        ld (pl_on+1),a
        ld (p_tkey),a
        ld hl,BIG               ; c'e' una chiave? (l'uscita funziona solo a chiave raccolta)
        ld bc,BIGW*BIGH
        ld a,T_KEY
        cpir
        jr nz,ti_nk
        ld a,1
        ld (p_tkey),a
ti_nk:  ld a,(p_flat)
        or a
        jr z,ti_m
        xor a
        ld (ENL),a              ; piatto: i nemici restano come marcatori in MAP (ent_spawn)
        jr ti_cr                ; finestra fissa alla riga 0
ti_m:   call tall_markers
        ld hl,pl_init           ; marcatori delle piattaforme mobili: tolti da BIG, diventano voci di PLT (bullets.asm)
        call b14c       ; i nemici di BIG diventano una lista (ENL): la finestra non li contiene mai
        ld hl,BIG               ; riga del tile di partenza
        ld bc,BIGW*BIGH
        ld a,T_START
        cpir
        ld a,CRMAX
        jr nz,ti_cr
        dec hl
        ld de,BIG
        or a
        sbc hl,de               ; offset = riga*64 + colonna
        add hl,hl
        add hl,hl               ; *4: la riga sta in H (offset*4 >> 8 = offset >> 6)
        ld a,h
        sub 8                   ; la partenza sta nella parte bassa della finestra
        jr nc,ti_lo
        xor a
ti_lo:  cp CRMAX+1
        jr c,ti_cr
        ld a,CRMAX
ti_cr:  ld (p_cr),a
        ld hl,MAP               ; le colonne 64-127 di MAP restano sempre vuote
        ld de,MAP+1
        ld bc,MAPW*MAPH-1
        ld (hl),0
        ldir
        call win_load
        ld a,(p_cr)             ; camera Y sulla finestra (win_fit la centra sull'eroe)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld (p_camy),hl
        ret

; BIG -> ENL: ogni goblin/pipistrello viene tolto da BIG (diventa una voce della lista)
tall_markers:
        xor a
        ld (ENL),a
        ld hl,BIG
        ld bc,BIGW*BIGH
tm_l:   ld a,(hl)
        cp T_GOBLIN
        ld e,0
        jr z,tm_a
        cp T_BAT
        jr nz,tm_n
        ld e,0x80
tm_a:   ld a,(ENL)
        cp 16
        jr nc,tm_z              ; lista piena: il marcatore si perde
        push hl
        push bc
        ld bc,BIG
        or a
        sbc hl,bc               ; offset = riga*64 + colonna
        ld a,l
        and 0x3F
        or e
        ld d,a                  ; colonna | tipo
        add hl,hl
        add hl,hl
        ld e,h                  ; riga
        ld a,(ENL)
        add a,a
        ld l,a
        ld h,0
        ld bc,ENL+1
        add hl,bc
        ld (hl),d
        inc hl
        ld (hl),e
        ld hl,ENL
        inc (hl)
        pop bc
        pop hl
tm_z:   ld (hl),0
tm_n:   inc hl
        dec bc
        ld a,b
        or c
        jr nz,tm_l
        ret

; B = riga di livello k (dentro la finestra): i nemici della lista che stanno li' ricompaiono (marcatore in MAP + scansione di una riga)
tall_spawn_row:
        ld a,b
        ld hl,p_cr
        sub (hl)
        ret c
        cp MAPH
        ret nc
        ld (vm_t2),a            ; riga di finestra
        ld hl,ENL
        ld a,(hl)
        or a
        jr z,tsr_s
        ld c,a
        inc hl
tsr_l:  ld a,(hl)
        inc hl
        ld d,a                  ; colonna | tipo
        ld a,(hl)
        inc hl
        cp b
        jr nz,tsr_n
        push hl
        push bc
        ld a,(vm_t2)
        ld h,a
        ld l,0
        srl h
        rr l                    ; riga * 128
        ld bc,MAP
        add hl,bc
        ld a,d
        and 0x3F
        ld c,a
        ld b,0
        add hl,bc
        ld a,T_GOBLIN
        bit 7,d
        jr z,tsr_m
        ld a,T_BAT
tsr_m:  ld (hl),a
        pop bc
        pop hl
tsr_n:  dec c
        jr nz,tsr_l
tsr_s:  ld a,(vm_t2)
        ld h,a
        ld l,0
        srl h
        rr l
        ld de,MAP
        add hl,de
        ld bc,MAPW
        jp ent_spawn_rng

; tutte le righe della finestra (inizio livello)
tall_spawn_all:
        ld a,(p_tall)
        or a
        ret z
        ld a,(p_cr)
        ld b,a
        ld c,MAPH
tsa_l:  push bc
        call tall_spawn_row
        pop bc
        inc b
        dec c
        jr nz,tsa_l
        ret

; finestra p_cr: BIG -> MAP (le colonne 64..127 di MAP restano vuote: le azzera tall_init_i)
win_load:
        ld a,(p_flat)
        or a
        jr z,wl_t
        ld hl,BIG               ; piatto: MAP = meta' sinistra + meta' destra di ogni riga
        ld de,MAP
        ld b,MAPH
wf_r:   push bc
        ld bc,64
        ldir
        push hl
        ld bc,960
        add hl,bc
        ld bc,64
        ldir
        pop hl
        pop bc
        djnz wf_r
        ret
wl_t:   ld a,(p_cr)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl               ; riga * 64
        ld de,BIG
        add hl,de
        ld de,MAP
        ld b,MAPH
wl_r:   push bc
        ld bc,BIGW
        ldir
        ld a,e                  ; passa alla riga successiva di MAP (+64)
        add a,BIGW
        ld e,a
        jr nc,wl_n
        inc d
wl_n:   pop bc
        djnz wl_r
        ret

; HL = indirizzo di una word: vi si somma p_dlt
win_adj:
        push de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ex de,hl                ; HL = valore, DE = indirizzo+1
        push de
        ld de,(p_dlt)
        add hl,de
        pop de
        ex de,hl                ; HL = indirizzo+1, DE = nuovo valore
        ld (hl),d
        dec hl
        ld (hl),e
        pop de
        ret

; ------------------------------------------------------------------------- scorrimento: nuova riga della finestra in A
win_shift_i:
        ld (p_ncr),a
        ld a,(p_cr)
        ld c,a
        ld a,(p_ncr)
        ld b,a
        ld a,c
        sub b                   ; vecchia - nuova
        ld l,a
        sbc a,a
        ld h,a
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl               ; * 16 px
        ld (p_dlt),hl
        ld hl,p_sy
        call win_adj
        ld hl,p_y               ; blocco attivo (con due giocatori e' una copia di uno dei due: HS e' gia' aggiornato)
        call win_adj
        ld hl,p_oy
        call win_adj
        ld a,(p_two)
        or a
        jr z,wsh_e
        ld hl,HS0+HO_Y
        call win_adj
        ld hl,HS0+HO_OY
        call win_adj
        ld hl,HS1+HO_Y
        call win_adj
        ld hl,HS1+HO_OY
        call win_adj
wsh_e:  ld hl,sy_fix            ; storico di cancellazione degli sprite: y ribasata (ai.asm)
        call b14c
; nemici che restano nella finestra: y ribasata e slot compattati
        xor a
        ld (p_tj),a
        ld (p_ti),a
we_l:   ld a,(p_ti)
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld ix,ENT
        add ix,de
        ld a,(ix+0)
        or a
        jr z,we_n
        ld e,(ix+3)
        ld d,0
        ld hl,(p_dlt)
        add hl,de
        bit 7,h
        jr nz,we_x
        ld a,h
        or a
        jr nz,we_x
        ld a,l
        cp 176
        jr nc,we_x
        ld (ix+3),a
        ld a,(p_dlt)
        add a,(ix+6)
        ld (ix+6),a
        ld a,(p_tj)
        ld b,a
        ld a,(p_ti)
        cp b
        jr z,we_k
        ld a,b                  ; sposta ENT[i] -> ENT[j] e ENP[i] -> ENP[j]
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,ENT
        add hl,de
        ex de,hl
        push ix
        pop hl
        ld bc,8
        ldir
        ld a,(p_tj)
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,ENP
        add hl,de
        ex de,hl
        ld a,(p_ti)
        add a,a
        add a,a
        add a,a
        ld c,a
        ld b,0
        ld hl,ENP
        add hl,bc
        ld bc,8
        ldir
we_k:   ld hl,p_tj
        inc (hl)
we_x:
we_n:   ld hl,p_ti
        inc (hl)
        ld a,(hl)
        cp E_MAX
        jp c,we_l
        ld a,(p_tj)             ; gli slot dopo l'ultimo superstite si svuotano
        ld (p_ne),a
we_c:   cp E_MAX
        jr nc,we_d
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,ENT
        add hl,de
        ld (hl),0
        ld a,(p_tj)
        inc a
        ld (p_tj),a
        jr we_c
we_d:   ld a,(p_cr)             ; nuova finestra: si ricarica MAP da BIG (niente ridisegno: l'anello verticale e' gia' a posto)
        ld (vm_t1),a            ; vecchia riga di cima
        ld a,(p_ncr)
        ld (p_cr),a
        ld (vm_t0),a
        call win_load
        call vs_enum            ; righe di BIG che entrano nella finestra: B = prima, C = quante
tws_l:  ld a,c
        or a
        ret z
        push bc
        call tall_spawn_row     ; (B = riga)
        pop bc
        inc b
        dec c
        jr tws_l

wc_one:
        ld a,(ix+HO_DEAD)
        or a
        ret nz
        ld l,(ix+HO_Y)
        ld h,(ix+HO_Y+1)
        ld de,(p_ymin)
        push hl
        or a
        sbc hl,de
        pop hl
        jp p,wc_nm
        ld (p_ymin),hl
wc_nm:  ld de,(p_ymax)
        ex de,hl                ; HL = ymax, DE = y
        push hl
        or a
        sbc hl,de
        pop hl
        ex de,hl                ; HL = y, DE = ymax
        ret p
        ld (p_ymax),hl
        ret

; ------------------------------------------------------------------------- respawn: camera subito sull'eroe, finestra di conseguenza
win_fit_i:
        ld a,(p_tall)
        or a
        ret z
        jp cy_snap

; livello piatto (MAP 128x12) -> BIG: meta' sinistra nelle righe 0-11, meta' destra nelle righe 16-27 (BIG e' 64 colonne x 32 righe)
flat_conv:
        ld hl,BIG
        ld de,BIG+1
        ld bc,BIGW*BIGH-1
        ld (hl),0
        ldir
        ld hl,MAP
        ld de,BIG
        ld b,MAPH
fc_r:   push bc
        ld a,T_BRICK            ; colonna 0 di BIG: muro nascosto sotto la maschera (la colonna 127 di MAP non viene copiata)
        ld (de),a
        inc de
        ld bc,63
        ldir
        push de
        ex de,hl
        ld bc,960
        add hl,bc
        ex de,hl
        ld bc,64
        ldir
        inc hl
        pop de
        pop bc
        djnz fc_r
        ld a,1
        ld (p_flat),a
        ld (p_tall),a
        xor a
        ld (p_cr),a
        ld (p_nrd),a
        ret
