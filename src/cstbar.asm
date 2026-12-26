; cstbar.asm - barra del tempo che resta del travestimento da poliziotto (p_cst), nella fascia bassa al posto di AMMO / WHIP.
; Segmento 15, finestra 8000: si entra dal segmento 3 (hud.asm) con b15s. La barra si accorcia di 2 px ogni 32 fotogrammi
; (38 px = ~10 s) e diventa rossa quando l'eroe comincia a lampeggiare (CST_END). In due, se sono travestiti entrambi, mostra
; quello a cui resta meno tempo; l'etichetta COP ha il colore di 1UP o di 2UP.
CB_X    equ 136                 ; colonna 17: come le caselle delle munizioni
CB_W    equ 40
CB_Y    equ 198                 ; pagina 0 (la fascia bassa sta nelle righe 196-203; 196 e' il filetto)

; ogni 4 fotogrammi, con un travestimento attivo o la barra a schermo: chiede il ridisegno solo se la larghezza cambia
cb_tick:
        ld a,(p_tall)           ; i livelli piatti non hanno la fascia
        or a
        ret z
        ld a,(bn_t)             ; sotto un avviso: alla fine la fascia si ridisegna tutta
        or a
        ret nz
        call cb_calc
        ld hl,cb_w
        cp (hl)
        ret z
        ld hl,h_dirty
        jr nc,cbt_f             ; piu' larga: tocca all'altro giocatore, cambia anche l'etichetta
        or a
        jr z,cbt_f              ; finito: tornano le munizioni
        set 2,(hl)
        ret
cbt_f:  set 6,(hl)
        ret

; -> A = larghezza in pixel (pari; 0 = nessuno travestito), E = schema dell'etichetta
cb_calc:
        ld hl,(p_cst)           ; L = giocatore 1, H = giocatore 2
        ld e,1
        ld a,l
        or a
        jr z,cbc_2
        ld a,h
        or a
        ld a,l
        jr z,cbc_w
        cp h
        jr c,cbc_w
        jr z,cbc_w
cbc_2:  ld e,3
        ld a,h
cbc_w:  add a,7                 ; 8 unita' (32 fotogrammi) = 2 px, per eccesso
        rrca
        rrca
        and 0x3E
        ret

cb_draw:
        call cb_calc
        ld (cb_w),a
        ld c,a
        ld a,e
        ld (cb_c),a
        ld a,c
        cp CST_END/4+1
        ld b,0xEE               ; azzurro come le munizioni
        jr nc,cbd_c
        ld b,0xCC               ; sta per finire: rosso
cbd_c:  ld a,CB_X
        call cb_fill
        ld a,CB_W
        sub c
        ret z
        ld c,a
        ld b,0x11               ; il resto nero
        ld a,CB_X+CB_W
        sub c

; rettangolo pieno alto 4 righe: A = x, C = larghezza (pari, > 0), B = colore. Conserva BC
cb_fill:
        push bc
        ld hl,P+4               ; DX, DY, NX, NY, colore, ARG, comando (la sorgente non serve)
        ld (hl),a
        xor a
        inc hl
        ld (hl),a
        inc hl
        ld (hl),CB_Y
        inc hl
        ld (hl),a
        inc hl
        ld (hl),c
        inc hl
        ld (hl),a
        inc hl
        ld (hl),4
        inc hl
        ld (hl),a
        inc hl
        ld (hl),b
        inc hl
        ld (hl),a
        inc hl
        ld (hl),0xC0            ; HMMV
        ld hl,P
        call vdp_cmd
        pop bc
        ret
