; menu.asm - schermata iniziale (all'avvio e con F1). Qui (pagina 1) solo il ciclo di ogni fotogramma e le azioni; voci, sottomenu
; e disegno stanno in menu2.asm (segmento 2, finestra 8000, con k2c). La riga che scorre (mq_t3 -> b14c) rimappa la finestra 8000,
; per questo il ciclo resta qui e il segmento 2 si chiama una volta per fotogramma (mn_step).
do_menu:
        call hide_cursor
        ld hl,mn_init           ; menu principale, prima voce, disegno completo
        call k2c
md_l:   call vwait
        ld bc,mq_t3             ; riga dei tasti che scorre, con i crediti (marquee.asm)
        call seg3_tr
        ld hl,mn_step           ; tasti e disegno del menu: mn_act = azione scelta (0 = nessuna)
        call k2c
        ld a,(mn_act)
        or a
        jr z,md_l
        dec a
        jr nz,md_1
        call do_campaign        ; 1: campagna (p_two / o_net li ha gia' impostati la voce)
        jr md_r
md_1:   dec a
        jr z,mn_exit            ; 2: CREATE LEVELS, si entra nell'editor
        dec a
        jr nz,md_3
        call do_browse          ; 3: livelli del server
        jr md_r
md_3:   dec a
        jr nz,md_4
        call do_netset          ; 4: impostazioni di rete
        jr md_r
md_4:   dec a                   ; 5: REDEFINE KEYS (keys.asm), 6: salvataggio di MUSIC / SOUND FX
        ld hl,kr_main
        jr z,md_s
        ld hl,kr_rec
md_s:   push hl                 ; il record impostazioni della flash in SETREC, la routine, poi il record si riscrive
        call load_settings
        pop hl
        call k2c
        call ns_append
md_r:   call hide_cursor
        jr md_l
mn_exit:
        call scr_new            ; dissolvenza verso l'editor: la parte in entrata la fa il suo ciclo (edge della riga 7)
        ld a,1
        ld (v_redr),a
        ld (v_dirty),a
        ret
