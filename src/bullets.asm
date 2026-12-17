; bullets.asm - sparo e proiettili (campagna, sprite software). Codice in coda al segmento 14, finestra 8000 (disp 0x8A00): lo si
; chiama da hud.asm (bul_fire_i / bul_tick_i / bg_x) dopo aver mappato il segmento in BANKW. Qui dentro NON si chiamano routine che
; cambiano BANKW (sfx_a, hud_str, ...): l'effetto sonoro si lascia in bl_snd (numero + 1) e lo suona il chiamante.
;
; Regole (da "Il Maniero", ALLINEAMENTO 3.4): un proiettile per giocatore in volo, gittata limitata (BLIFE fotogrammi a 4 px),
; si spara solo con munizioni (riserva comune, max 5, si parte da AMMO0, +1 ogni 5 monete), nemico abbattuto +50 punti.
; Tasti: M (giocatore 1), C (giocatore 2) o il pulsante B del joystick (bit 3 dei tasti: act_read_i). Si spara al fronte di salita.
; Seconda arma, la FRUSTA: il tasto azione la sceglie (wp_tg, se non c'e' una porta o un forziere da aprire), il tasto di sparo la usa.
; Niente munizioni, colpisce solo nella cella davanti all'eroe (wh_x). Occupa il posto del proiettile (BUL, oggetto 10/11).
; Il proiettile e' l'oggetto software 10/11 (frame SWF_BUL: la palla occupa i pixel 4-11 della cella 16x16).

; ogni passo di fisica di un eroe vivo (play_physics): crea il proiettile se c'e' un fronte di salita del tasto
bf_x:   call lim_x
        ld a,(sw_on)
        or a
        ret z
        ld a,(p_two)
        or a
        jr z,bf_0
        ld a,(p_cur)
bf_0:   ld c,a                  ; C = giocatore (0/1)
        ld e,a
        ld d,0
        ld hl,bl_prev
        add hl,de
        ld a,(v_k8)
        and 8
        ld b,a
        ld a,(hl)
        ld (hl),b               ; stato di questo fotogramma
        or a
        ret nz                  ; gia' premuto: niente nuovo sparo
        ld a,b
        or a
        ret z
        ld a,(v_k8)             ; giu' + pulsante B (azione e sparo insieme): e' il cambio d'arma (wp_tg), non uno sparo
        and 0x4C
        cp 0x4C
        ret z
        ld ix,BUL
        ld a,c
        or a
        jr z,bf_s
        ld ix,BUL+5
bf_s:   ld a,(ix+0)
        or a
        ret nz                  ; il suo proiettile e' ancora in volo (o la frustata non e' finita)
        ld hl,wp_sel
        add hl,de               ; (DE = giocatore)
        ld a,(hl)
        or a
        jr z,bf_g
        ld (ix+0),WLIFE         ; frusta: posizione e verso li mette wh_x a ogni fotogramma
        ld (ix+4),2
        ld a,SFX_TALLY+1
        ld (bl_snd),a
        ret
bf_g:   ld a,(bl_ammo)
        or a
        ret z
        ld (ix+0),BLIFE
        ld a,(p_face)
        ld (ix+4),a
        ld hl,(p_x)
        ld de,8
        or a
        jr z,bf_r
        ld de,-8
bf_r:   add hl,de
        ld a,l
        and 0xFE                ; gli sprite software stanno su x pari
        ld (ix+1),a
        ld (ix+2),h
        ld a,(p_y)
        ld (ix+3),a
        ld hl,bl_ammo
        dec (hl)
        ld hl,h_dirty           ; la fascia bassa mostra le munizioni
        set 2,(hl)
        ld a,SFX_HIT+1
        ld (bl_snd),a
        ret

