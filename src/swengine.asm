; swengine.asm - motore degli sprite software (vedi swspr.asm): vive nel segmento 3 (finestra A000)
; mostra la pagina sw_S con la sua camera
sw_show_i:
        ld a,(irq_on)
        or a
        jr nz,ss_h              ; livelli alti: la pagina la cambia la ISR alla riga 8 (R#2 nell'evento 0)
        ld a,(sw_S)
        add a,a
        add a,a
        add a,a
        add a,a
        add a,a
        or 0x1F
        ld e,2
        call wrreg
ss_h:   ld a,(sw_S)
        add a,a
        ld e,a
        ld d,0
        ld hl,sw_cam
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld a,(irq_on)
        or a
        jp z,ring_setregs
        jp sw_show_t            ; livelli alti: eventi della interruzione di linea (vscroll.asm)

; ------------------------------------------------------------------------- riempimento (inizio prova, rinascita)
sw_fill_i:                        ; HL = camera
        push hl
        call vs_fill_kt         ; livelli alti: mappatura caselle dell'anello verticale
        pop hl
        ld (p_cam),hl
        inc hl
        res 0,l
        ld (sw_t),hl
        ld (sw_lo+6),hl         ; master
        ld (r_lo),hl
        ld a,3
        ld (bc_pg),a
        ld de,256
        ld b,h
        ld c,l
        add hl,de
        ld d,b
        ld e,c                  ; DE = lo, HL = lo+256
        xor a
        ld (r_r0),a
        ld a,(p_vr1)
        ld (r_r1),a
        call ring_strip
        ld hl,(sw_t)
        ld (sw_lo),hl
        ld (sw_lo+2),hl
        ld (sw_lo+4),hl
        xor a
        ld (sx_pg),a
sf_cp:  ld hl,P                 ; HMMM master (0,768) -> pagina sx_pg, 256x192
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),3
        inc hl
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld a,(p_voff)
        ld (hl),a
        inc hl
        ld a,(sx_pg)
        ld (hl),a
        inc hl
        xor a
        ld (hl),a
        inc hl
        ld (hl),1
        inc hl
        ld a,(p_vh)
        ld (hl),a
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
        call vdp_cmd
        ld a,(sx_pg)
        inc a
        ld (sx_pg),a
        cp 3
        jr nz,sf_cp
        call hud_fill_all_i     ; HUD dei livelli alti nelle tre viste
        call vs_fill_set
        ld hl,(p_cam)
        ld (sw_cam),hl
        ld (sw_cam+2),hl
        ld (sw_cam+4),hl
        ld hl,SWOK
        ld de,SWOK+1
        ld bc,SWN*3-1
        ld (hl),0
        ldir
        xor a
        ld (sw_S),a
        call vdp_wait
        jp sw_show_i

; ------------------------------------------------------------------------- aggiornamento di un fotogramma
sw_update_i:
        ld a,(sw_S)
        inc a
        cp 3
        jr c,su1
        xor a
su1:    ld (sw_D),a
        inc a
        cp 3
        jr c,su2
        xor a
su2:    ld (sw_E),a
        ld hl,(sw_lo+6)         ; master: le strisce entrano come tile
        ld (r_lo),hl
        ld a,3
        ld (bc_pg),a
        call vm_rows_master     ; livelli alti: righe entranti nel master
        ld hl,(p_cam)
        call sws_to             ; (come ring_strips_to, ma con le caselle vuote fuse: vedi sws_seg)
        ld hl,(r_lo)
        ld (sw_lo+6),hl
        xor a
        ld (sw_vn),a            ; nessuna copia verso D in corso
        ld (sw_vf),a
        ld a,(p_tall)           ; righe intere entranti nella vista D (camera Y): si aspetta il VDP prima di ogni disegno
        or a
        jr z,su_nv
        ld a,(sw_D)
        ld e,a
        ld d,0
        ld hl,vs_kt
        add hl,de
        ld a,(vs_kt+3)
        cp (hl)
        jr z,su_nv
        ld a,1
        ld (sw_vf),a
su_nv:  call vm_rows_view       ; livelli alti: righe entranti nella vista D
        call sw_view_strip      ; vista D: le stesse colonne, copiate dal master (sw_vx/sw_vn)
        ; (niente copia della cucitura qui: la fa vs_mirror_d dopo gli sprite. Una prima copia identica costava ~3 ms di
        ; attesa del VDP a ogni fotogramma, e camminando con la camera che scorre il ciclo sforava il vblank)
        call hud_frame_i        ; HUD dei livelli alti (hud.asm)
        call sw_objs            ; lista degli oggetti: nemici, eroe
        call bul_tick_i         ; proiettili: movimento, urti e oggetti 10-11
        ; Prima si disegnano gli oggetti nella vista D (CPU) mentre il VDP copia la striscia entrante: si aspetta il VDP solo
        ; se l'oggetto tocca le colonne copiate (sw_dwait). Poi le cancellazioni nella vista E (comandi VDP, pagina diversa).
        ; Prima c'era un'attesa fissa della copia (~2,5 ms con la camera che scorre) prima di ogni disegno.
        xor a
        ld (sw_j),a
