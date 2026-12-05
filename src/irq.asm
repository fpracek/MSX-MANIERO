; irq.asm - HUD fermo con l'interruzione di linea del V9958 (livelli alti). Vive nel segmento 3 (come hud.asm).
; Lo scorrimento hardware R#26/R#27 vale per tutto lo schermo: invece di ricopiare le due fasce ruotate della camera a ogni
; fotogramma (2 KB di HMMM, ~20% del tempo), la ISR (IM 2, due volte per fotogramma) porta lo scroll a 0 sulle righe
; dell'HUD e lo rimette alla camera sulle righe di gioco. Solo la IRQ di linea e' attiva (IE0 spento: il vblank resta a polling).
;
; Atomicita' sulla porta 0x99: ogni coppia di byte (registro, indirizzo) del codice normale sta fra DI e `call vei`
; (editor.asm). L'unica eccezione sono i frame compilati degli sprite (centinaia di coppie): la ISR riconosce dal PC
; interrotto se e' in mezzo a una coppia e, dopo aver finito, rimanda il primo byte (E) per ripristinarla.

RG0SAV  equ 0xF3DF
ISRADR  equ 0xEDED              ; indirizzo del gestore = valore di ogni byte della tabella (0xED) x2
ISRTAB  equ 0xEC00              ; 257 byte di vettori: I = 0xEC
LTOP    equ 5                   ; R#19: la ISR parte all'inizio della riga 7 (ultima riga dell'HUD alto): il gioco comincia alla riga 8
LBOT    equ 181                 ; la ISR parte nell'ultima riga di gioco (183): l'HUD basso comincia alla riga 184
ISYNC   equ 180                 ; v >= ISYNC: la cucitura (riga 200 - v <= 20) la fa la ISR dell'evento 0 contando le righe

