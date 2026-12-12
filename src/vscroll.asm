; vscroll.asm - scorrimento VERTICALE CONTINUO dei livelli alti (segmento 3, finestra A000; ingressi in pagina 1 in swspr.asm).
;
; Master e viste sono anelli verticali di 192 righe (12 righe di tile): la riga di livello k sta nella casella k mod 12, cioe' alle
; righe di pixel (k mod 12)*16 della pagina. La camera Y (p_camy, px del livello) segue l'eroe un pixel alla volta; la vista
; mostrata parte dalla riga (camY mod 192) dell'anello. L'anello e' diviso in due pezzi da un secondo evento della interruzione di
; linea (irq.asm) quando la camera attraversa la sua cucitura. Nessun contenuto si sposta: quando la camera attraversa una riga
; di tile si disegna solo la riga nuova nel master (da BIG) e la si copia nelle viste (HMMM 256x16), come per le colonne.
; La finestra logica MAP (12 righe, fisica e nemici) la segue con isteresi di 2 righe (tall.asm, win_shift_i): niente ridisegno.
;
; Variabili (swspr.asm): vs_cy (camera Y delle 3 viste), vs_kt (riga di cima valida di viste 0-2 e master 3), p_camy (camera Y del
; master), r_kt/r_km (mappatura casella -> riga di livello per il disegno: ring.asm tf_t).

CAMYMAX equ 336                 ; 512 - 176

; A = A mod 12
vs_mod12:
        cp MAPH
        ret c
        sub MAPH
        jr vs_mod12

; A = riga di cima -> r_kt, r_km
vs_setkt:
        ld (r_kt),a
        call vs_mod12
        ld (r_km),a
        ret

; A = riga di tile in cima alla camera Y del master
vs_camrow:
        ld hl,(p_camy)
        srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        ld a,l
        ret

; righe che entrano passando dalla cima vecchia (vm_t1) alla nuova (vm_t0): B = prima riga, C = quante (0 = nessuna)
vs_enum:
        ld a,(vm_t1)
        ld b,a
        ld a,(vm_t0)
        sub b
        jr z,ve_none
        jr c,ve_up
        cp MAPH                 ; verso il basso: entrano old+12 .. new+11
        jr c,ve_d1
        ld a,(vm_t0)
        ld b,a
        ld c,MAPH
        ret
ve_d1:  ld c,a
        ld a,b
        add a,MAPH
        ld b,a
        ret
ve_up:  neg                     ; verso l'alto: entrano new .. old-1
        cp MAPH
        jr c,ve_u1
        ld a,(vm_t0)
        ld b,a
        ld c,MAPH
        ret
ve_u1:  ld c,a
        ld a,(vm_t0)
        ld b,a
        ret
ve_none:
        ld c,0
        ret

; da sw_update_i: nuova riga di cima del master e righe entranti (disegnate da BIG sulle colonne valide del master)
vm_rows_master:
        ld a,(p_tall)
        or a
        ret z
        call vs_camrow
        ld (vm_t0),a
        call vs_setkt
        ld a,(vs_kt+3)
        ld (vm_t1),a
        call vs_enum
vrm_l:  ld a,c
        or a
        jr z,vrm_e
        push bc
        ld a,b
        call vs_mod12
        ld (r_r0),a
        ld (r_r1),a
        ld a,3
        ld (bc_pg),a
        ld hl,(sw_lo+6)
        ld de,256
        ld b,h
        ld c,l
        add hl,de
        ld d,b
        ld e,c
        call ring_strip
        pop bc
        inc b
        dec c
        jr vrm_l
vrm_e:  ld a,(vm_t0)
        ld (vs_kt+3),a
        ret

; da sw_update_i: righe entranti copiate dal master nella vista D
vm_rows_view:
        ld a,(p_tall)
        or a
        ret z
        ld a,(sw_D)
        ld e,a
        ld d,0
        ld hl,vs_kt
        add hl,de
        ld a,(hl)
        ld (vm_t1),a
        ld a,(vs_kt+3)
        ld (vm_t0),a
        ld (hl),a
        call vs_enum
vrv_l:  ld a,c
        or a
        ret z
        push bc
        ld a,b
        call vs_mod12
        call vs_cprow
        pop bc
        inc b
        dec c
        jr vrv_l

; A = casella: HMMM master (0, 16*A) 256x16 -> vista sw_D
vs_cprow:
        add a,a
        add a,a
        add a,a
        add a,a
        ld c,a
        ld hl,P
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),c               ; SY
        inc hl
        ld (hl),3               ; pagina 3
        inc hl
        xor a
        ld (hl),a               ; DX
        inc hl
        ld (hl),a
        inc hl
        ld (hl),c               ; DY
        inc hl
        ld a,(sw_D)
        ld (hl),a
        inc hl
        xor a
        ld (hl),a               ; NX = 256
        inc hl
        ld (hl),1
        inc hl
        ld (hl),16              ; NY
        inc hl
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),0xD0            ; HMMM
        ld hl,P
        jp vdp_cmd