sud_l:  call sw_dwait
        call sw_draw
        ld a,(sw_j)
        inc a
        ld (sw_j),a
        cp SWN
        jr nz,sud_l
        xor a
        ld (sw_j),a
sue_l:  call sw_erase           ; vista E: via lo sprite vecchio
        ld a,(sw_j)
        inc a
        ld (sw_j),a
        cp SWN
        jr nz,sue_l
        call vs_mirror_d        ; la copia della cucitura deve includere anche gli sprite appena disegnati (righe 0-3 dell'anello)
        ld a,(sw_D)
        add a,a
        ld e,a
        ld d,0
        ld hl,sw_cam
        add hl,de
        ld de,(p_cam)
        ld (hl),e
        inc hl
        ld (hl),d
        jp vs_store_cy

; prima del disegno dell'oggetto sw_j in D: se una copia verso D e' in corso e l'oggetto (x dell'anello [rx, rx+16)) tocca
; le colonne copiate [sw_vx, sw_vx+sw_vn) (modulo 256), o se entrano righe intere, si aspetta la fine dei comandi VDP
sw_dwait:
        ld a,(sw_vf)
        or a
        jr nz,sdw_w
        ld a,(sw_vn)
        or a
        ret z
        ld a,(sw_j)
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,SWO
        add hl,de
        ld a,(hl)
        cp 0xFF
        ret z                   ; oggetto assente
        inc hl
        ld a,(hl)
        and 0xFE                ; x dell'anello
        ld c,a
        ld hl,sw_vx
        sub (hl)                ; (rx - vx) mod 256 < n: l'oggetto comincia dentro la striscia
        ld hl,sw_vn
        cp (hl)
        jr c,sdw_w
        ld a,(sw_vx)
        sub c                   ; (vx - rx) mod 256 < 16: la striscia comincia dentro l'oggetto
        cp 16
        ret nc
sdw_w:  xor a
        ld (sw_vn),a
        ld (sw_vf),a
        jp vdp_wait

; ---- strisce entranti nel master (copia di ring_strips_to / ring_strip / ring_seg di ring.asm, che sta nella pagina 1 piena).
; ring_seg disegna ogni casella della colonna con blit_cell: un HMMM per casella, ognuno in attesa del precedente, e il
; ritaglio ricalcolato ogni volta. Con la camera che scorre erano ~6 ms per fotogramma e il ciclo sforava il vblank
; (gioco e musica rallentati). Qui il ritaglio si calcola una volta per colonna e le caselle vuote (tile 0, tutto a colore 0)
; consecutive diventano un solo HMMV.
r_run   equ FBUF+0xD6           ; caselle vuote in attesa
r_rs    equ FBUF+0xD7           ; prima riga della serie vuota
bc_sc   equ FBUF+0xD8           ; scarto della parte visibile dentro la cella
sw_vx   equ FBUF+0xD9           ; colonne dell'anello copiate verso la vista D in questo fotogramma: x
sw_vn   equ FBUF+0xDA           ; larghezza (0 = nessuna copia in corso)
sw_vf   equ FBUF+0xDB           ; 1 = righe intere copiate verso D: attesa prima del primo disegno

