; chests.asm - forzieri con contenuti (ALLINEAMENTO 8.1 / 8.3). Incluso da bullets.asm: coda del segmento 14 (finestra 8000).
; Si apre col tasto azione (N / X / pulsante B) davanti o sopra al forziere, al fronte di salita, una sola volta (il livello riparte chiuso).
; Tutti i forzieri sono larghi 2 caselle e hanno lo stesso aspetto: la meta' destra e' sempre M25, la sinistra dice il contenuto.
; M24 = CASUALE; T_CHAMMO / T_CHLIFE / T_CHGOLD = contenuto fisso; T_CHTRAP = esca; T_CHREL = reliquiario; T_CHGUN = la pistola (gun.asm;
; a chi ce l'ha gia' munizioni piene). Aperto diventa T_CHOPL + T_CHOPR (una meta' senza l'altra si apre da sola).
; Casuale: estrazione pesata che favorisce cio' che manca (munizioni: 5 - riserva; vita: 3 se non al massimo; tesoro: 2).
; Contenuti: AMMO = riserva piena; LIFE = +1 vita (al massimo diventa tesoro); GOLD = +500 punti; TRAP = costa una vita.
; Il tasto azione e' il bit 2 di p_in1 (giocatore 1) / p_in2 (giocatore 2): act_read_i.

; ogni fotogramma (da bm_tick)
ch_tick:
        ld a,(p_tall)
        or a
        ret z
        ld a,(p_two)
        or a
        jr nz,cht_2
        ld hl,(p_x)
        ld de,(p_y)
        ld a,(p_in1)
        ld c,a
        ld a,(p_dead)
        ld b,0
        jr ch_hero
cht_2:  ld hl,(HS0+HO_X)
        ld de,(HS0+HO_Y)
        ld a,(p_in1)
        ld c,a
        ld a,(HS0+HO_DEAD)
        ld b,0
        call ch_hero
        ld hl,(HS1+HO_X)
        ld de,(HS1+HO_Y)
        ld a,(p_in2)
        ld c,a
        ld a,(HS1+HO_DEAD)
        ld b,1

; B = eroe (0/1), HL = x, DE = y, C = tasti, A = morto (<> 0)
ch_hero:
        or a
        jr z,chh_a
        ld c,0
chh_a:  ld a,c
        and 4
        ld c,a                  ; C = tasto azione adesso
        ld (ch_x),hl
        ld (ch_y),de
        ld a,b
        ld (ch_k+1),a           ; eroe
        ld hl,ch_lat
        ld e,b
        ld d,0
        add hl,de
        ld a,(hl)
        ld (hl),c
        or a
        ret nz                  ; era gia' premuto
        ld a,c
        or a
        ret z
        ld hl,ch_pts            ; fronte di salita: 4 punti (centro, destra, sinistra, sotto i piedi)
        ld b,4
chh_p:  push bc
        ld e,(hl)
        inc hl
        ld d,(hl)               ; DE = dx
        inc hl
        ld c,(hl)
        inc hl
        ld b,(hl)               ; BC = dy
        inc hl
        push hl                 ; punto successivo
        ld hl,(ch_y)
        add hl,bc
        push hl
        ld hl,(ch_x)
        add hl,de               ; HL = x del punto
        pop de                  ; DE = y del punto
        call tclass             ; E = tile (p_tcol / p_trow = la sua casella)
        call ch_find            ; CF = 1: e' un forziere, tipo in ch_k
        pop hl
        pop bc
        jr c,ch_open
        djnz chh_p
        jp wp_tg                ; niente da aprire: il tasto azione cambia arma (bullets.asm)
ch_pts: dw 8,8, 18,8, -3,8, 8,18

