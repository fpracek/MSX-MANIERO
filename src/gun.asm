; gun.asm - possesso della pistola (pagina 1, sempre mappata: la chiamano play.asm, hud.asm e il segmento 14).
; Si parte con la sola frusta. La pistola si trova nel forziere T_CHGUN (chests.asm) e resta, anche da un livello all'altro, finche'
; chi la porta non muore: allora resta a terra dove e' morto (T_GUN, solo in gioco) e la raccoglie chi la tocca senza averne una.
; wp_has (swspr.asm): bit 0 eroe 1, bit 1 eroe 2; si azzera all'accensione, al primo avvio dei punteggi e al game over (hud.asm).

; E = eroe (0/1) -> A = suo bit di wp_has, Z = senza pistola (HL = wp_has)
wp_got: ld a,e
        inc a
        ld hl,wp_has
        and (hl)
        ret

; eroe del blocco attivo -> E (0/1), A e Z come wp_got
gd_who: ld a,(p_two)
        or a
        jr z,gw_0
        ld a,(p_cur)
gw_0:   ld e,a
        jr wp_got

; E = eroe, A = arma (0 pistola, 1 frusta): la mette in mano; con un giocatore solo anche l'etichetta dell'HUD (come wp_tg)
wp_set: ld d,0
        ld hl,wp_sel
        add hl,de
        ld (hl),a
        ld hl,s_wgun
        or a
        jr z,ws_l
        ld hl,s_wwhp
ws_l:   ld a,(p_two)
        or a
        ret nz
        ld (wp_lbl),hl
        ld (bn_t),a             ; (via l'avviso: la fascia bassa si ridisegna con l'etichetta nuova)
        ld hl,h_dirty
        set 6,(hl)
        ret

; inizio di ogni prova (view_geo_i, hud.asm): chi ha la pistola la impugna, gli altri hanno la frusta
wp_init:
        ld hl,s_wgun            ; due giocatori: l'etichetta resta "AMMO" (wp_set la cambia solo con un giocatore)
        ld (wp_lbl),hl
        ld e,1
        call wp_got
        sub 1
        sbc a,a
        and 1                   ; senza il bit: 1 = frusta
        call wp_set
        ld e,0
        call wp_got
        sub 1
        sbc a,a
        and 1
        jr wp_set

; forziere della pistola aperto dall'eroe ch_k+1 (ch_open, segmento 14): CF = 1 se ce l'ha gia' (allora munizioni piene, cho_am);
; altrimenti la prende in mano con la riserva piena, CF = 0 e HL = avviso
gun_chest:
        ld a,(ch_k+1)
        ld e,a
        call wp_got
        scf
        ret nz
        call gun_take
        ld a,5
        ld (bl_ammo),a
        ld hl,h_dirty
        set 2,(hl)
        ld hl,s_ggun
        or a
        ret

; E = eroe senza pistola (HL = wp_has): ora ce l'ha, in mano
gun_take:
        ld a,e
        inc a
        or (hl)
        ld (hl),a
        xor a
        jr wp_set

; pistola a terra toccata (t_pick, play.asm): la prende chi non ne ha; chi ce l'ha gia' ci passa sopra e la lascia all'altro
gun_pick:
        call gd_who
        ret nz
        call gun_take
        ld hl,s_ggun
        ld (bn_s),hl
        ld a,100
        ld (bn_t),a
        ld hl,h_dirty
        set 5,(hl)
        ld a,SFX_KEY
        call sfx_a
        jp tpk_rm               ; il tile sparisce dalla mappa

; eroe morto, prima di rinascere (play_physics): se aveva la pistola la perde e resta nella cella dove e' morto (p_x / p_y sono
; ancora quelli), o nella prima cella vuota sopra (morto su spuntoni o lava). Fuori dalla mappa (caduto nel vuoto) o senza celle
; vuote vicine la pistola andrebbe al punto di ripartenza, dove l'eroe la riprenderebbe subito: allora semplicemente la tiene.
gun_drop:
        ld a,(sw_on)
        or a
        ret z
        call gd_who
        ret z
        ld hl,(p_y)
        ld bc,8
        add hl,bc               ; centro dell'eroe
        ld a,h
        or a
        ret nz                  ; sopra o sotto la mappa
        ld a,l
        cp MAPH*16
        ret nc
        rrca
        rrca
        rrca
        rrca
        and 15
        ld (bo_row),a
        ld hl,(p_x)
        add hl,bc
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl               ; H = colonna
        ld a,h
        cp MAPW
        ret nc
        ld (bo_col),a
        ld b,4                  ; la cella e le 3 sopra
gd_l:   push bc
        call tile_ptr
        pop bc
        ld a,(hl)
        or a
        jr z,gd_put
        ld a,(bo_row)
        or a
        ret z
        dec a
        ld (bo_row),a
        djnz gd_l
        ret
gd_put: ld a,T_GUN
        call settile
        call gd_who             ; (E = eroe)
        cpl
        and (hl)
        ld (hl),a               ; senza pistola
        ld a,1
        jp wp_set               ; frusta in mano

s_ggun: db "        YOU GOT THE GUN!        ",0

; forzieri a 2 caselle (chests.asm, ch_find): l'eroe e' davanti alla meta' destra (M25) in p_tcol / p_trow. Se a sinistra c'e' un forziere
; a contenuto (T_CHAMMO..T_CHREL = tipi 2..6, T_CHGUN = 8) il forziere e' quello: ch_k = suo tipo, p_tcol = sua colonna. Altrimenti
; (M24: forziere casuale) non cambia niente. Sta qui perche' il segmento 14 e' pieno. BC, DE, HL non conservati.
        ASSERT T_CHREL == T_CHAMMO+4
ch_left:
        ld a,(p_tcol)
        or a
        ret z
        dec a
        ld (bo_col),a
        ld a,(p_trow)
        ld (bo_row),a
        call tile_ptr
        ld a,(hl)
        ld b,8
        cp T_CHGUN
        jr z,cl_y
        sub T_CHAMMO
        cp 5
        ret nc
        add a,2
        ld b,a
cl_y:   ld a,b
        ld (ch_k),a
        ld a,(bo_col)
        ld (p_tcol),a
        ret