; HL = camera: strisce da r_lo a (cam+7)&~7 nella pagina bc_pg.
; Lo schermo mostra le x [cam+8, cam+256) (R#25 MSK nasconde gli 8 px a sinistra), quindi l'anello [lo, lo+256) va bene per
; ogni lo in [cam, cam+8]: arrotondando a 8 (invece che a 2) le strisce si disegnano una volta ogni 8 px di camera e non a ogni
; fotogramma (a 2 px per fotogramma: una volta su quattro). Master e viste usano lo stesso lo (sw_view_strip copia dal master).
sws_to: ld de,7
        add hl,de
        ld a,l
        and 0xF8
        ld l,a
        ld (r_nlo),hl
        ld de,(r_lo)
        or a
        sbc hl,de
        jr z,swt_e
        xor a
        ld (r_r0),a
        ld a,(p_vr1)
        ld (r_r1),a
        bit 7,h
        jr nz,swt_l
        ld hl,(r_lo)            ; verso destra: [lo+256, lo'+256)
        ld de,256
        add hl,de
        ex de,hl
        ld hl,(r_nlo)
        ld bc,256
        add hl,bc
        call sws_strip
        jr swt_e
swt_l:  ld de,(r_nlo)           ; verso sinistra: [lo', lo)
        ld hl,(r_lo)
        call sws_strip
swt_e:  ld hl,(r_nlo)
        ld (r_lo),hl
        ret

; striscia di mondo [DE, HL) per le righe r0..r1
sws_strip:
        ld (r_a),de
        ld (r_z),hl
sws_l:  ld hl,(r_a)
        ld de,(r_z)
        or a
        sbc hl,de
        ret nc
        ld hl,(r_a)
        ld l,255
        inc hl                  ; prossimo confine dell'anello
        ld de,(r_z)
        push hl
        or a
        sbc hl,de
        pop hl
        jr c,sws_s
        ex de,hl
sws_s:  push hl
        call sws_seg
        pop hl
        ld (r_a),hl
        jr sws_l

; segmento [r_a, HL) sullo stesso giro dell'anello
sws_seg:
        ld (r_e),hl
        ld a,(r_a)
        ld l,a
        ld h,0
        ld de,16
        add hl,de
        ld (bc_w0),hl           ; finestra (bias +16)
        ld hl,(r_e)
        ld de,(r_a)
        or a
        sbc hl,de
        ld de,(bc_w0)
        add hl,de
        ld (bc_w1),hl
        ld hl,(r_a)
        call div16
        ld (r_c),a
        ld hl,(r_e)
        dec hl
        call div16
        ld (bs_c1),a
sws_c:  xor a
        ld (r_tf),a
        ld (r_run),a
        ld a,(r_c)
        and 15
        add a,a
        add a,a
        add a,a
        add a,a
        ld l,a
        ld h,0
        ld de,16
        add hl,de
        ld (bc_x),hl            ; origine della cella nell'anello (bias +16)
        call sws_clip
        jp c,sws_n              ; colonna fuori dalla finestra
        ld a,(r_r0)
        ld (bs_r),a
sws_r:  ld a,(bs_r)
        ld (bc_r),a
        ld a,(p_tall)
        or a
        jr z,sws_m
        call tf_t
        jr sws_b
sws_m:  ld a,(bc_r)
        ld h,a
        ld l,0
        srl h
        rr l
        ld de,MAP
        add hl,de
        ld a,(r_c)
        ld e,a
        ld d,0
        add hl,de
        ld a,(hl)
sws_b:  or a
        jr nz,sws_t
        ld hl,r_run             ; casella vuota: si allunga la serie
        ld a,(hl)
        or a
        jr nz,sws_ri
        ld a,(bs_r)
        ld (r_rs),a
sws_ri: inc (hl)
        jr sws_nx
sws_t:  push af
        call sws_flush
        pop af
        call sws_tile
sws_nx: ld a,(r_r1)
        ld hl,bs_r
        cp (hl)
        jr z,sws_f
        inc (hl)
        jr sws_r
sws_f:  call sws_flush
sws_n:  ld a,(r_c)
        ld hl,bs_c1
        cp (hl)
        ret z
        inc a
        ld (r_c),a
        jp sws_c

; parte visibile della colonna (come blit_cell): imposta DX, NX, pagina in P e bc_sc; C = niente da disegnare
sws_clip:
        ld hl,(bc_x)            ; vis0 = max(x, w0)
        ld de,(bc_w0)
        or a
        sbc hl,de
        ld hl,(bc_x)
        jr nc,swc0
        ld hl,(bc_w0)
swc0:   ld (bc_v0),hl
        ld hl,(bc_x)            ; vis1 = min(x+16, w1)
        ld de,16
        add hl,de
        ld de,(bc_w1)
        push hl
        or a
        sbc hl,de
        pop hl
        jr c,swc1
        ex de,hl
swc1:   ld de,(bc_v0)
        or a
        sbc hl,de               ; NX = vis1 - vis0
        jr z,swc_e
        jr c,swc_e
        ld a,l
        ld (P+8),a              ; NX
        xor a
        ld (P+9),a
        ld (P+11),a             ; NY alto
        ld (P+12),a             ; colore (HMMV) = 0
        ld (P+13),a             ; ARG
        ex de,hl
        ld de,16
        or a
        sbc hl,de
        ld (P+4),hl             ; DX = vis0 - 16
        ld a,(bc_pg)
        ld (P+7),a              ; DY alto = pagina
        ld a,(bc_v0)
        ld hl,bc_x
        sub (hl)
        ld (bc_sc),a
        or a
        ret
swc_e:  scf
        ret

; A = riga dell'anello -> A = DY basso (riga*16, piu' p_voff nelle viste)
sws_dy: add a,a
        add a,a
        add a,a
        add a,a
        ld c,a
        ld a,(bc_pg)
        cp 3
        ld a,c
        ret z
        ld hl,p_voff
        add a,(hl)
        ret

; A = tile (non vuoto) nella riga bc_r: HMMM dal tileset
sws_tile:
        ld (bc_t),a
        and 15
        add a,a
        add a,a
        add a,a
        add a,a
        ld hl,bc_sc
        add a,(hl)
        ld (P+0),a              ; SX
        xor a
        ld (P+1),a
        ld a,(bc_t)
        call tile_sy
        ld (P+2),hl             ; SY
        ld a,(bc_r)
        call sws_dy
        ld (P+6),a
        ld a,16
        ld (P+10),a             ; NY
        ld a,0xD0
        ld (P+14),a
        ld hl,P
        jp vdp_cmd

; serie di caselle vuote in attesa: un solo HMMV a colore 0
sws_flush:
        ld a,(r_run)
        or a
        ret z
        add a,a
        add a,a
        add a,a
        add a,a
        ld (P+10),a             ; NY = caselle * 16 (al massimo 192)
        xor a
        ld (r_run),a
        ld a,(r_rs)
        call sws_dy
        ld (P+6),a
        ld a,0xC0               ; HMMV
        ld (P+14),a
        ld hl,P
        jp vdp_cmd

; lista oggetti SWO (SWN x 4 byte: frame, x (2), y; frame 0xFF = assente): 0-7 nemici, 8 giocatore 2, 9 giocatore 1.
; Si disegnano nell'ordine: gli ultimi stanno sopra.
sw_objs:
        ld ix,ENT
        ld hl,SWO
        ld b,E_MAX
so_e:   ld a,(ix+0)
        or a
        jp z,so_off
        ld a,(ix+5)             ; sprite scelto nelle proprieta' (0 = quello del tipo)
        or a
        jr nz,so_k
        ld a,(ix+0)
so_k:   dec a                   ; 0 soldato, 1 medico, 2 poliziotto
        ld e,a
        ld a,(ix+4)             ; stordito (enemy.asm): SWF_STUN + 4*sprite + 2*verso + posa (cambia ogni 16 fotogrammi)
        cp 2
        jr c,so_wk
        cp 2*ST_WAKE            ; negli ultimi ST_WAKE fotogrammi si alterna col passo normale (sta per svegliarsi)
        jr nc,so_st
        ld a,(p_tick)
        and 4
        jr z,so_wk
so_st:  ld a,e
        add a,a
        add a,a
        add a,SWF_STUN
        bit 0,(ix+4)
        jr z,so_s1
        add a,2
so_s1:  ld c,a
        ld a,(p_tick)
        and 16
        ld a,c
        jr z,so_r
        inc a
        jr so_r
so_wk:  ld a,e
        ld d,3                  ; un frame di animazione ogni 8 fotogrammi (medico: ogni 4)
        cp 1
        jr nz,so_s
        ld d,2
so_s:   ld a,e                  ; primo frame del tipo: 16 + 12 * tipo (SWF_GOB, SWF_BAT, SWF_POL)
        add a,a
        add a,e
        add a,a
        add a,a
        add a,SWF_GOB
        ld c,a
        ld e,d
        push hl                 ; la posa segue lo spazio percorso, cosi' da fermo non si anima
        ld l,(ix+1)
        ld h,(ix+2)
        ld a,(ix+0)
        dec a
        jr nz,so_sh             ; pipistrello: 1 px a fotogramma, solo x (ondeggia)
        dec e                   ; goblin: 1 px ogni 2 fotogrammi, un passo di scorrimento in meno
        ld a,l                  ; x + y (sulle scale si muove solo y)
        add a,(ix+3)
        ld l,a
        jr nc,so_sh
        inc h
so_sh:  srl h
        rr l
        dec e
        jr nz,so_sh
        ld a,l                  ; HL mod 6 (16 e 256 valgono 4 modulo 6): ciclo 0-5 senza salti
        rrca
        rrca
        rrca
        rrca
        and 15
        add a,h
        add a,a
        add a,a
        ld h,a
        ld a,l
        and 15
        add a,h
so_m6:  sub 6
        jr nc,so_m6
        add a,6
        pop hl
        add a,c
        bit 0,(ix+4)
        jr z,so_r
        add a,6                 ; verso sinistra: nella tavola le pose sono in ordine inverso, e infatti x cala
so_r:   ld (hl),a
        inc hl
        ld a,(ix+1)
        ld (hl),a
        inc hl
        ld a,(ix+2)
        ld (hl),a
        inc hl
        ld a,(ix+3)
        ld (hl),a
        inc hl
        jr so_n
so_off: ld (hl),0xFF
        inc hl
        inc hl
        inc hl
        inc hl
so_n:   ld de,8
        add ix,de
        dec b
        jp nz,so_e
        ld a,(p_two)
        or a
        jr nz,so_2p
        ld (hl),0xFF            ; 8: giocatore 2 assente
        inc hl
        inc hl
        inc hl
        inc hl
        ld a,(p_dead)           ; 9: giocatore 1 (blocco attivo)
        or a
        ld e,SWF_HDIE
        ld bc,(p_climb)         ; (C)
        call nz,hd_fr
        jr nz,so_f1
        ld a,(p_climb)
        or a
        jr z,so_n1
        ld a,(p_y)              ; sulla scala: di schiena, il frame cambia ogni 4 px
        ld b,SWF_CLIMB1
        call cl_fr
        jr so_i1
so_n1:  ld a,(p_frame)
        add a,SWF_HERO1
so_i1:  ld de,p_inv
        call bk_fr
so_f1:  ld (hl),a
        inc hl
        ld a,(p_x)
        ld (hl),a
        inc hl
        ld a,(p_x+1)
        ld (hl),a
        inc hl
        ld a,(p_y)
        ld (hl),a
        ret
so_2p:  ld iy,HS1               ; 8: giocatore 2
        ld c,SWF_HERO2
        ld b,SWF_CLIMB2
        call so_hero
        ld iy,HS0               ; 9: giocatore 1
        ld c,SWF_HERO1
        ld b,SWF_CLIMB1
so_hero:
        ld a,(iy+HO_DEAD)
        or a
        jr z,so_hv
        ld e,SWF_HDIE           ; morto: C = SWF_HERO1 (0) / SWF_HERO2 (8)
        bit 3,c
        jr z,so_hd
        ld e,SWF_HDIE+3
so_hd:  ld c,(iy+20)
        call hd_fr
        jr so_fc
so_hv:  ld a,(iy+20)            ; p_climb salvato
        or a
        ld a,(iy+15)            ; p_frame salvato
        jr z,so_nc
        ld a,(iy+HO_Y)
        call cl_fr
        jr so_iv
so_nc:  add a,c
so_iv:  ld de,p_inv
        bit 3,c                 ; (SWF_HERO2)
        jr z,so_ib
        inc de
so_ib:  call bk_fr
so_fc:  ld (hl),a
        inc hl
        ld a,(iy+HO_X)
        ld (hl),a
        inc hl
        ld a,(iy+HO_X+1)
        ld (hl),a
        inc hl
        ld a,(iy+HO_Y)
        ld (hl),a
        inc hl
        ret
; eroe vivo: A = frame, DE = suo p_inv -> A = frame, o 0xFF (nascosto) nei tratti spenti del lampeggio; scala il contatore.
; Travestito (p_cst): lo stesso frame in divisa; alla fine si alterna con quello normale
bk_fr:  ld c,a
        ld a,(de)
        or a
        jr z,bk_e
        dec a
        ld (de),a
        and 4
        jr z,bk_e
        ld c,0xFF
bk_e:   set 1,e                 ; p_cst
        ld a,(de)
        or a
        jr z,bk_n
        cp CST_END
        jr nc,bk_c
        and 2
        jr z,bk_n
bk_c:   ld a,c
        cp 0xFF
        ret z
        cp SWF_HERO2+8          ; 0-15 a terra
        jr c,bk_a
        cp SWF_CLIMBM
        jr nc,bk_m
        and 1                   ; sulle scale (SWF_CLIMB1 e SWF_CLIMB2 sono pari): pose a, b
        add a,16
        jr bk_a
bk_m:   ld a,18                 ; posa di mezzo
bk_a:   add a,SWF_COP
        ret
bk_n:   ld a,c
        ret

; frame dell'eroe morto. A = fotogrammi che mancano (DEAD_T..1), E = sua prima posa, C = p_climb (da morto: 1 = ha la
; lapide) -> A, NZ: colpito, si accascia, a terra, nuvola, lapide che spunta e resta
hd_fr:  cp TOMB_T
        jr c,hdf_t
        cp TOMB_T+25
        jr nc,hdf_e
        inc e
        cp TOMB_T+22
        jr nc,hdf_e
        inc e
        cp TOMB_T+12
        jr nc,hdf_e
        ld e,SWF_PUFF
        cp TOMB_T+8
        jr nc,hdf_e
        inc e
        cp TOMB_T+4
        jr nc,hdf_e
        inc e
        jr hdf_e
hdf_t:  ld e,0xFF
        bit 0,c
        jr z,hdf_e
        ld e,SWF_TOMB
        cp TOMB_T-4
        jr nc,hdf_e
        inc e
        cp TOMB_T-8
        jr nc,hdf_e
        inc e
hdf_e:  ld a,e
        or a
        ret

; frame dell'eroe sulla scala. A = y, B = SWF_CLIMB1 / SWF_CLIMB2 -> A: ciclo a, m, b, m (un passo ogni 4 px), m = SWF_CLIMBM + giocatore
cl_fr:  rrca
        rrca
        and 3
        bit 0,a
        jr nz,clf_m
        rrca                    ; 0 -> a, 2 -> b
        add a,b
        ret
clf_m:  ld a,b
        sub SWF_CLIMB1
        rrca                    ; 0 giocatore 1, 1 giocatore 2
        add a,SWF_CLIMBM
        ret

; vista D: copia la striscia [lo_D, nuovo lo) dal master
sw_view_strip:
        ld a,(sw_D)
        add a,a
        ld e,a
        ld d,0
        ld hl,sw_lo
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)               ; DE = lo della vista
        push hl
        ld hl,(sw_lo+6)
        or a
        sbc hl,de               ; nuovo - vecchio
        jr nz,svs_m
        pop hl
        ret