; una moneta raccolta: ogni 5 una munizione (max 5)
bg_x:   ld a,b                  ; B = tile raccolto: la pagina del diario non e' una moneta (chests.asm)
        cp T_PAGE
        jp z,pg_x
        ld hl,bm_left           ; monete-tile finite: compare la moneta bonus
        ld a,(hl)
        or a
        jr z,bg_a
        dec (hl)
        jr nz,bg_a
        ld a,1
        ld (bm_st),a
        ld a,100
        ld (bn_t),a
        ld hl,s_bonus
        ld (bn_s),hl
        ld hl,h_dirty
        set 5,(hl)
bg_a:   ld hl,bl_coin
        inc (hl)
        ld a,(hl)
        cp 5
        ret c
        ld (hl),0
        ld a,(bl_ammo)
        cp 5
        ret nc
        inc a
        ld (bl_ammo),a
        ld hl,h_dirty
        set 2,(hl)
        ret

; ogni fotogramma (da sw_update_i, dopo sw_objs): muove i proiettili, urti con muri e nemici, riempie gli oggetti 10-11 di SWO
; ingresso da bul_tick_i (segmento 3): le routine chiamate qui (settile -> sw_tr) riportano A000 a HEROSEG; il ritorno dev'essere nel
; segmento 3, quindi lo si rimappa prima di uscire (altrimenti si rientra in codice del segmento 3 con un altro segmento mappato)
; settile dal segmento 14: cell_changed -> tall_wt (sw_tr) lascia il segmento 4 (HEROSEG) nella finestra A000. Si rimette subito il 3:
; dopo vengono chiamate routine del segmento 3 (hud_add della moneta bonus, dei forzieri e del boss; b15c) e si torna nel motore.
; Prima la moneta bonus raccolta nello stesso fotogramma del cambio di una torcia non dava i 100 punti (hud_add finiva nel segmento 4).
st3:    call settile
        ld a,3
        ld (0xB000),a
        ret

bt_w:   call bt_x
        ld a,3
        ld (0xB000),a
        ret
bt_x:   ld ix,BUL
        ld hl,SWO+40
        ld b,2
bu_l:   push bc
        push hl
        ld a,(ix+0)
        or a
        jp z,bu_fill
        dec (ix+0)
        bit 1,(ix+4)
        jp nz,wh_x
        ld l,(ix+1)
        ld h,(ix+2)
        ld de,4
        ld a,(ix+4)
        or a
        jr z,bu_m
        ld de,-4
bu_m:   add hl,de
        ld (ix+1),l
        ld (ix+2),h
bu_c:   ld de,8                 ; centro della palla: (x+8, y+8)
        add hl,de
        ld a,(ix+3)
        add a,8
        ld e,a
        ld d,0
        call tclass             ; A = classe del tile
        cp 1
        jp z,bu_die
        cp 6
        jp z,bu_die
        cp 0xFF
        jr z,bu_die
        ld a,(ix+4)
        and 6
        jr z,bu_go
        cp 2                    ; frusta: una volta sola, e solo mentre e' tesa
        jp nz,bu_fill
        call wh_out
        jp nc,bu_fill
        call wh_torch           ; torcia accesa: si spegne, +10 (blocks.asm); il colpo resta valido per i nemici
bu_go:  ld iy,ENT
        ld c,E_MAX
bu_e:   ld a,(iy+0)             ; solo nemici vivi (tipo 1-2): 0 = vuoto, 3 = moneta (killcoin.asm)
        dec a
        cp 2
        jr nc,bu_en
        ld l,(ix+1)
        ld h,(ix+2)
        ld e,(iy+1)
        ld d,(iy+2)
        or a
        sbc hl,de
        bit 7,h
        jr z,bu_p
        call neg_hl
bu_p:   ld a,h
        or a
        jr nz,bu_en
        ld a,l
        cp 12
        jr nc,bu_en
        ld a,(ix+3)
        sub (iy+3)
        jr nc,bu_q
        neg
bu_q:   cp 12
        jr nc,bu_en
        push iy                 ; colpito: vita del nemico (ENP+3)
        pop hl
        ld de,ENP-ENT+3
        add hl,de
        dec (hl)
        jr nz,bu_hit
        push iy                 ; abbattuto: non rinasce e diventa una moneta (tpark.asm: DE = nemico)
        pop de
        ld hl,tpk_kill
        call b15c
        ld hl,p_kills
        inc (hl)
        push ix
        call hud_kill_i         ; +50 punti
        pop ix