irq_start_i:
        di
        ld hl,0x7600+40         ; sprite hardware 10-12: tre strisce blu di 16x1 a x = 0, 16, 32 alla riga 184 (il filetto dell'HUD basso).
        call vram_w             ; Se la ISR cambia R#23 qualche pixel dopo l'inizio della riga 184, la parte sinistra mostrerebbe ancora
        ld hl,bl_sat            ; la riga di gioco: lo sprite la copre di blu (gli sprite non seguono R#23). Il piano 13 chiude la lista:
        ld bc,0x0D98            ; niente HUD a sprite lasciato da un livello piatto
        otir
        ld hl,0x7800+252*8      ; pattern 252: riga 0 tutta accesa (16 px)
        call vram_w
        ld hl,bl_pat
        ld bc,0x2098
        otir
        ld hl,0x7400+10*16      ; colori dei piani 10-12: blu (14) nella riga 0
        call vram_w
        ld hl,bl_col
        ld bc,0x3098
        otir
        ld hl,ISRTAB
        ld de,ISRTAB+1
        ld bc,256
        ld (hl),0xED
        ldir
        ld hl,isr_rom
        ld de,ISRADR
        ld bc,isr_end-isr_rom
        ldir
        xor a
        ld (isr_st),a
        ld (vdp_r15),a
        ld (sw_inframe),a
        ld hl,isr_ev            ; evento 0 (riga alta): lo riempie sw_show; evento 1 (ritorno a capo dell'anello): spento; evento 2: HUD basso
        ld (hl),LTOP            ; [riga d'ingresso - 1, R#23, R#26, R#27, R#2]
        inc hl
        ld (hl),248
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0x1F
        inc hl
        ld (hl),0xFF            ; evento 1 spento
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0x1F
        inc hl
        ld (hl),LBOT            ; evento 2: HUD basso (righe 204-211 della pagina 0)
        inc hl
        ld (hl),196-184         ; la fascia bassa sta in ogni pagina, righe 196-203
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0x1F
        inc hl
        ld (hl),189             ; evento 3: HUD alto del fotogramma dopo (righe 196-203)
        inc hl
        ld (hl),204             ; fascia alta: pagina 0, righe 204-211
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0
        inc hl
        ld (hl),0x1F
        ld a,LTOP+204           ; R#19 = riga + R#23 (204)
        ld e,19
        call wrreg
        ld a,204                ; HUD alto: righe 204-211 della pagina 0
        ld e,23
        call wrreg
        xor a
        ld e,26
        call wrreg
        xor a
        ld e,27
        call wrreg
        ld a,(RG1SAV)           ; IE0 spento: il vblank non genera interrupt (resta il polling di S#0)
        or 2                    ; (RG1SAV non ha il bit sprite 16x16: irq_stop lo ripristina da isr_r1)
        ld (isr_r1),a
        and 0xDF
        ld (RG1SAV),a
        ld e,1
        call wrreg
        ld a,(RG0SAV)           ; IE1 acceso: interrupt di linea
        or 0x10
        ld e,0
        call wrreg
        ld a,ISRTAB>>8
        ld i,a
        im 2
        ld a,1
        ld (irq_on),a
        jp vei

irq_stop_i:
        ld a,(irq_on)
        or a
        ret z
        di
        xor a
        ld (irq_on),a
        im 1
        ld a,(RG0SAV)
        ld e,0
        call wrreg
        ld a,(isr_r1)
        ld (RG1SAV),a
        ld e,1
        call wrreg
        xor a                   ; posizione verticale e scroll a zero per i menu
        ld e,23
        call wrreg
        xor a
        ld e,26
        call wrreg
        xor a
        ld e,27
        call wrreg
        ld a,1                  ; azzera il flag FH ancora pendente (S#1)
        out (0x99),a
        ld a,0x8F
        out (0x99),a
        in a,(0x99)
        xor a
        out (0x99),a
        ld a,0x8F
        out (0x99),a
        ret

bl_sat: db 183,0,252,0, 183,16,252,0, 183,32,252,0, 216
bl_pat: db 0xFF,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0, 0xFF,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0
bl_col: db 14,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        db 14,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
        db 14,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

; HL = camera (px) -> C = R#27 = (8 - cam%8) % 8, B = R#26 = ((cam%256) + 7) / 8
irq_regs:
        ld a,l
        and 7
        ld b,a
        ld a,8
        sub b
        and 7
        ld c,a
        ld h,0
        ld de,7
        add hl,de
        srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        ld b,l
        ret

; ---- il gestore: copiato in RAM a ISRADR (solo salti relativi e indirizzi assoluti)
; Quattro eventi per fotogramma (tabella isr_ev: R#19, R#23, R#26, R#27 per evento): 0 = riga 8, inizio del gioco (scroll verticale e
; orizzontale della camera); 1 = ritorno a capo dell'anello verticale (opzionale, R#19 = 0xFF se spento); 2 = riga 184, HUD basso
; (scroll 0, R#23 = 16); 3 = riga 191, prepara l'HUD alto del fotogramma dopo (R#23 = 192). L'HUD sta nelle righe 192-207 di ogni vista.
; Percorso veloce (codice normale: le coppie sulla 0x99 sono protette da DI). Dentro un frame compilato (sw_inframe) si controlla
; prima se il PC e' fra i due out di una coppia.
isr_rom:
        push af
        push hl
        ld a,(sw_inframe)
        or a
        jr z,isr_g
        ld hl,4                 ; PC interrotto: SP+4 (HL, AF, ritorno)
        add hl,sp
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld a,(hl)               ; prossima istruzione: ld a,d / adc a,0 / ld d,a = siamo fra i due out della coppia
        cp 0x7A
        jr z,isr_m
        cp 0xCE
        jr z,isr_m
        cp 0x57
        jr z,isr_m
        cp 0xD3                 ; out (0x99),a preceduto da ld d,a: e' il secondo
        jr nz,isr_g
        dec hl
        ld a,(hl)
        cp 0x57
        jr nz,isr_g
isr_m:  ld a,1
        ld (isr_mp),a
        in a,(0x99)             ; il primo byte e' in sospeso: leggere lo stato azzera il latch (ma consuma il flag di vblank: lo si ricorda)
        and 0x80
        ld hl,isr_vb
        or (hl)
        ld (hl),a
isr_g:  push bc
        push de
        ld a,(isr_st)
        cp 2
        jr nz,isr_gn
        ld a,(isr_ev+11)        ; evento 2 (HUD basso): percorso corto, cosi' la ISR arriva all'attesa di HR a meta' riga e
        ld b,a                  ; tollera un ritardo di ingresso di ~50 us
        ld a,(isr_ev+14)
        ld e,a
        ld a,(isr_ev+12)
        ld (isr_s26),a
        ld a,(isr_ev+13)
        ld (isr_s27),a
        ld c,0x99
        ld d,0x97
        ld h,0x82
        ld l,2
        jr isr_ws
isr_gn: ld a,(isr_st)
        ld l,a
        add a,a
        add a,a
        add a,l                 ; * 5 byte per evento
        add a,isr_ev & 255
        ld l,a
        ld h,isr_ev >> 8
        inc hl
        ld b,(hl)               ; R#23: posizione verticale
        inc hl
        ld a,(hl)               ; R#26 / R#27: scroll orizzontale
        ld (isr_s26),a
        inc hl
        ld a,(hl)
        ld (isr_s27),a
        inc hl
        ld e,(hl)               ; R#2: pagina mostrata
        ld c,0x99
        ld d,0x97
        ld h,0x82
        ld a,(isr_st)
        cp 1
        jr z,isr_o              ; il ritorno a capo dell'anello non si sincronizza (lo copre lo specchio)
        ld l,a
isr_ws: ld a,2                  ; S#2: si aspetta l'inizio del ritorno orizzontale (HR): i registri cambiano fra una riga e l'altra
        out (0x99),a
        ld a,0x8F
        out (0x99),a
isr_w1: in a,(0x99)
        and 0x20
        jr nz,isr_w1
isr_w2: in a,(0x99)
        and 0x20
        jr z,isr_w2
isr_wr: out (c),b               ; R#23 e R#2 subito dopo il rilevamento (il bordo sinistro dura ~12 us)
        out (c),d
        out (c),e
        out (c),h
        ld a,l
        or a
        jr z,isr_sc             ; evento 0
        cp 2
        jr nz,isr_n2            ; evento 3: fatto
isr_sc: ld a,(isr_s26)          ; eventi 0 e 2: scroll orizzontale
        out (0x99),a
        ld a,0x9A
        out (0x99),a
        ld a,(isr_s27)
        out (0x99),a
        ld a,0x9B
        out (0x99),a
        jr isr_n2
isr_o:  out (c),b               ; evento 1 (cucitura): solo R#23
        out (c),d
isr_n2:
        ld a,(isr_st)           ; evento successivo: 0 -> 1 (se attivo, altrimenti 2), 1 -> 2, 2 -> 3, 3 -> 0
        or a
        jr nz,isr_a1
        ld a,e                  ; evento 0 appena applicato (B = R#23, E = R#2): gli eventi 1 e 2 del fotogramma derivano da qui
        ld (isr_ev+14),a        ; HUD basso: stessa pagina
        ld a,(isr_s26)
        ld (isr_ev+7),a
        ld a,(isr_s27)
        ld (isr_ev+8),a
        ld a,b
        add a,8                 ; v = R#23 + 8 (prima riga dell'anello in cima al gioco)
        cp 21
        jr c,isr_x1
        ld l,a
        cp ISYNC
        jr nc,isr_sy            ; cucitura entro la riga 20: troppo vicina per un'altra IRQ, la fa questa ISR
        ld a,198                ; evento 1 alla riga W = 200 - v (ingresso W-1 -> valore W-2), R#23 = v - 200
        sub l
        ld (isr_ev+5),a
        ld a,l
        add a,56
        ld (isr_ev+6),a
        jr isr_x2
isr_x1: ld a,0xFF               ; v <= 20: niente ritorno a capo (le ultime 4 righe vengono dallo specchio)
        ld (isr_ev+5),a
isr_x2:
        ld a,(isr_ev+5)
        inc a                   ; 0xFF -> 0: l'evento 1 e' spento
        ld a,1
        jr nz,isr_s
        inc a
        jr isr_s
; Cucitura vicina alla cima (v >= ISYNC, W = 200 - v <= 20). Se la si lasciasse a una IRQ, R#19 verrebbe scritto (~2,4 righe dopo
; la riga 8) quando la riga di confronto e' gia' passata: l'evento 1 si perde, R#23 resta v - 8 per tutto il fotogramma (righe 192-255
; della pagina a video, HUD alto del fotogramma dopo mancante). Qui si contano i fronti di HR (S#2 e' ancora selezionato):
; 192 - v = W - 8 fronti a partire dalla riga 8. Se la ISR e' gia' oltre la riga 8 il cambio arriva 1-2 righe dopo la riga W:
; quelle righe mostrano 192.. = lo specchio delle righe 0.. dell'anello, identiche (mai in anticipo, che mostrerebbe la riga 255).
isr_sy: ld a,192
        sub l
        ld h,a                  ; fronti da aspettare
isr_y1: in a,(0x99)
        and 0x20
        jr nz,isr_y1
isr_y2: in a,(0x99)
        and 0x20
        jr z,isr_y2
        dec h
        jr nz,isr_y1
        ld a,l
        add a,56
        ld b,a                  ; R#23 = v - 200
        out (c),b
        out (c),d
        ld a,2                  ; evento 1 fatto: il prossimo e' l'HUD basso (R#19 = LBOT + B in isr_s)
        jr isr_s
isr_a1: cp 3
        jr z,isr_a0
        inc a
        jr isr_s
isr_a0: xor a
isr_s:  ld (isr_st),a
        ld l,a
        add a,a
        add a,a
        add a,l                 ; * 5
        add a,isr_ev & 255
        ld l,a
        ld h,isr_ev >> 8
        ld a,(hl)               ; riga (a video - 1) dell'evento successivo: R#19 = riga + R#23 attuale
        add a,b                 ; la riga di confronto di R#19 e' (riga a video + R#23 appena scritto)
        out (0x99),a
        ld a,0x93
        out (0x99),a
        ld a,1                  ; S#1: azzera il flag FH (spegne la richiesta); poi R#15 torna al valore del codice interrotto
        out (0x99),a
        ld a,0x8F
        out (0x99),a
        in a,(0x99)
        ld a,(vdp_r15)
        out (0x99),a
        ld a,0x8F
        out (0x99),a
        ld a,(isr_st)           ; partita online: dopo l'evento 3 (nuovo stato 0) la ISR fa lo scambio di rete (netonline.asm)
        or a
        jr nz,isr_nn
        ld a,(o_net)
        or a
        call nz,net_o_tick
isr_nn: pop de
        pop bc
        ld a,(isr_mp)
        or a
        jr z,isr_e
        xor a
        ld (isr_mp),a
        ld a,e                  ; coppia interrotta: si rimanda il primo byte (E: lo stesso gia' inviato)
        out (0x99),a
isr_e:  pop hl
        pop af
        ei
        reti
isr_end:
