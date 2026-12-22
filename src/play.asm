; play.asm - modalita' prova (tasto T): si gioca il livello in costruzione fino al portale.
; Superarlo imposta "validato" e salva la bozza (docs/VALIDATION.md). ESC esce senza validare.
; Fisica a virgola fissa 8.8 (px/frame), hitbox 10x16 (x+3..x+12, y..y+15), collisioni a tile (classe in tile_class).
; Camera a scatti di 8 colonne (scorrimento fluido = motore soccerlg, da integrare).
GRAV    equ 0x0030
MAXFALL equ 0x0400
JUMPV   equ 0xFC60              ; -0x03A0: salto pieno ~33 px (poco piu' di 2 blocchi: si sale su un gradino di 2, non di 3)
SPRINGV equ 0xF900              ; -0x0700
T_CHKON equ T_M02               ; tile 53 "Checkpoint selezionato" (ridisegnato col Creator): lo stendardo T_CHKPT raggiunto
ACC     equ 0x0030
VMAX    equ 0x0180
HEROSEG equ 4                   ; segmento con hero.bin (finestra A000, registro B000)

p_x     equ V+0xA0              ; 2 byte (px)
p_xf    equ V+0xA2
p_vx    equ V+0xA3              ; 2 byte, 8.8 con segno
p_y     equ V+0xA5              ; 2 byte (px, con segno)
p_yf    equ V+0xA7
p_vy    equ V+0xA8              ; 2 byte
p_oy    equ V+0xAA              ; 2 byte: y del frame precedente
p_ground equ V+0xAC
p_face  equ V+0xAD
p_anim  equ V+0xAE
p_frame equ V+0xAF
p_lastf equ V+0xB0
p_dead  equ V+0xB1
p_sx    equ V+0xB2              ; 2 byte: punto di ripartenza
p_sy    equ V+0xB4              ; 2 byte
p_win   equ V+0xB6
p_jh    equ V+0xB7
p_coins equ V+0xB8
p_water equ V+0xB9
p_climb equ V+0xBA
p_tcol  equ V+0xBB
p_trow  equ V+0xBC
p_cavail equ V+0xBD
p_exit  equ V+0xBE
p_cnt   equ V+0xBF

; ------------------------------------------------------------------------- avvio / fine
do_play:
        call fade_out           ; schermo nero (con dissolvenza) mentre il livello si disegna: poi la dissolvenza in entrata
        call play_init
        ld a,1
        ld (p_fd),a             ; dissolvenza in entrata: la fa il ciclo di gioco, dopo qualche fotogramma (pal_st_i, swai.asm)
pl_loop:
        ld a,(sw_on)
        or a
        jp nz,pl_sw             ; sprite software con triplo buffer (swspr.asm)
        call vwait
        ld a,(p_ring)
        or a
        jr z,pl_v38
        call ring_frame         ; V9958: camera, registri di scroll e colonne entranti nel vblank
        jr pl_vc
pl_v38: call scroll_flip
pl_vc:
        call snd_tick
        ld bc,pal_st_i
        call seg3_tr
        call read_inputs        ; tastiera + joystick; v_k8 = tasti del giocatore 1
        ld a,7
        call readrow
        bit 2,a                 ; ESC (premuto = 0)
        jr nz,pl_noesc
        ld a,1
        ld (p_exit),a
pl_noesc:
        ld a,(p_two)
        or a
        jr z,pl_1p
        call play_2p            ; due giocatori (coop.asm): ogni eroe a turno nel blocco attivo
        jr pl_cam
pl_1p:  call play_physics
        call ent_update
        call ent_hit
        call play_sprite
pl_cam:
        ld a,(p_ring)
        or a
        call z,scroll_update
        ld a,(p_exit)
        or a
        jr z,pl_loop
        jp play_end

play_init:
        call tall_init          ; livello alto (o piatto convertito): finestra attorno alla partenza (tall.asm)
        call view_geo           ; geometria delle viste (con l'HUD dei livelli alti: gioco a 176 righe)
        ld hl,MAP               ; larghezza del livello: ultima colonna con un tile (i livelli corti hanno il resto vuoto)
        ld bc,MAPW*MAPH
        ld d,0
        ld e,0                  ; e = 1 se il livello contiene una chiave (allora l'uscita si apre solo con la chiave)
pw_l:   ld a,(hl)
        or a
        jr z,pw_n
        cp T_KEY
        jr nz,pw_k
        ld e,1
pw_k:
        ld a,l
        and 0x7F
        cp d
        jr c,pw_n
        ld d,a
pw_n:   inc hl
        dec bc
        ld a,b
        or c
        jr nz,pw_l
        ld a,d
        inc a
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld de,256
        or a
        sbc hl,de
        jr nc,pw_s
        ld hl,0
pw_s:   ld (p_cmax),hl
        ld a,(p_tkey)
        or e
        ld (p_needk),a
        ld a,(p_ring)           ; sprite software: solo V9958, se abilitati
        ld b,a
        ld a,(p_sw)
        and b
        ld (sw_on),a
        ld hl,MAP               ; partenza: il portale (PORTB, parte bassa); senza portale il vecchio tile START
        ld bc,MAPW*MAPH
        ld a,T_PORTB
        cpir
        jr z,pi_fnd
        ld hl,MAP
        ld bc,MAPW*MAPH
        ld a,T_START
        cpir
        jr nz,pi_def
pi_fnd: dec hl
        ld de,MAP
        or a
        sbc hl,de
        ld a,l
        and 0x7F
        ld e,a                  ; colonna
        add hl,hl
        ld a,h                  ; riga = offset >> 7
        ld d,a
        jr pi_pos
pi_def: ld e,1
        ld d,MAPH-2
pi_pos: ld a,e
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld (p_sx),hl
        ld a,d
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld (p_sy),hl
        ld a,e
        ld (v_curx),a           ; per riposizionare il cursore dell'editor alla fine
        ld a,d
        ld (v_cury),a
        ; pattern dell'eroe in VRAM
        ld a,HEROSEG
        ld (0xB000),a
        ld de,0x7820
        ld hl,0xA000
        ld a,32
        ld (p_cnt),a
pi_up:  push hl
        push de
        ex de,hl
        call vram_w
        pop de
        pop hl
        ld bc,0x2098
        otir
        ld bc,16
        add hl,bc
        ex de,hl
        ld bc,32
        add hl,bc
        ex de,hl
        ld a,(p_cnt)
        dec a
        ld (p_cnt),a
        jr nz,pi_up
        ld hl,CRMB              ; blocchi friabili e chiavi azzerati
        ld de,CRMB+1
        ld bc,11
        ld (hl),0
        ldir
        xor a
        ld (p_keys),a
        call snd_init           ; SCC: onde, musica
        call map_save           ; la mappa originale resta in VRAM: la prova la modifica (monete, nemici)
        call ent_spawn
        call tall_spawn         ; livelli alti: i nemici della finestra (lista ENL)
        call ent_vram
        ld a,(p_ring)
        or a
        call nz,ring_start
        xor a
        ld (p_win),a
        ld (p_exit),a
        ld (p_coins),a
        ld (p_dead),a
        ld (p_jh),a
        ld a,0xFF
        ld (p_lastf),a
        call respawn
        ld a,(p_two)
        or a
        jr z,pi_one
        xor a
        ld (p_cur),a
        call hero_save          ; eroe 1 -> HS0; l'eroe 2 parte 8 px piu' avanti
        ld hl,(p_x)
        ld de,8
        add hl,de
        ld (p_x),hl
        ld a,1
        call hero_save
        ld a,0xFF
        ld (p_lastf),a
        ld a,1
        call hero_save          ; HS1 con lastf = 0xFF: i pattern si caricano al primo fotogramma
        xor a
        call hero_load
pi_one: call play_status
        ld a,(p_tall)
        or a
        ret z
        ld a,(sw_on)
        or a
        ret z
        jp irq_start            ; HUD fermo con l'interruzione di linea (irq.asm)

respawn:
        ld hl,(p_sx)
        ld (p_x),hl
        ld hl,(p_sy)
        ld (p_y),hl
        ld (p_oy),hl
        call win_fit            ; livello alto: la finestra deve contenere il punto di ripartenza
        ld hl,0
        ld (p_vx),hl
        ld (p_vy),hl
        xor a
        ld (p_xf),a
        ld (p_yf),a
        ld (p_ground),a
        ld (p_climb),a
        ld (p_face),a
        ld (p_dead),a
        ; camera sul punto di ripartenza (pari, entro la mappa), ridisegno completo sulla pagina 0
        call vdp_wait
        ld a,(p_ring)
        or a
        jp nz,ring_respawn_cam  ; V9958: anello hardware
        ld hl,(p_x)
        ld de,48
        or a
        sbc hl,de
        bit 7,h
        jr z,rs_p
        ld hl,0
rs_p:   ld a,l
        and 0x80
        ld l,a                  ; multiplo di 128
        push hl
        ld de,(p_cmax)
        or a
        sbc hl,de
        pop hl
        jr c,rs_c
        ld hl,(p_cmax)
rs_c:
        ld (p_cam),hl
        xor a
        ld (p_page),a
        ld (p_job),a
        ld (p_nd),a
        ld e,2
        ld a,0x1F
        call wrreg              ; R#2: pagina 0 visibile
        ld hl,(p_cam)
        xor a
        jp redraw_view

play_end:
        call irq_stop           ; (se attiva) interrupt di nuovo disabilitati
        xor a
        ld (sw_on),a
        ld (p_tall),a
        ld (p_cr),a
        ld a,(p_ring)
        or a
        call nz,ring_off
        ld bc,fade_out_i        ; vittoria: si lascia suonare il jingle, con dissolvenza in uscita (swai.asm)
        call seg3_tr
pe_nj:  call snd_off
        call map_load
        ld bc,fade_end_i        ; pagina 0 visibile; se vittoria: pagina pulita e palette normale (swai.asm)
        call seg3_tr
        ld a,(p_win)
        or a
        jr z,pe_quit
        ld a,(p_foreign)
        or a
        ld hl,m_fwon
        jr nz,pe_msg            ; livello scaricato: nessuna validazione
        ld a,1
        ld (v_valid),a
        call do_save            ; la validazione si scrive nella bozza in flash
        ld hl,m_won
        jr pe_msg
pe_quit:
        ld hl,m_quit
pe_msg: ld (v_msg),hl
        ld a,(v_curx)           ; cursore dell'editor sul punto di partenza, ben visibile
        and 0xF8
        cp 113
        jr c,pe_c
        ld a,112
pe_c:   ld (v_scrx),a
        call init_sprite
        ld a,1
        ld (v_redr),a
        ld (v_dirty),a
        ret

play_status:
        ld a,(p_ring)
        or a
        jp nz,hud_update        ; V9958: punteggio con gli sprite
        ld hl,p_stat
        call vdp_cmd
        ld a,15
        ld (FORCLR),a
        ld a,1
        ld (BAKCLR),a
        ld hl,2
        ld (GRPACX),hl
        ld hl,194
        ld (GRPACY),hl
        ld hl,s_coins
        call print_str
        ld a,(p_coins)
        call print_num3
        ld hl,s_keys
        call print_str
        ld a,(p_keys)
        add a,'0'
        call print_char
        ld hl,s_kills
        call print_str
        ld a,(p_kills)
        call print_num3
        ld hl,2
        ld (GRPACX),hl
        ld hl,203
        ld (GRPACY),hl
        ld hl,s_playhelp
        call print_str
        jp status_copy

; ------------------------------------------------------------------------- lettura tile
; HL = x (px), DE = y (px, con segno) -> A = classe (0xFF = sotto la mappa), E = id tile
; imposta p_tcol/p_trow
tclass: bit 7,h
        jr nz,tc_solid
        ld a,h
        cp MAPW*16/256
        jr nc,tc_solid
        bit 7,d
        jr nz,tc_empty
        ld a,d
        or a
        jr nz,tc_pit
        ld a,e
        cp MAPH*16
        jr nc,tc_pit
        srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        ld a,l
        ld (p_tcol),a
        ld a,e
        rrca
        rrca
        rrca
        rrca
        and 15
        ld (p_trow),a
        ld h,a
        ld e,l
        ld l,0
        srl h
        rr l
        ld d,0
        add hl,de
        ld de,MAP
        add hl,de
        ld e,(hl)
        ld d,0
        ld hl,tile_class
        add hl,de
        ld a,(hl)
        ret
tc_solid:
        ld a,1
        ld e,0
        ret
tc_empty:
        xor a
        ld e,0
        ret
tc_pit: ld a,0xFF
        ld e,0
        ret

; B = scarto x, C = scarto y dal vertice della figura -> A = classe, E = id
probe:  ld hl,(p_x)
        ld e,b
        ld d,0
        add hl,de
        push hl
        ld hl,(p_y)
        ld e,c
        ld d,0
        add hl,de
        ex de,hl
        pop hl
        jp tclass

; carry = la classe A (tile E) ferma il movimento (i marcatori, porta d'uscita DOORT/DOORB compresa, si attraversano)
blocks: cp 1
        jr z,bl_y
        cp 6
        jr z,bl_y
        or a
        ret
bl_y:   scf
        ret

; ------------------------------------------------------------------------- fisica
play_physics:
        ld a,(p_dead)
        or a
        jr z,pp_alive
        dec a
        ld (p_dead),a
        ld bc,hero_die_i        ; animazione della morte; alla fine, senza piu' vite, game over (hud.asm)
        call seg3_tr
        ld a,(p_dead)
        or a
        ret nz
        ld a,(p_climb)          ; la lapide (cella bo_col, bo_row: hero_die_i) resta sulla mappa, se la cella e' vuota
        or a
        jr z,pp_nt
        call tile_ptr
        ld a,(hl)
        or a
        ld a,T_TOMB
        call z,settile
pp_nt:  call gun_drop           ; la pistola resta dove e' morto (gun.asm)
        call respawn_hero
        ld a,(sw_on)            ; appena rinato: lampeggia e per INV_T fotogrammi nemici e boss non gli fanno male (pericoli e vuoto si')
        or a
        ret z
        call hero_inv
        ld (hl),INV_T
        ret

; HL = p_inv dell'eroe, NZ = invulnerabile (appena rinato o travestito). hero_inv: eroe del blocco attivo; inv_iy: IY = suo "morto" (p_dead / HS0 / HS1)
hero_inv:
        ld a,(p_two)
        or a
        jr z,hi_0
        ld a,(p_cur)
        or a
        jr hi_0
inv_iy: ld a,iyl
        sub (HS1+HO_DEAD) & 255
        sub 1
        sbc a,a                 ; NZ solo per HS1
hi_0:   ld hl,p_inv
        jr z,hi_1
        inc hl
hi_1:   ld a,(hl)
        set 1,l                 ; p_cst: anche travestito
        or (hl)
        res 1,l
        ret

; il travestimento cade: chi lo porta attacca (sparo, frusta, balzo) o muore; via anche l'avviso. cst_off: eroe attivo, cst_iy: come inv_iy
cst_iy: call inv_iy
        jr cst_z
cst_off:
        call hero_inv
cst_z:  set 1,l                 ; p_cst
        ld a,(hl)
        or a
        ret z
        xor a
        ld (hl),a
        ld (bn_t),a
        ld hl,h_dirty
        set 6,(hl)
        ret

pp_alive:
        ; --- ambiente: acqua / scala (punto centrale) ---
        ld bc,0x0808
        call probe
        ld c,a                  ; classe del punto centrale (acqua e scala)
        cp 4
        ld a,0
        jr nz,pp_nw
        inc a
pp_nw:  ld (p_water),a
        ld a,c
        cp 5
        ld a,0
        jr nz,pp_nc
        inc a
pp_nc:  ld (p_cavail),a
        or a
        jr nz,pp_cl
        ld a,(p_climb)          ; si stava arrampicando: in cima alla corda?
        or a
        call nz,rope_top
        xor a
        ld (p_climb),a
pp_cl:  call bul_fire           ; limite di velocita' sul terreno (p_vlim) e sparo (bullets.asm)
        ; --- movimento orizzontale ---
        ld hl,(p_vx)
        ld a,(v_k8)
        bit 7,a
        jr z,pp_nr
        ld de,ACC
        add hl,de
        xor a
        ld (p_face),a
        jr pp_clamp
pp_nr:  bit 4,a
        jr z,pp_fr
        ld de,-ACC
        add hl,de
        ld a,1
        ld (p_face),a
        jr pp_clamp
pp_fr:  bit 7,h                 ; attrito
        jr nz,pp_fn
        ld a,h
        or l
        jr z,pp_vdone
        ld de,-ACC
        add hl,de
        bit 7,h
        jr z,pp_vdone
        ld hl,0
        jr pp_vdone
pp_fn:  ld de,ACC
        add hl,de
        bit 7,h
        jr nz,pp_vdone
        ld hl,0
        jr pp_vdone
pp_clamp:
        ld de,(p_vlim)
pp_mx:  bit 7,h
        jr nz,pp_neg
        push hl
        or a
        sbc hl,de
        pop hl
        jr c,pp_vdone
        ex de,hl                ; vx > limite: vx = limite
        jr pp_vdone
pp_neg: push hl
        call neg_hl
        or a
        sbc hl,de
        pop hl
        jr c,pp_vdone
        ld hl,0                 ; -vx > limite: vx = -limite
        or a
        sbc hl,de
pp_vdone:
        ld (p_vx),hl
        ; --- salto / scala / gravita' ---
        ld hl,(p_vy)
        ld a,(v_k8)
        bit 0,a
        jr z,pp_nojump
        ld a,(p_jh)
        or a
        jr nz,pp_grav
        ld a,1
        ld (p_jh),a
        ld a,(p_water)
        or a
        jr z,pp_dry
        ld hl,0xFD80            ; nuoto: spinta verso l'alto
        jr pp_grav
pp_dry: ld a,(p_ground)
        or a
        jr z,pp_clj
        ld hl,JUMPV
        xor a
        ld (p_ground),a
        ld (p_climb),a
        ld a,SFX_JUMP
        call sfx_a
        jr pp_grav
pp_clj: ld a,(p_climb)          ; salto dalla scala
        or a
        jr z,pp_grav
        ld hl,0xFD00
        xor a
        ld (p_climb),a
        jr pp_grav
pp_nojump:
        xor a
        ld (p_jh),a
        bit 7,h                 ; salto variabile: rilasciando si accorcia
        jr z,pp_grav
        ld a,h
        cp 0xFE
        jr nc,pp_grav
        ld hl,0xFE00
pp_grav:
        ld a,(p_cavail)
        or a
        jr z,pp_ng
        ld a,(v_k8)
        and 0x60                ; su/giu' sulla scala
        jr z,pp_hold
        ld a,1
        ld (p_climb),a
pp_hold:
        ld a,(p_climb)
        or a
        jr z,pp_ng
        ld hl,0
        ld a,(v_k8)
        bit 5,a
        jr z,pp_cd
        ld hl,0xFF00            ; su
        jr pp_gdone
pp_cd:  bit 6,a
        jr z,pp_gdone
        ld hl,0x0100            ; giu'
        jr pp_gdone
pp_ng:  ld a,(p_water)
        or a
        ld de,GRAV
        jr z,pp_gv
        ld de,0x0010
pp_gv:  add hl,de
        bit 7,h
        jr nz,pp_gdone
        ld a,(p_water)
        or a
        ld a,4
        jr z,pp_gm
        ld a,1
pp_gm:  cp h
        jr nc,pp_gdone
        ld h,a
        ld l,0
pp_gdone:
        ld (p_vy),hl
        ; --- spostamento X ---
        ld hl,(p_x)
        ld de,(p_vx)
        call add88x             ; aggiorna p_x/p_xf
        ld hl,(p_vx)
        ld a,h
        or l
        jr z,pp_xdone
        bit 7,h
        jr nz,pp_left
        ld b,12                 ; verso destra: bordo x+12
        call col_x
        jr nc,pp_xdone
        ld hl,(p_x)
        ld de,12
        add hl,de
        ld a,l
        and 0xF0
        ld l,a
        ld de,-13
        add hl,de
        ld (p_x),hl
pp_xst: ld hl,0                 ; contro un muro: vx = 0, frazione azzerata
        ld (p_vx),hl
        xor a
        ld (p_xf),a
        jr pp_xdone
pp_left:
        ld b,3
        call col_x
        jr nc,pp_xdone
        ld hl,(p_x)
        ld de,3
        add hl,de
        ld a,l
        and 0xF0
        ld l,a
        ld de,16-3
        add hl,de
        ld (p_x),hl
        jr pp_xst
pp_xdone:
        ; --- spostamento Y ---
        ld hl,(p_y)
        ld (p_oy),hl
        call add88y
        xor a
        ld (p_ground),a
        ld hl,(p_vy)
        bit 7,h
        jr nz,pp_up
        ld a,h
        or l
        jr z,pp_ysol
        ; in discesa: bordo inferiore y+15
        ld b,3
        call land_at
        jr c,pp_land
        ld b,12
        call land_at
        jr nc,pp_ysol
pp_land:
        ld hl,(p_y)
        ld de,15
        add hl,de
        ld a,l
        and 0xF0
        ld l,a
        ld de,-16
        add hl,de
        ld (p_y),hl
        ld hl,0
        ld (p_vy),hl
        xor a
        ld (p_yf),a
        ld a,1
        ld (p_ground),a
        jr pp_ydone
pp_up:  ld b,3                  ; in salita: bordo superiore y
        ld c,0
        call probe
        call blocks
        jr c,pp_bump
        ld b,12
        ld c,0
        call probe
        call blocks
        jr nc,pp_ysol
pp_bump:
        call head_hit           ; blocchi colpiti da sotto
        ld hl,(p_y)
        ld a,l
        and 0xF0
        ld l,a
        ld de,16
        add hl,de
        ld (p_y),hl
        ld hl,0
        ld (p_vy),hl
        xor a
        ld (p_yf),a
        jr pp_ydone
pp_ysol:
        ; appoggio sul pavimento senza movimento verticale
        ld hl,(p_vy)
        bit 7,h
        jr nz,pp_ydone
        ld b,3
        call floor_at
        jr c,pp_gset
        ld b,12
        call floor_at
        jr nc,pp_ydone
pp_gset:
        ld a,1
        ld (p_ground),a
pp_ydone:
        call plat_hero          ; piattaforme mobili
        call touch_all
        call crumble_check
        jp crumble_update

neg_hl: ld a,l
        cpl
        ld l,a
        ld a,h
        cpl
        ld h,a
        inc hl
        ret

; (HL=x) += DE(vx 8.8) con parte frazionaria in p_xf
add88x: ld a,(p_xf)
        add a,e
        ld (p_xf),a
        ld a,d
        adc a,0
        ld e,a
        rla
        sbc a,a
        ld d,a
        add hl,de
        ld (p_x),hl
        ret
add88y: ld de,(p_vy)
        ld hl,(p_y)
        ld a,(p_yf)
        add a,e
        ld (p_yf),a
        ld a,d
        adc a,0
        ld e,a
        rla
        sbc a,a
        ld d,a
        add hl,de
        ld (p_y),hl
        ret

; collisione orizzontale sul bordo B: punti in alto (y) e in basso (y+15). CF=1 se blocca
col_x:  ld c,0
        push bc
        call probe
        call blocks
        pop bc
        ret c
        ld c,15
        call probe
        jp blocks

; atterraggio sul bordo inferiore (y+15) con x+B: pieno, oppure piattaforma attraversabile dall'alto
land_at:
        ld c,15
        push bc
        call probe
        pop bc
        cp 5
        call z,lad_ok
        push af
        call blocks
        jr c,la_y
        pop af
        cp 2
        jr nz,la_n
        ; piattaforma: vale solo se prima i piedi erano sopra il suo bordo superiore
        ld hl,(p_y)
        ld de,15
        add hl,de
        ld a,l
        and 0xF0
        ld l,a
        ex de,hl                ; DE = bordo superiore della riga
        ld hl,(p_oy)
        ld bc,15
        add hl,bc
        or a
        sbc hl,de
        ret                     ; CF=1 se i piedi precedenti erano sopra
la_y:   pop af
        scf
        ret
la_n:   or a
        ret

; il punto centrale ha appena lasciato la classe 5 arrampicandosi: se i piedi sono nella cima della corda (T_M05, a filo del piano,
; senza il tile in piu' sopra che hanno le scale) l'eroe si appoggia sopra di essa invece di ricadere e risalire a meta' tile
rope_top:
        ld bc,0x080F
        call probe
        ld a,e
        cp T_M05
        ret nz
        ld hl,(p_y)
        ld de,15
        add hl,de
        ld a,l
        and 0xF0
        ld l,a
        ld de,-16
        add hl,de
        ld (p_y),hl
        ld hl,0
        ld (p_vy),hl
        xor a
        ld (p_yf),a
        inc a
        ld (p_ground),a
        ret

; scala (classe 5) sotto i piedi: e' un appoggio (come una piattaforma) se non ci si sta arrampicando e non si preme GIU' -> A = 2, altrimenti A = 5
lad_ok: ld a,(v_k8)
        and 0x40
        ld hl,p_climb
        or (hl)
        ld a,5
        ret nz
        ld a,2
        ret

; pavimento subito sotto i piedi (y+16) a x+B
floor_at:
        ld c,16
        call probe
        cp 5
        call z,lad_ok
        push af
        call blocks
        jr c,fa_y
        pop af
        cp 2
        jr nz,fa_n
        ld hl,(p_y)             ; piattaforma: se i piedi sono esattamente sul bordo
        ld de,16
        add hl,de
        ld a,l
        and 0x0F
        jr nz,fa_n
        scf
        ret
fa_y:   pop af
        scf
        ret
fa_n:   or a
        ret

; tocca i 6 punti della figura e applica gli effetti dei tile
touch_all:
        ; la figura e' alta 16 px: i 3 punti per colonna (y+2, y+8, y+15) cadono al massimo in 2 righe di tile. Si saltano le sonde che
        ; ricadono sullo stesso tile di una gia' fatta (stessi effetti): y mod 16 = 0, 14, 15 -> 1 riga; 8..13 -> righe y+2 e y+8; 1..7 -> y+2 e y+15
        ld a,(p_y)
        and 15
        ld hl,tp_tab1
        ld b,2
        jr z,ta_s
        cp 14
        jr nc,ta_s
        cp 8
        ld hl,tp_tab2
        ld b,4
        jr nc,ta_s
        ld hl,tp_tab3
ta_s:   ld a,b
        ld (p_cnt),a
ta_l:   ld b,(hl)
        inc hl
        ld c,(hl)
        inc hl
        push hl
        call probe
        call touch
        pop hl
        ld a,(p_dead)
        or a
        ret nz
        ld a,(p_exit)
        or a
        ret nz
        ld a,(p_cnt)
        dec a
        ld (p_cnt),a
        jr nz,ta_l
        ret
tp_tab1: db 3,2, 12,2
tp_tab2: db 3,2, 12,2, 3,8, 12,8
tp_tab3: db 3,2, 12,2, 3,15, 12,15

touch:  cp 3
        jr z,t_die
        cp 0xFF
        jr z,t_die
        cp 7
        jr z,t_pick
        cp 8
        ret nz
        ld a,e
        cp T_DOORT              ; uscita: la porta (DOORT sopra DOORB); il portale e' la partenza e si attraversa
        jr z,t_win
        cp T_DOORB
        jr z,t_win
        cp T_SPRING
        jr z,t_spring
        cp T_LEVER
        jr z,t_lever
        cp T_CHKPT
        ret nz
        ld a,(p_tcol)           ; checkpoint: da qui si riparte
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld (p_sx),hl
        ld a,(p_trow)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld (p_sy),hl
        ld a,(p_tcol)           ; lo stendardo diventa "Checkpoint selezionato" (tile 53, decorazione: non si tocca piu')
        ld (bo_col),a
        ld a,(p_trow)
        ld (bo_row),a
        ld a,T_CHKON
        jp settile
t_lever: ld bc,lever_i         ; leva: apre i cancelli (bullets.asm)
        jr t_sw3
t_win:  ld bc,door_try_i        ; uscita: tasto azione e chiave (hud.asm, segmento 3)
t_sw3:   jp seg3_tr
t_spring:
        ld hl,(p_vy)
        bit 7,h
        ret nz
        ld hl,SPRINGV
        ld (p_vy),hl
        xor a
        ld (p_ground),a
        ret
t_die:  ld a,(p_dead)
        or a
        ret nz
        ld a,DEAD_T
        ld (p_dead),a
        call hud_die
        ld a,SFX_DIE
        jp sfx_a
t_pick: ld a,e
        cp T_GUN                ; pistola lasciata da chi e' morto (gun.asm)
        jp z,gun_pick
        cp T_UNIF
        jr z,tpk_d              ; divisa da poliziotto (hud_item_i)
        cp T_KEY
        jr nz,tpk_c
        ld a,(p_keys)           ; la chiave non e' una moneta
        inc a
        ld (p_keys),a
        jr tpk_d
tpk_c:  cp T_GEM
        ld b,1
        jr nz,tpk_a
        ld b,5                  ; la gemma vale 5
tpk_a:  ld a,(p_coins)
        add a,b
        jr nc,tpk_s
        ld a,255
tpk_s:  ld (p_coins),a
tpk_d:  ld a,e
        call hud_item           ; punteggio / vita (livelli alti)
        ld a,SFX_COIN
        call sfx_a
tpk_rm: ld a,(p_trow)           ; il tile sparisce dalla mappa
        ld h,a
        ld l,0
        srl h
        rr l
        ld a,(p_tcol)
        ld e,a
        ld d,0
        add hl,de
        ld de,MAP
        add hl,de
        ld (hl),0
        ld a,(p_tcol)
        ld (bo_col),a
        ld a,(p_trow)
        ld (bo_row),a
        call cell_changed
        jp play_status

; ------------------------------------------------------------------------- sprite
play_sprite:
        call hero_calcframe
        jr ps_cf
; sceglie il frame dell'animazione (A = frame, anche in p_frame)
hero_calcframe:
        ld a,(p_ground)
        or a
        ld b,3
        jr z,ps_f
        ld hl,(p_vx)
        ld a,h
        or a
        jr nz,ps_run
        ld a,l
        cp 0x40
        jr nc,ps_run
        ld b,0
        jr ps_f
ps_run: ld a,(p_anim)
        inc a
        ld (p_anim),a
        and 8
        ld b,1
        jr z,ps_f
        ld b,2
ps_f:   ld a,(p_face)
        or a
        jr z,ps_nf
        ld a,b
        add a,4
        ld b,a
ps_nf:  ld a,b
        ld (p_frame),a
        ret
ps_cf:  ld a,(p_frame)
        ld hl,p_lastf
        cp (hl)
        jr z,ps_attr
        ld (hl),a
        ld l,a                  ; ROM: A000 + frame*192 + 32
        ld h,0
        ld d,h
        ld e,l
        add hl,hl
        add hl,de               ; *3
        ld b,6
ps_sh:  add hl,hl
        djnz ps_sh              ; *192
        ld de,0xA000+32
        add hl,de
        push hl
        ld hl,0x7400
        call vram_w
        pop hl
        ld b,4
ps_cl:  push bc
        ld bc,0x1098
        otir
        ld bc,32
        add hl,bc
        pop bc
        djnz ps_cl
ps_attr:
        ld hl,0x7600
        call vram_w
        ld a,(p_dead)
        or a
        jr z,ps_vis
        ld hl,hide_attr         ; morto: i 4 sprite dell'eroe spariscono
        ld bc,0x0898
        otir
        ld hl,hide_attr
        ld bc,0x0898
        otir
        jp ent_sprites
ps_vis: ld hl,(p_x)
        ld de,(p_cam)
        or a
        sbc hl,de
        ld d,l                  ; D = X sullo schermo
        ld hl,(p_y)
        ld a,l
        dec a
        ld e,a                  ; E = Y sprite (y-1)
        ld c,0
ps_pl:  ld a,e
        out (0x98),a
        ld a,d
        out (0x98),a
        ld a,(p_frame)          ; pattern = 4 + frame*16 + layer*4
        add a,a
        add a,a
        add a,a
        add a,a
        add a,c
        add a,4
        out (0x98),a
        xor a
        out (0x98),a
        ld a,c
        add a,4
        ld c,a
        cp 16
        jr nz,ps_pl
        jp ent_sprites          ; poi i nemici e il terminatore

m_won:    db "  Cleared! Validated",0
m_quit:   db "  Test stopped",0
s_coins:  db "COINS ",0
s_kills:  db "  ENEMIES ",0
s_keys:   db "  KEYS ",0
s_playhelp: db "ARROWS SPACE=jump ESC=exit",0