bu_hit: ld a,SFX_STOMP+1
        ld (bl_snd),a
        set 2,(ix+4)
        bit 1,(ix+4)
        jr nz,bu_fill           ; la frusta finisce il suo movimento
bu_die: ld (ix+0),0
        jr bu_fill
bu_en:  ld de,8
        add iy,de
        dec c
        jr nz,bu_e
bu_fill:
        pop hl
        ld a,(ix+0)
        or a
        jr z,bu_off
        ld b,SWF_BUL
        bit 1,(ix+4)
        jr z,bu_f1
        ld a,(ix+4)             ; frusta: SWF_WHIP + verso, +2 quando e' tesa
        and 1
        add a,SWF_WHIP
        ld b,a
        call wh_out
        jr nc,bu_f1
        inc b
        inc b
bu_f1:  ld (hl),b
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
        jr bu_nx
bu_off: ld (hl),0xFF
        inc hl
        inc hl
        inc hl
        inc hl
bu_nx:  ld de,5
        add ix,de
        pop bc
        dec b
        jp nz,bu_l
        jp bm_tick

; frusta in corso (IX): segue l'eroe, nella cella davanti a lui; contro un muro si ferma come il proiettile (bu_c)
wh_x:   ld iy,p_x               ; p_x.. e HS0 / HS1 hanno la stessa disposizione (coop.asm)
        ld a,(p_two)
        or a
        jr z,wh_b
        ld iy,HS0
        push ix
        pop hl
        ld a,l
        cp BUL & 255
        jr z,wh_b
        ld iy,HS1
wh_b:   ld a,(iy+HO_DEAD)
        or a
        jp nz,bu_die
        ld a,(ix+4)
        and 6
        ld de,WHDX
        bit 0,(iy+HO_FACE)
        jr z,wh_r
        ld de,-WHDX
        inc a
wh_r:   ld (ix+4),a
        ld l,(iy+HO_X)
        ld h,(iy+HO_X+1)
        add hl,de
        res 0,l                 ; gli sprite software stanno su x pari
        ld (ix+1),l
        ld (ix+2),h
        ld a,(iy+HO_Y)
        ld (ix+3),a
        jp bu_c

; CF = 1 se la frusta IX e' tesa (BC, DE, HL conservati)
wh_out: ld a,(ix+0)
        sub 4
        cp 7
        ret

; cambio d'arma dell'eroe (ch_k+1), al fronte di salita del tasto azione, quando non c'e' niente da aprire (ch_hero, chests.asm).
; Il pulsante B del joystick e' azione e sparo insieme: da solo spara soltanto, con GIU' cambia arma.
wp_tg:  ld a,(ch_k+1)
        ld e,a
        ld d,0
        ld hl,p_in1
        add hl,de
        ld a,(hl)
        and 0x48
        cp 8
        ret z
        ld hl,wp_sel
        add hl,de
        ld a,(hl)
        xor 1
        ld (hl),a
        ld hl,s_wgun
        jr z,wt_a
        ld hl,s_wwhp
wt_a:   ld a,(p_two)
        or a
        jr nz,wt_2
        ld (wp_lbl),hl          ; un giocatore: l'etichetta nella fascia bassa, che si ridisegna subito (via l'avviso, se c'e')
        ld (bn_t),a
        ld hl,h_dirty
        set 6,(hl)
        ret
wt_2:   ld de,5                 ; due giocatori: avviso "PLAYER n: WHIP"
        add hl,de
        push hl
        ld hl,s_wp2
        ld de,RB
        ld bc,33
        ldir
        ld a,(ch_k+1)
        add a,'1'
        ld (RB+16),a
        pop hl
        ld de,RB+19
        ld bc,4
        ldir
        ld hl,RB
        jp bn_set