svs_m:  bit 7,h
        jr nz,svs_left
        ld a,l                  ; verso destra: colonne [lo+256, nlo+256): x = lo & 255
        ld (sx_n),a
        ld a,e
        ld (sx_x),a
        jr svs_do
svs_left:
        call neg_hl             ; verso sinistra: [nlo, lo): x = nlo & 255
        ld a,l
        ld (sx_n),a
        ld a,e
        sub l
        ld (sx_x),a
svs_do: ld a,(sx_x)             ; per sw_dwait
        ld (sw_vx),a
        ld a,(sx_n)
        ld (sw_vn),a
        xor a
        ld (sx_y),a
        ld a,(p_vh)
        ld (sx_h),a
        ld a,(sw_D)
        ld (sx_pg),a
        call sw_cp
        pop hl
        ld de,(sw_lo+6)
        ld (hl),d
        dec hl
        ld (hl),e
        ret

; HMMM dal master: x = sx_x, larghezza sx_n (anche a cavallo della cucitura), riga sx_y, altezza sx_h, verso la pagina sx_pg
sw_cp:  ld a,(sx_n)
        or a
        ret z
        ld b,a
        ld a,(sx_x)
        add a,b
        jr nc,sx_one
        jr z,sx_one
        ld a,(sx_x)             ; a cavallo: prima parte [x, 256), seconda [0, n-(256-x))
        ld c,a
        xor a
        sub c
        ld (sx_t),a             ; n1 = 256 - x
        ld a,b
        ld hl,sx_t
        sub (hl)
        ld (sx_n2),a
        ld a,(sx_t)
        call sx_do
        xor a
        ld (sx_x),a
        ld a,(sx_n2)
        jr sx_do