; da sw_fill_i prima del disegno del master: mappatura caselle per la camera Y
vs_fill_kt:
        ld a,(p_tall)
        or a
        ret z
        call vs_camrow
        jp vs_setkt

; da sw_fill_i dopo le copie: tutte le pagine alla stessa camera
vs_fill_set:
        ld a,(p_tall)
        or a
        ret z
        ld a,(r_kt)
        ld (vs_kt),a
        ld (vs_kt+1),a
        ld (vs_kt+2),a
        ld (vs_kt+3),a
        ld hl,(p_camy)
        ld (vs_cy),hl
        ld (vs_cy+2),hl
        ld (vs_cy+4),hl
        xor a
        call vs_mirror
        ld a,1
        call vs_mirror
        ld a,2
        jp vs_mirror

; A = pagina: righe 0-3 della pagina copiate nelle righe 192-195 (la cucitura dell'anello: se il ritorno a capo cade qualche pixel
; in ritardo si vede la copia, non il contenuto che sta oltre l'anello)
vs_mirror:
        ld c,a
        ld hl,P
        xor a
        ld (hl),a               ; SX = 0
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a               ; SY = pagina*256
        inc hl
        ld (hl),c
        inc hl
        xor a
        ld (hl),a               ; DX
        inc hl
        ld (hl),a
        inc hl
        ld (hl),192             ; DY
        inc hl
        ld (hl),c
        inc hl
        xor a
        ld (hl),a               ; NX = 256
        inc hl
        ld (hl),1
        inc hl
        ld (hl),4               ; NY
        inc hl
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),0xD0
        ld hl,P
        jp vdp_cmd

vs_mirror_d:
        ld a,(p_tall)
        or a
        ret z
        ld a,(sw_D)
        jr vs_mirror

; da sw_update_i: camera Y della vista D
vs_store_cy:
        ld a,(p_tall)
        or a
        ret z
        ld a,(sw_D)
        add a,a
        ld e,a
        ld d,0
        ld hl,vs_cy
        add hl,de
        ld de,(p_camy)
        ld (hl),e
        inc hl
        ld (hl),d
        ret

; ------------------------------------------------------------------------- mostra: eventi della interruzione di linea
; HL = camera X della pagina sw_S (da sw_show_i)
sw_show_t:
        call irq_regs           ; C = R#27, B = R#26
        ld a,(sw_S)
        add a,a
        ld e,a
        ld d,0
        ld hl,vs_cy
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)               ; DE = camera Y della pagina
        ex de,hl
        ld de,192
sst_m:  or a
        sbc hl,de
        jr nc,sst_m
        add hl,de               ; L = camY mod 192 = prima riga dell'anello in cima al gioco
        ld a,l
        cp 190
        jr c,sst_k
        xor a                   ; 190-191: si arrotonda alla cucitura (scarto <= 2 px)
sst_k:  ld d,a                  ; D = v
        push bc
        cp 21                   ; strisce blu (sprite 10-12) sulla riga 184 contro il trattino a sinistra del filetto dell'HUD basso:
        jr c,sst_y1             ; gli sprite seguono R#23, quindi Y = riga dell'anello vista dalla riga 184 con R#23 prima del cambio - 1:
        add a,239               ; con la cucitura (v >= 21) R#23 = v - 200 -> v - 17, senza v + 175
        jr sst_y2
sst_y1: add a,175
sst_y2: ld e,a
        ld hl,0x7600+40
        call vram_w
        ld b,3
        ld c,0