s_wgun: db "AMMO",0,"GUN "      ; etichetta dell'HUD, nome nell'avviso
s_wwhp: db "WHIP",0,"WHIP"
s_wp2:  db "         PLAYER 1: WHIP         ",0

; ---- moneta bonus (ALLINEAMENTO 3.6): appare quando sono raccolte tutte le monete-tile, +100 punti. Sta nella cella della prima
; moneta-tile del livello (in alto: la piu' lontana dalla partenza, e raggiungibile perche' li' c'era una moneta).
; inizio livello: conta le monete in BIG e ricorda dove sta la prima
bm_init:
        xor a
        ld (ch_n),a
        ld (lv_f),a
        ld (wp_sel),a           ; si riparte con la pistola
        ld (wp_sel+1),a
        ld hl,s_wgun
        ld (wp_lbl),hl
        ld (bm_st),a
        ld (bm_left),a
        ld hl,BIG
        ld bc,BIGW*BIGH
bi_l:   ld a,T_COIN
        cpir
        jr nz,bi_e
        push hl
        ld hl,bm_left
        inc (hl)
        ld a,(hl)
        pop hl
        cp 1
        jr nz,bi_n
        push hl                 ; la prima: colonna e riga in BIG
        dec hl
        ld de,BIG
        or a
        sbc hl,de
        ld a,l
        and 63
        ld (bm_col),a
        add hl,hl
        add hl,hl
        ld a,h
        ld (bm_row),a
        pop hl
bi_n:   ld a,b
        or c
        jr nz,bi_l
bi_e:   ld a,(bm_left)
        ld (bm_tot),a           ; monete del livello, per il riepilogo (summary.asm)
        or a
        ret z                   ; nessuna moneta: la moneta bonus non compare comunque
; posizione scelta nel Creator: record EPT con comportamento EP_BONUS (docs/LEVEL.md), colonna e riga del progettista.
; Senza record resta la cella della prima moneta.
        ld a,(ept_n)
        or a
        ret z
        ld b,a
        ld hl,EPT+2
        ld de,EP_LEN
bi_f:   ld a,(hl)
        cp EP_BONUS
        jr z,bi_k
        add hl,de
        djnz bi_f
        ret
bi_k:   dec hl
        ld c,(hl)               ; riga
        dec hl
        ld b,(hl)
        inc b                   ; colonna di BIG: una colonna vuota davanti al livello (tall.asm)
        ld a,(p_flat)
        or a
        jr z,bi_s
        ld a,b                  ; livello piatto (flat_conv): dalla colonna 64 di BIG si passa alla meta' destra, righe 16-27
        sub 64
        jr c,bi_s
        ld b,a
        ld a,c
        add a,16
        ld c,a
bi_s:   ld a,b
        ld (bm_col),a
        ld a,c
        ld (bm_row),a
        ret

; ogni fotogramma (da bt_x): disegno (oggetto 12) e raccolta
bm_tick:
        IFNDEF DBGIN            ; (la build diagnostica non ha spazio: torce ferme)
        ld hl,trc_run           ; torce animate (bshot.asm): CF = una torcia da cambiare
        call b15c
        jr nc,bm_nt
        ld a,(trc_t)
        call st3
bm_nt:
        ENDIF
        ld hl,cn_tick           ; monete lasciate dai nemici abbattuti (killcoin.asm): CF = una raccolta
        call b15c
        call c,cn_get
        call pl_tick            ; piattaforme mobili
        call ch_tick            ; forzieri (tasto azione)
        call bos_tick           ; boss (boss.asm)
        ld a,(bm_st)
        cp 1
        jr z,bm_vis
bm_hide:
        ld a,0xFF
        ld (SWO+48),a
        ret