sx_one: ld a,b
sx_do:  ld (sx_t),a             ; a cavallo della cucitura verticale dell'anello (192 righe): due comandi
        ld a,(sx_y)
        ld c,a
        ld a,(sx_h)
        add a,c
        jr c,sxy_s
        cp 193
        jr c,sx_d1
sxy_s:  ld a,(sx_y)
        ld c,a
        ld a,192
        sub c
        ld b,a                  ; B = righe prima della cucitura
        ld a,(sx_h)
        sub b
        ld (vm_t3),a            ; righe dopo la cucitura
        ld a,(sx_h)
        push af
        ld a,c
        push af
        ld a,b
        ld (sx_h),a
        call sx_d1
        xor a
        ld (sx_y),a
        ld a,(vm_t3)
        ld (sx_h),a
        call sx_d1
        pop af
        ld (sx_y),a
        pop af
        ld (sx_h),a
        ret
sx_d1:
        ld hl,P
        ld a,(sx_x)
        ld (hl),a
        inc hl
        ld (hl),0
        inc hl
        ld a,(sx_y)
        ld (hl),a
        inc hl
        ld (hl),3               ; SY = 768 + y
        inc hl
        ld a,(sx_x)
        ld (hl),a
        inc hl
        ld (hl),0
        inc hl
        ld a,(sx_y)
        ld c,a
        ld a,(p_voff)
        add a,c
        ld (hl),a
        inc hl
        ld a,(sx_pg)
        ld (hl),a
        inc hl
        ld a,(sx_t)
        ld (hl),a
        inc hl
        ld (hl),0
        inc hl
        ld a,(sx_h)
        ld (hl),a
        inc hl
        ld (hl),0
        inc hl
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),0xD0
        ld hl,P
        jp vdp_cmd