sst_sl: ld a,e
        out (0x98),a
        ld a,c
        out (0x98),a
        ld a,252
        out (0x98),a
        xor a
        out (0x98),a
        ld a,c
        add a,16
        ld c,a
        djnz sst_sl
        ld a,216
        out (0x98),a
        pop bc
        ld a,d
        sub 8
        di
        ld hl,isr_ev+1          ; evento 0 (riga 8): R#23 = v - 8, scroll, pagina mostrata
        ld (hl),a
        inc hl
        ld (hl),b
        inc hl
        ld (hl),c
        inc hl
        ld a,(sw_S)
        add a,a
        add a,a
        add a,a
        add a,a
        add a,a
        or 0x1F
        ld (hl),a
        ; eventi 1 (cucitura) e 2 (HUD basso): li ricava la ISR dai parametri dell'evento 0 che ha appena applicato (irq.asm, isr_n2),
        ; cosi' nello stesso fotogramma restano coerenti anche se questo aggiornamento cade a meta' schermo (fotogramma in ritardo):
        ; prima la cucitura (R#23 dell'evento 1) poteva prendere la camera nuova mentre la parte alta era gia' stata disegnata con la vecchia
        jp vei

; ------------------------------------------------------------------------- camera Y
; p_ymin/p_ymax (coordinate di finestra) degli eroi vivi; Z se non ce n'e'
cy_minmax:
        ld hl,0x7FFF
        ld (p_ymin),hl
        ld hl,0xF000
        ld (p_ymax),hl
        ld a,(p_two)
        or a
        jr nz,cm_2
        ld a,(p_dead)
        or a
        jr nz,cm_no
        ld hl,(p_y)
        ld (p_ymin),hl
        ld (p_ymax),hl
        or 1                    ; NZ
        ret
cm_2:   ld ix,HS0
        call wc_one
        ld ix,HS1
        call wc_one
        ld hl,(p_ymin)
        ld de,0x7FFF
        or a
        sbc hl,de
        jr z,cm_no
        or 1
        ret
cm_no:  xor a                   ; Z
        ret

; HL = camera Y desiderata: l'eroe (o il punto medio dei due) al centro, entro [ymax-160, ymin] e 0..336
cy_target:
        ld hl,(p_ymin)
        ld de,(p_ymax)
        add hl,de
        srl h
        rr l                    ; media (finestra)
        call cy_lvl             ; HL = media di livello
        ld de,80
        or a
        sbc hl,de               ; centro: y + 8 - 88
        ld (vm_dy),hl           ; T = bersaglio
        ld hl,(p_ymin)
        call cy_lvl             ; HL = ymin di livello: la camera non sta sotto di lui
        ld de,(vm_dy)
        or a
        sbc hl,de               ; ymin - T (con segno)
        jp p,ct_a
        ld hl,(p_ymin)
        call cy_lvl
        ld (vm_dy),hl           ; T = ymin
ct_a:   ld hl,(p_ymax)
        call cy_lvl
        ld de,160
        or a
        sbc hl,de               ; pavimento = ymax di livello - 160 (puo' essere negativo)
        ex de,hl                ; DE = pavimento
        ld hl,(vm_dy)
        or a
        sbc hl,de               ; T - pavimento
        jp p,ct_b
        ld (vm_dy),de           ; T = pavimento
ct_b:   ld hl,(vm_dy)
        bit 7,h
        jr z,ct_p
        ld hl,0
ct_p:   ld a,(p_flat)
        or a
        ld de,CAMYMAX
        jr z,ct_q
        ld de,16                ; livello piatto: 192 - 176
ct_q:   push hl
        or a
        sbc hl,de
        pop hl
        ret c
        ex de,hl
        ret

; A = riga di finestra desiderata -> A = min(A, riga massima): CRMAX, 0 per i livelli piatti
cr_clamp:
        ld d,a
        ld a,(p_flat)
        or a
        ld a,CRMAX
        jr z,cc_1
        xor a
cc_1:   cp d
        ret c
        ld a,d
        ret

; HL = y di finestra -> HL = y di livello (+ cr*16)
cy_lvl:
        ld a,(p_cr)
        ld e,a
        ld d,0
        ex de,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,de
        ret

; HL = bersaglio -> p_camy si avvicina (zona morta 8 px, passo 1..6)
cy_step:
        ld de,(p_camy)
        or a
        sbc hl,de
        ret z
        jr c,cs_n
        ld a,h
        or a
        ld a,6
        jr nz,cs_pu
        ld a,l
        cp 9
        ret c
        sub 8
        srl a
        srl a
        inc a
        cp 7
        jr c,cs_pu
        ld a,6
cs_pu:  ld e,a
        ld d,0
        ld hl,(p_camy)
        add hl,de
        ld (p_camy),hl
        ret
cs_n:   call neg_hl
        ld a,h
        or a
        ld a,6
        jr nz,cs_pd
        ld a,l
        cp 9
        ret c
        sub 8
        srl a
        srl a
        inc a
        cp 7
        jr c,cs_pd
        ld a,6
cs_pd:  ld e,a
        ld d,0
        ld hl,(p_camy)
        or a
        sbc hl,de
        ld (p_camy),hl
        ret

; la finestra logica segue la camera: riga di cima kt della camera = cr. Prima c'era un'isteresi (kt in [cr, cr+1]): con kt = cr+1 l'ultima
; riga visibile (kt+11) restava fuori da MAP e un eroe che cadeva fino al pavimento dell'ultima riga di BIG moriva ("sotto la mappa", tclass)
; prima che la camera in ritardo facesse scorrere la finestra
cy_window:
        call vs_camrow
        ld b,a                  ; kt
        ld a,(p_cr)
        cp b
        ret z                   ; kt = cr
        ld a,b                  ; cr = kt
cw_cl:  call cr_clamp
        ld b,a
        ld a,(p_cr)
        cp b
        ret z
        ld a,b
        jp win_shift_i

; ogni fotogramma (da pls_cm): camera Y e finestra logica
win_check_i:
        ld a,(p_tall)
        or a
        ret z
        call flat_xmin          ; l'eroe non esce a sinistra dello schermo (lo sprite software sparirebbe)
        call cy_minmax
        ret z
        call cy_target
        call cy_step
        ld a,(p_two)
        or a
        call nz,cy_ceil
        jp cy_window

; due giocatori: nessuno sale sopra la camera (muro invisibile al bordo alto)
cy_ceil:
        ld ix,HS0
        call cc_one
        ld ix,HS1
cc_one: ld a,(ix+HO_DEAD)
        or a
        ret nz
        ld l,(ix+HO_Y)
        ld h,(ix+HO_Y+1)
        call cy_lvl
        ld de,(p_camy)
        or a
        sbc hl,de               ; y di livello - camera
        ret p
        ld hl,(p_camy)
        ld a,(p_cr)
        ld c,a
        ld b,0
        sla c
        rl b
        sla c
        rl b
        sla c
        rl b
        sla c
        rl b                    ; cr*16
        or a
        sbc hl,bc               ; camera - cr*16 = y di finestra del bordo alto
        ld (ix+HO_Y),l
        ld (ix+HO_Y+1),h
        xor a
        ld (ix+HO_VY),a
        ld (ix+HO_VY+1),a
        ret

; punto di ripartenza / inizio: camera Y subito sull'eroe (senza zona morta), finestra di conseguenza (da win_fit_i, tall_init)
cy_snap:
        ld hl,(p_y)
        ld (p_ymin),hl
        ld (p_ymax),hl
        call cy_target
        ld (p_camy),hl
        call vs_camrow
        ld b,a
        ld a,(p_cr)
        ld c,a
        ld a,b
        call cr_clamp
        cp c
        ret z
        jp win_shift_i

; ------------------------------------------------------------------------- una cella e' cambiata (finestra): BIG la segue
tall_wt_i:
        call tile_ptr           ; HL = &MAP[bo_row][bo_col]
        ld a,(hl)
        push af
        ld a,(p_cr)
        ld hl,bo_row
        add a,(hl)              ; riga di livello
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,BIG
        add hl,de
        ld a,(bo_col)
        cp BIGW
        jr c,tw_c
        sub BIGW                ; livello piatto: meta' destra, righe 16-27
        ld de,1024
        add hl,de
tw_c:   ld e,a
        ld d,0
        add hl,de
        pop af
        ld (hl),a
        ret

; stessa cosa di sw_cell_i ma per l'anello verticale: la casella (riga di livello cr+bo_row) in ogni pagina che la contiene
sw_cell_t:
        ld a,(bo_row)
        push af
        ld hl,p_cr
        add a,(hl)
        ld (vm_t2),a            ; riga di livello
        ld a,3
sct_l:  ld (sx_pg),a
        ld (bc_pg),a
        ld e,a
        ld d,0
        ld hl,vs_kt
        add hl,de
        ld a,(hl)
        ld (vm_t3),a            ; riga di cima della pagina
        ld b,a
        ld a,(vm_t2)
        sub b
        jr c,sct_n
        cp MAPH
        jr nc,sct_n
        ld a,(vm_t3)
        call vs_setkt
        ld a,(vm_t2)
        call vs_mod12
        ld (bo_row),a           ; casella
        ld a,(sx_pg)
        add a,a
        ld e,a
        ld d,0
        ld hl,sw_lo
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld (r_lo),de
        call ring_cell_hw
sct_n:  ld a,(sx_pg)
        or a
        jr z,sct_e
        dec a
        jr sct_l
sct_e:  pop af
        ld (bo_row),a
        ret

; x dell'eroe >= cam + 6 (e quindi >= 6): lo sprite e' disegnato 5 px a sinistra di x, non deve uscire dallo schermo (p_x e i due blocchi HS)
flat_xmin:
        ld hl,p_x
        call fx_one
        ld hl,HS0+HO_X
        call fx_one
        ld hl,HS1+HO_X
fx_one: ld e,(hl)
        inc hl
        ld d,(hl)
        push hl
        bit 7,d
        jr nz,fx_fix
        ld hl,(p_cam)
        ld bc,6
        add hl,bc
        or a
        sbc hl,de               ; limite - x
        jr z,fx_ok
        bit 7,h
        jr nz,fx_ok
fx_fix: ld hl,(p_cam)
        ld bc,6
        add hl,bc
        ex de,hl
        pop hl
        ld (hl),d
        dec hl
        ld (hl),e
        ret
fx_ok:  pop hl
        ret