bm_vis: ld a,(p_cr)
        ld b,a
        ld a,(bm_row)
        sub b
        jr c,bm_hide            ; fuori dalla finestra
        cp 11
        jr nc,bm_hide
        add a,a
        add a,a
        add a,a
        add a,a
        ld (bm_py),a
        ld a,(bm_col)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld (bm_x),hl
        ld a,(p_tick)
        rrca
        rrca
        rrca
        and 3
        add a,SWF_COIN
        ld (SWO+48),a
        ld (SWO+49),hl
        ld a,(bm_py)
        ld (SWO+51),a
        ld a,(p_two)
        or a
        jr nz,bm_2
        ld hl,(p_x)
        ld de,(p_y)
        call bm_chk
        ret nc
        jr bm_pick
bm_2:   ld hl,(HS0+HO_X)
        ld de,(HS0+HO_Y)
        call bm_chk
        jr c,bm_pick
        ld hl,(HS1+HO_X)
        ld de,(HS1+HO_Y)
        call bm_chk
        ret nc
bm_pick:
        ld a,2
        ld (bm_st),a
        ld a,0xFF
        ld (SWO+48),a
        ld de,0x0100            ; +100 punti
        call hud_add
bm_it:  ld hl,r_it              ; conta come oggetto raccolto (classifica)
        inc (hl)
        jr nz,bm_s
        dec (hl)
bm_s:   ld a,SFX_COIN+1
        ld (bl_snd),a
        ret

; moneta di un nemico raccolta dal giocatore cn_g (1 / 2): +10 a lui, conta per la munizione (non per le monete-tile del livello)
cn_get: ld a,(cn_g)
        dec a
        call add10              ; (blocks.asm)
        call bg_a
        jr bm_it

; HL = x dell'eroe, DE = y: CF = 1 se sta toccando la moneta (a meno di 12 px su entrambi gli assi)
bm_chk: ld bc,(bm_x)
        or a
        sbc hl,bc
        bit 7,h
        jr z,bmh_a
        call neg_hl
bmh_a:  ld a,h
        or a
        ret nz
        ld a,l
        cp 12
        ret nc
        ld a,(bm_py)
        ld c,a
        ld b,0
        ex de,hl
        or a
        sbc hl,bc
        bit 7,h
        jr z,bmh_b
        call neg_hl
bmh_b:  ld a,h
        or a
        ret nz
        ld a,l
        cp 12
        ret nc
        scf
        ret

        include "platforms.asm"
        include "chests.asm"
; riepilogo di fine livello (summary.asm, segmento 32): da lb_i (hud.asm) con b14c. Al ritorno non serve il segmento 14: si esce
; subito in b14c (segmento 3), che rimette SCCMAP e suona bl_snd
sum_main:
        ld hl,sm_main
        jp fx32
        include "boss.asm"
        include "textdraw.asm"
        include "swprops.asm"
        include "marquee.asm"
        ; IA estese (ai.asm) e potatura EPT (epp_x): il corpo sta nel segmento 15 (dopo tpark.asm), qui solo gli ingressi
ai_s14:  ld hl,ai_x
         jp b15c
epp_s14: ld hl,epp_x
         jp b15c

s_lock:  db "    THE DOOR IS LOCKED!         ",0
s_bonus: db " CONGRATULATIONS! GRAB THE BONUS",0

; ---- terreni lenti (ALLINEAMENTO 3.3): sul legno l'eroe e' piu' lento, sull'erba ancora di piu'.
; lim_x (ogni passo di fisica, prima di pp_clamp): p_vlim = velocita' massima orizzontale: in acqua 0xC0; a terra dipende
; dal tile sotto i piedi (gt_tab: da, a, tipo 1 = lento 0x120 (75%), 2 = molto lento 0xC0 = 50%); altrimenti VMAX (0x180).
lim_x:  ld de,VMAX
        ld a,(p_water)
        or a
        jr z,lx_g
        ld de,0x00C0
        jr lx_s
lx_g:   ld a,(p_ground)
        or a
        jr z,lx_s
        ld bc,0x0810            ; punto sotto i piedi: E = tile
        call probe
        ld c,e
        ld hl,gt_tab