; DE = pagina*SWN + oggetto corrente (A = pagina)
sw_idx: add a,a
        ld c,a
        add a,a
        add a,a
        add a,a
        add a,c                 ; pagina * SWN (18)
        ld c,a
        ld a,(sw_j)
        add a,c
        ld e,a
        ld d,0
        ret

; cancella lo sprite dell'oggetto sw_j nella vista E (se c'e')
sw_erase:
        ld a,(sw_E)
        call sw_idx
        ld hl,SWOK
        add hl,de
        ld a,(hl)
        or a
        ret z
        ld (hl),0
        ld hl,SWX
        add hl,de
        ld a,(hl)
        ld (sx_x),a
        ld hl,SWY
        add hl,de
        ld a,(hl)
        ld (sx_y),a
        ld a,16
        ld (sx_n),a
        ld (sx_h),a
        ld a,(sw_E)
        ld (sx_pg),a
        jp sw_cp

; ------------------------------------------------------------------------- disegno dell'oggetto sw_j nella vista D
sw_draw:
        ld a,(sw_j)
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld hl,SWO
        add hl,de
        ld a,(hl)
        cp 0xFF
        ret z
        ld (sw_fr),a
        inc hl
        ld c,(hl)
        inc hl
        ld b,(hl)               ; BC = x del mondo
        inc hl
        ld a,(hl)               ; y (nella finestra)
        ld hl,p_tall
        bit 0,(hl)
        jr z,sdh_l
        call sd_vt              ; livelli alti: visibile? y dell'anello in sw_ry / sw_wy
        ret c
        jr sdh_xy