; E = tile -> CF = 1 e ch_k = tipo (0 M24, 1 M25, 2 ammo, 3 vita, 4 tesoro, 5 esca, 6 reliquiario, 7 porta d'uscita, 8 pistola)
ch_find:
        ld a,e
        ld hl,ch_tab
        ld b,10
chf_l:  cp (hl)
        inc hl
        jr z,chf_y
        inc hl
        djnz chf_l
        or a
        ret
chf_y:  ld a,(hl)
        ld (ch_k),a
        dec a
        call z,ch_left          ; meta' destra (M25): il contenuto lo dice la meta' sinistra (gun.asm)
        scf
        ret
ch_tab: db T_M24,0, T_M25,1, T_CHAMMO,2, T_CHLIFE,3, T_CHGOLD,4, T_CHTRAP,5, T_CHREL,6, T_DOORT,7, T_DOORB,7, T_CHGUN,8

; apre il forziere in p_tcol / p_trow. Prima il contenuto (hud_add & C. stanno nel segmento 3, che settile / cell_changed rimappano),
; poi i tile.
ch_open:
        ld a,(ch_k)             ; porta d'uscita: la apre door_try_i (hud.asm); qui basta che non cambi l'arma
        cp 7
        ret z
        ld a,(p_tcol)
        ld (bo_col),a
        ld a,(p_trow)
        ld (bo_row),a
        ld a,(ch_k)
        cp 2
        jr c,cho_sh
        xor a                   ; forziere a contenuto: e' la meta' sinistra
cho_sh: ld (ch_k+2),a           ; forma: 0 / 1 = meta' sinistra / destra del forziere a 2 caselle
        ld a,(ch_k)
        cp 2
        jr nc,cho_ap
cho_rn: ld a,(bl_ammo)          ; estrazione pesata
        ld b,a
        ld a,5
        sub b
        jr nc,cr_w
        xor a                   ; riserva > 5: peso 0 (altrimenti la somma puo' azzerarsi e cr_m non termina piu')
cr_w:   ld b,a                  ; B = peso munizioni
        ld c,2                  ; C = peso tesoro
        ld a,(h_life)
        cp LIFEMAX
        ld d,0
        jr nc,cr_a
        ld d,3                  ; D = peso vita
cr_a:   ld a,b
        add a,c
        add a,d
        ld e,a                  ; E = somma (>= 2)
        ld a,(p_tick)
        ld l,a
        ld a,(r_t)
        add a,l
        ld hl,(ch_x)
        add a,l
cr_m:   cp e
        jr c,cr_d
        sub e
        jr cr_m
cr_d:   ld c,2
        cp b
        jr c,cr_s
        sub b
        inc c
        cp d
        jr c,cr_s
        inc c
cr_s:   ld a,c
        ld (ch_k),a
cho_ap: ld a,(ch_k)
        cp 6
        jr z,cho_r
        cp 5
        jp z,cho_t
        ld hl,r_it              ; conta come oggetto raccolto
        inc (hl)
        jr nz,cho_c
        dec (hl)
cho_c:  ld hl,ch_n
        inc (hl)
        ld a,SFX_CHEST+1
        ld (bl_snd),a
        ld a,(ch_k)
        cp 8
        jr z,cho_gn
        cp 2
        jr z,cho_am
        cp 3
        jr nz,cho_g
        ld a,(h_life)
        cp LIFEMAX
        jr nc,cho_g             ; vita al massimo: tesoro
        inc a
        ld (h_life),a
        ld hl,h_dirty
        set 1,(hl)
        ld hl,s_clife
        jp ch_ban
cho_g:  ld de,0x0500
        call hud_add
        ld hl,s_cgold
        jr ch_ban
cho_gn: call gun_chest           ; pistola (gun.asm): chi ce l'ha gia' riceve le munizioni
        jr nc,ch_ban
cho_am: ld a,5
        ld (bl_ammo),a
        ld hl,h_dirty
        set 2,(hl)
        ld hl,s_cammo
        jr ch_ban
cho_r:  ld hl,s_crel            ; reliquiario (ALLINEAMENTO 8.4): +1000, bit del livello in rl_mask, avviso con il conteggio
        ld d,0
        call fnd_msg
        push hl
        ld a,SFX_WIN+1
        ld (bl_snd),a
        ld de,0x1000
        call hud_add
        pop hl
        jr ch_ban
cho_t:  ld a,SFX_DIE+1          ; esca: costa una vita come un pericolo
        ld (bl_snd),a
        ld a,1
        ld (bl_die),a
        ld a,DEAD_T
        ld hl,p_dead
        ld b,a
        ld a,(p_two)
        or a
        jr z,cho_d
        ld hl,HS0+HO_DEAD
        ld a,(ch_k+1)
        or a
        jr z,cho_d
        ld hl,HS1+HO_DEAD
cho_d:  ld (hl),b
        ld hl,s_ctrap
ch_ban: call bn_set
; ---- i tile (settile rimappa la finestra A000: da qui non si chiamano piu' routine del segmento 3)
        ld a,(ch_k+2)
        ld b,a                  ; B = forma (0 / 1)
        ld a,(bo_col)
        ld c,a                  ; C = colonna di questo tile
        ld a,b
        or a
        ld a,T_M25              ; sinistra: il partner a destra e' M25 e diventa OPR; questo diventa OPL
        ld de,T_CHOPR*256+T_CHOPL
        ld b,1
        jr z,cho_q
        ld a,T_M24
        ld de,T_CHOPL*256+T_CHOPR
        ld b,-1
cho_q:  push de
        push bc
        push af
        ld a,c
        add a,b
        ld (bo_col),a
        call tile_ptr
        pop af
        cp (hl)
        pop bc
        pop de
        jr nz,cho_o1            ; partner assente: si apre solo questa meta'
        push bc
        push de
        ld a,d
        call st3            ; partner
        pop de
        pop bc
        ld a,c
        ld (bo_col),a
        ld a,e
        jp st3
cho_o1: ld a,c
        ld (bo_col),a
        ld a,e
        jp st3

; HL = testo di 32 caratteri + 0: avviso nella fascia bassa per 100 fotogrammi
bn_set: ld (bn_s),hl
        ld a,100
        ld (bn_t),a
        ld a,(h_dirty)
        or 0x20
        ld (h_dirty),a
        ret

; HL = testo (33 byte, la cifra del conteggio sta in RB+17), D = 0 reliquiari / 4 pagine: segna il bit (cp_sel & 3) + D in rl_mask, conta
; i bit del proprio gruppo, copia il testo in RB con la cifra -> HL = RB
fnd_msg:
        push hl                 ; HL = testo: la riga sotto usa HL per lv_f (prima la copia leggeva da lv_f invece che dal testo)
        ld a,d
        or a
        ld a,1
        jr nz,fm_f
        inc a
fm_f:   ld hl,lv_f
        or (hl)
        ld (hl),a
        pop hl
        push de
        ld de,RB
        ld bc,33
        ldir
        pop de
        ld a,(cp_sel)
        and 3
        add a,d
        ld b,a
        ld a,1
        inc b
fm_b:   dec b
        jr z,fm_m
        add a,a
        jr fm_b
fm_m:   ld hl,rl_mask
        or (hl)
        ld (hl),a
        ld e,d
        inc e
        dec e
        jr z,fm_n
        rrca
        rrca
        rrca
        rrca
fm_n:   ld b,0
        ld d,4
fm_c:   rrca
        jr nc,fm_d
        inc b
fm_d:   dec d
        jr nz,fm_c
        ld a,b
        add a,'0'
        ld (RB+17),a
        ld hl,RB
        ret

; pagina del diario (da hud_item_i, ALLINEAMENTO 7.6): +500, bit in dg_mask, avviso "DIARY PAGE n/4"; non ricompare (pl_init)
pg_x:   ld hl,s_cpag
        ld d,4
        call fnd_msg
        push hl
        ld a,SFX_KEY+1
        ld (bl_snd),a
        ld de,0x0490            ; hit_c aggiunge ancora 10: in tutto +500
        call hud_add
        pop hl
        jp bn_set

s_cammo: db "           AMMO FULL!           ",0
s_clife: db "          EXTRA LIFE!           ",0
s_cgold: db "         TREASURE +500!         ",0
s_ctrap: db "         IT WAS A TRAP!         ",0
s_crel: db "           RELIC 0/4            ",0
s_cpag: db "      DIARY PAGE 0/4            ",0