lx_l:   ld a,(hl)
        cp 0xFF
        jr z,lx_n0
        ld a,c
        cp (hl)
        jr c,lx_n               ; tile < da
        inc hl
        ld a,(hl)
        dec hl
        cp c
        jr c,lx_n               ; a < tile
        inc hl
        inc hl
        ld a,(hl)
        ld de,0x0120
        dec a
        jr z,lx_s
        ld de,0x00C0
        jr lx_s
lx_n:   inc hl
        inc hl
        inc hl
        jr lx_l
lx_n0:  ld de,VMAX
lx_s:   ld (p_vlim),de
        ret

; legno: assi, ponte, cornice, casse (6), mobili e travi di Il Maniero (cassapanche, tavoli, scaffali, sgabello, travi, armadio);
; erba: molto lento
gt_tab: db 6,6,1, 10,12,1, 71,78,1, 97,98,1, 100,103,1, 111,111,1
        db 1,1,2
        db 0xFF

; ---- controllo di raggiungibilita' con leve e cancelli (da rc_scan, swreach.asm nel segmento 3, che resta mappato in A000).
; Prima passata a cancelli chiusi; se il livello ha cancelli e una leva e' raggiungibile (stesso criterio delle monete), seconda
; passata con i cancelli aperti (toccare la leva li svuota tutti, lv_x). Nessuna chiamata che cambia BANKW.
rc_gs:  ld a,0xFE               ; prima passata: nessun tile conta come vuoto
        ld (rc_gate),a
        call rc_pass
        ld hl,MAP
        ld bc,MAPW*MAPH
        ld a,T_GATE
        cpir
        ret nz                  ; nessun cancello
        ld hl,MAP
        ld bc,MAPW*MAPH
rg_l:   ld a,T_LEVER
        cpir
        ret nz                  ; nessuna leva (in piu')
        push hl
        push bc
        dec hl
        ld de,MAP
        or a
        sbc hl,de
        ld a,l
        and 0x7F
        ld b,a                  ; colonna
        add hl,hl
        ld c,h                  ; riga
        call rc_coin_ok
        pop bc
        pop hl
        jr c,rg_y
        ld a,b
        or c
        jr nz,rg_l
        ret
rg_y:   ld a,T_GATE             ; seconda passata: i cancelli contano come vuoti; resta raggiungibile anche cio' che si raggiungeva
        ld (rc_gate),a          ; a cancelli chiusi (prima di tirare la leva), per esempio camminando sopra un cancello
        jp rc_pass2

; ---- leve e cancelli (ALLINEAMENTO 7.3): toccare una leva (T_LEVER) la tira (T_LEVERON) e svuota tutti i cancelli (T_GATE) del
; livello. Un solo gruppo (nell'originale i cancelli hanno un indice). Le celle della finestra si cambiano con settile (ridisegno
; e scrittura in BIG); i cancelli fuori dalla finestra si azzerano direttamente in BIG.
lv_x:   ld a,(p_tcol)
        ld (bo_col),a
        ld a,(p_trow)
        ld (bo_row),a
        ld a,T_LEVERON
        call st3
        ld hl,MAP
        ld bc,MAPW*MAPH
lv_l:   ld a,T_GATE
        cpir
        jr nz,lv_b
        push hl
        push bc
        dec hl
        ld de,MAP
        or a
        sbc hl,de
        ld a,l
        and 127
        ld (bo_col),a
        add hl,hl
        ld a,h                  ; indice / 128 = riga
        ld (bo_row),a
        xor a
        call st3
        pop bc
        pop hl
        ld a,b
        or c
        jr nz,lv_l
lv_b:   ld a,(p_tall)
        or a
        jr z,lv_e
        ld hl,BIG
        ld bc,BIGW*BIGH
lv_g:   ld a,T_GATE
        cpir
        jr nz,lv_e
        dec hl
        ld (hl),0
        inc hl
        ld a,b
        or c
        jr nz,lv_g
lv_e:   ld a,SFX_KEY+1
        ld (bl_snd),a
        ret