sdh_l:  ld hl,p_vmax
        cp (hl)
        ret nc                  ; fuori schermo (sopra/sotto)
        ld (sw_wy),a
        ld hl,p_voff
        add a,(hl)
        ld (sw_ry),a            ; y nella vista
sdh_xy:
        ld h,b
        ld l,c
        ld de,(p_cam)
        or a
        sbc hl,de               ; x sullo schermo: solo se interamente dentro [0, 240]
        ld a,h
        or a
        ret nz
        ld a,l
        cp 241
        ret nc
        ld a,c
        and 0xFE
        ld (sw_rx),a
        ld a,(sw_D)             ; memorizza posizione e validita' per la cancellazione
        call sw_idx
        ld hl,SWOK
        add hl,de
        ld (hl),1
        ld hl,SWX
        add hl,de
        ld a,(sw_rx)
        ld (hl),a
        ld hl,SWY
        add hl,de
        ld a,(sw_wy)
        ld (hl),a
        ld a,(sw_rx)
        cp 241
        jr nc,sdh_slow          ; a cavallo della cucitura
        ld a,(sw_ry)
        cp 177
        jr nc,sdh_slow          ; a cavallo della cucitura verticale dell'anello
        and 127
        cp 113
        jr nc,sdh_slow          ; a cavallo del confine di 16 KB
        ; percorso veloce: indirizzo = D*0x8000 + y*128 + x/2
        ld a,(sw_ry)
        ld b,a
        srl a
        ld h,a
        ld a,b
        and 1
        rrca
        ld l,a
        ld a,(sw_rx)
        srl a
        add a,l
        ld l,a
        ld a,h
        rlca
        rlca
        and 3
        ld b,a
        ld a,(sw_D)
        add a,a
        add a,b
        di
        out (0x99),a            ; R#14 = A16..A14
        ld a,0x8E
        out (0x99),a
        call vei
        ld a,h
        and 0x3F
        or 0x40
        ld d,a
        ld e,l
        jp sw_callframe
sdh_slow:                       ; area di lavoro: azzera, disegna, copia con LMMM trasparente
        ld hl,P
        ld b,15
        xor a
sds_z:  ld (hl),a
        inc hl
        djnz sds_z
        ld hl,P+6               ; HMMV: DY = 736, 16x16, colore 0
        ld (hl),SWSCR_Y&255
        inc hl
        ld (hl),SWSCR_Y>>8
        inc hl
        ld (hl),16
        inc hl
        inc hl
        ld (hl),16
        ld a,0xC0
        ld (P+14),a
        ld hl,P
        call vdp_cmd
        call vdp_wait
        ld a,5                  ; 0x17000: R#14 = 5, indirizzo 14 bit = 0x3000
        di
        out (0x99),a
        ld a,0x8E
        out (0x99),a
        call vei
        ld de,0x7000
        call sw_callframe
        ld a,(sw_rx)            ; prima parte: n1 = min(16, 256 - x)
        ld b,a
        xor a
        sub b
        jr z,sds_f              ; x = 0: nessuna cucitura
        cp 16
        jr c,sds_n
sds_f:  ld a,16
sds_n:  ld c,a
        push bc
        ld hl,P
        xor a
        ld (hl),a               ; SX = 0
        inc hl
        ld (hl),a
        inc hl
        ld (hl),SWSCR_Y&255
        inc hl
        ld (hl),SWSCR_Y>>8
        inc hl
        ld a,(sw_rx)
        ld (hl),a               ; DX
        inc hl
        ld (hl),0
        inc hl
        ld a,(sw_ry)
        ld (hl),a               ; DY = D*256 + y
        inc hl
        ld a,(sw_D)
        ld (hl),a
        inc hl
        ld (hl),c               ; NX
        inc hl
        ld (hl),0
        inc hl
        ld (hl),16
        inc hl
        ld (hl),0
        inc hl
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),0x98            ; LMMM + TIMP
        call sd_cmd
        pop bc
        ld a,c
        cp 16
        ret z
        ld b,a                  ; seconda parte: [n1, 16) -> x = 0
        ld a,16
        sub b
        ld c,a
        ld hl,P
        ld (hl),b               ; SX = n1
        inc hl
        ld (hl),0
        inc hl
        ld (hl),SWSCR_Y&255
        inc hl
        ld (hl),SWSCR_Y>>8
        inc hl
        ld (hl),0               ; DX = 0
        inc hl
        ld (hl),0
        inc hl
        ld a,(sw_ry)
        ld (hl),a
        inc hl
        ld a,(sw_D)
        ld (hl),a
        inc hl
        ld (hl),c
        inc hl
        ld (hl),0
        inc hl
        ld (hl),16
        inc hl
        ld (hl),0
        inc hl
        xor a
        ld (hl),a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),0x98
        jp sd_cmd

; livelli alti: A = y (finestra) -> CF = 1 se lo sprite non e' interamente visibile; altrimenti sw_ry = sw_wy = y nell'anello (0..191)
sd_vt:  ld e,a
        ld d,0
        ld a,(p_cr)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,de               ; HL = y di livello
        push hl
        ld de,(p_camy)
        or a
        sbc hl,de               ; y - camera
        jr c,sdv_p
        ld a,h
        or a
        jr nz,sdv_p
        ld a,l
        cp 161
        jr nc,sdv_p
        pop hl
        ld de,192
sdv_m:  or a
        sbc hl,de
        jr nc,sdv_m
        add hl,de
        ld a,l                  ; y mod 192
        ld (sw_wy),a
        ld (sw_ry),a
        or a                    ; CF = 0
        ret
sdv_p:  pop hl
        scf
        ret

; copia LMMM con la tabella P (DY in P+6, NY in P+10): se sfora la cucitura verticale (192 righe) in due comandi
sd_cmd: ld hl,P
        ld a,(P+6)
        cp 177
        jp c,vdp_cmd
        ld b,a
        ld a,192
        sub b
        ld c,a                  ; righe prima della cucitura
        ld a,(P+10)
        sub c
        ld (vm_t3),a            ; righe dopo
        ld a,c
        ld (P+10),a
        push bc
        call vdp_cmd
        pop bc
        ld a,(P+2)              ; la sorgente avanza di C righe
        add a,c
        ld (P+2),a
        xor a
        ld (P+6),a
        ld a,(vm_t3)
        ld (P+10),a
        ld hl,P
        jp vdp_cmd

; DE = indirizzo VRAM (14 bit | 0x4000), R#14 gia' impostato: esegue il frame compilato sw_fr (segmento nella finestra 8000)
sw_callframe:
        ld a,(sw_fr)
        ld c,a
        ld b,0
        ld hl,swf_seg
        add hl,bc
        ld a,(hl)
        ld (BANKW),a
        ld hl,swf_adr
        add hl,bc
        add hl,bc
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld c,0x98
        ld a,1
        ld (sw_inframe),a
        call sw_jphl
        xor a
        ld (sw_inframe),a
        ld a,SCCMAP             ; la finestra 8000 serve all'SCC (audio ed effetti)
        ld (BANKW),a
        ret
sw_jphl:
        jp (hl)

; una cella della mappa e' cambiata: master e le tre viste
sw_cell_i:
        ld a,(p_tall)
        or a
        jp nz,sw_cell_t         ; anello verticale (vscroll.asm)
        ld a,(p_vr1)            ; le righe sotto l'area di gioco (HUD) non si disegnano
        ld hl,bo_row
        cp (hl)
        ret c
        ld a,3
sc_l:   ld (sx_pg),a
        ld (bc_pg),a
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
        ld a,(sx_pg)
        or a
        ret z
        dec a
        jr sc_l
