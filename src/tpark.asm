; tpark.asm - nemici dei livelli alti fuori dalla finestra (segmento 15, subito dopo bshot.asm; si chiama con b15c).
; Prima un nemico che usciva dalla finestra spariva e, quando la sua riga rientrava, ricompariva alla posizione di partenza (e uno
; abbattuto rinasceva). Ora:
;  - ENS[i] = stato della voce i della lista ENL: 0 da far comparire, 1 esiste (in ENT o parcheggiato), 2 abbattuto (mai piu');
;  - un nemico che esce dalla finestra si PARCHEGGIA (4 posti x 20 byte: ENT, ENP, y del mondo) e rientra, dov'era, quando la nuova
;    finestra lo contiene; con i posti finiti la voce torna a 0 (alla vecchia maniera);
;  - l'identita' di un nemico in ENT = colonna di partenza (ENP+5/6) + tipo, la prima voce ENL uguale con ENS = 1 (la riga non e'
;    affidabile: ENT+6 e' riusato dallo scalatore). Due nemici identici nella stessa colonna possono scambiarsi la voce: i conti tornano.
; Codice autonomo: niente chiamate ad altri segmenti ne' a BANKW.
ENS     equ 0xCE70              ; 16 byte
PKN     equ 0xCE80              ; nemici parcheggiati
tpk_n   equ 0xCE81
tpk_k   equ 0xCE82
tpk_i   equ 0xCE83
tpk_y   equ 0xCE84
tpk_ep  equ 0xCE85              ; 2 byte: nemico abbattuto di balzo (enemy.asm, pagina 1)
tpk_ld  equ 0xCE87              ; capi (IA 6) abbattuti in questo livello alto: per i seguaci (ai.asm)
PK      equ 0xCE90              ; 4 x 20 byte: ENT (8), ENP (8), y del mondo (2), -
PK_MAX  equ 4

tpk_init:
        ld hl,ENS
        ld de,ENS+1
        ld bc,15
        ld (hl),0
        ldir
        xor a
        ld (PKN),a
        ld (tpk_ld),a
        ret

; B = riga di BIG, (vm_t2) = riga nella finestra: scrive in MAP il marcatore delle voci ENL di quella riga che devono comparire
tsr_mark:
        ld a,(ENL)
        or a
        ret z
        ld c,a
        ld hl,ENL+1
        ld de,ENS
        ld a,(p_ne)
        ld (tpk_n),a
tmk_l:  ld a,(hl)
        inc hl
        ld (tpk_k),a            ; colonna | tipo
        ld a,(hl)
        inc hl
        cp b
        jr nz,tmk_n
        ld a,(de)
        or a
        jr nz,tmk_n
        ld a,(tpk_n)
        cp E_MAX
        jr nc,tmk_n             ; niente posto in ENT: la voce resta da far comparire
        inc a
        ld (tpk_n),a
        ld a,1
        ld (de),a
        push hl
        push de
        push bc
        ld a,(vm_t2)
        ld h,a
        ld l,0
        srl h
        rr l                    ; riga * 128
        ld bc,MAP
        add hl,bc
        ld a,(tpk_k)
        and 0x3F
        ld c,a
        ld b,0
        add hl,bc
        ld a,(tpk_k)
        ld c,a
        ld a,T_GOBLIN
        bit 7,c
        jr z,tmk_m
        ld a,T_BAT
tmk_m:  ld (hl),a
        pop bc
        pop de
        pop hl
tmk_n:  inc de
        dec c
        jr nz,tmk_l
        ret

; HL = nemico (ENT) -> HL = &ENS della sua voce (la prima uguale con ENS = 1), CF = 1 se non c'e'
tpk_find:
        ld a,(hl)
        ld b,a                  ; tipo
        ld de,ENP-ENT+5
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)               ; x di partenza
        ld a,e
        rrca
        rrca
        rrca
        rrca
        and 15
        ld e,a
        ld a,d
        add a,a
        add a,a
        add a,a
        add a,a
        or e
        and 0x3F                ; colonna
        bit 1,b
        jr z,tpf_t
        or 0x80                 ; pipistrello
tpf_t:   ld c,a
        ld a,(ENL)
        or a
        jr z,tpf_no
        ld b,a
        ld hl,ENL+1
        ld de,ENS
tpf_l:   ld a,(hl)
        cp c
        jr nz,tpf_n
        ld a,(de)
        cp 1
        jr z,tpf_ok
tpf_n:   inc hl
        inc hl
        inc de
        djnz tpf_l
tpf_no:  scf
        ret
tpf_ok:  ex de,hl
        or a
        ret

; DE = nemico abbattuto: la sua voce non rinasce e il nemico diventa una moneta (killcoin.asm). Senza sprite software (V9938)
; la moneta non si puo' disegnare: il nemico sparisce e basta. IX e IY conservati.
tpk_kill:
        ex de,hl
        ld a,(p_tall)
        or a
        jr nz,tkl_t
        ld a,(sw_on)            ; livelli piatti: solo l'animazione, senza moneta
        or a
        jp nz,cn_new
        ld (hl),a
        ret
tkl_t:  push hl
        ld de,ENP-ENT
        add hl,de
        ld a,(hl)
        cp 6
        jr nz,tkl_l
        ld hl,tpk_ld            ; un capo in meno
        inc (hl)
tkl_l:  pop hl
        push hl
        call tpk_find
        jr c,tkl_c
        ld (hl),2
tkl_c:  pop hl
        jp cn_new

; A = indice -> HL = posto A del parcheggio
tpk_slot:
        ld c,a
        add a,a
        add a,a
        add a,c
        add a,a
        add a,a                 ; A * 20
        ld l,a
        ld h,0
        ld bc,PK
        add hl,bc
        ret

; IX = nemico che esce dalla finestra (p_cr e y ancora quelli della vecchia finestra)
tpk_park:
        ld a,(p_tall)
        or a
        ret z
        ld a,(ix+0)
        cp E_COIN
        ret z                   ; una moneta (killcoin.asm) fuori finestra sparisce
        push ix
        pop hl
        call tpk_find
        ret c                   ; senza voce (livello piatto, lista piena): sparisce e basta
        ld a,(PKN)
        cp PK_MAX
        jr c,tpa_ok
        ld (hl),0               ; parcheggio pieno: tornera' alla posizione di partenza
        ret
tpa_ok: call tpk_slot
        ex de,hl
        push ix
        pop hl
        ld bc,8
        ldir                    ; ENT
        push ix
        pop hl
        push de
        ld de,ENP-ENT
        add hl,de
        pop de
        ld bc,8
        ldir                    ; ENP
        ld a,(p_cr)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ld c,(ix+3)
        ld b,0
        add hl,bc               ; y del mondo
        ex de,hl
        ld (hl),e
        inc hl
        ld (hl),d
        ld hl,PKN
        inc (hl)
        ret

; dopo il cambio di finestra (p_cr nuovo, p_ne = nemici rimasti in ENT): rientrano i parcheggiati che ora sono nella finestra
tpk_unpark:
        ld a,(p_tall)
        or a
        ret z
        xor a
        ld (tpk_i),a
tup_l:  ld a,(tpk_i)
        ld hl,PKN
        cp (hl)
        ret nc
        call tpk_slot
        push hl
        ld de,16
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)               ; y del mondo
        ld a,(p_cr)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl
        add hl,hl
        add hl,hl
        ex de,hl
        or a
        sbc hl,de               ; y nella nuova finestra
        pop de                  ; DE = posto
        bit 7,h
        jr nz,tup_n
        ld a,h
        or a
        jr nz,tup_n
        ld a,l
        cp 176
        jr nc,tup_n
        ld (tpk_y),a
        ld a,(p_ne)
        cp E_MAX
        jr nc,tup_n
        add a,a
        add a,a
        add a,a
        ld l,a
        ld h,0
        ld bc,ENT
        add hl,bc
        ex de,hl                ; DE = ENT[p_ne], HL = posto
        ld bc,8
        ldir                    ; ENT; HL = parte ENP del posto
        ld a,(p_ne)
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        push hl
        ld hl,ENP
        add hl,de
        ex de,hl
        pop hl
        ld bc,8
        ldir                    ; ENP
        ld a,(p_ne)
        add a,a
        add a,a
        add a,a
        ld e,a
        ld d,0
        ld ix,ENT
        add ix,de
        ld a,(tpk_y)
        ld (ix+3),a
        ld a,(ix+0)
        cp 2
        jr nz,tup_g
        ld a,(tpk_y)
        ld (ix+6),a             ; il pipistrello ondeggia attorno alla nuova quota
tup_g:  ld hl,p_ne
        inc (hl)
        ld hl,PKN               ; il posto si libera: ci va l'ultimo
        dec (hl)
        ld a,(tpk_i)
        cp (hl)
        jp z,tup_l
        call tpk_slot
        ex de,hl
        ld a,(PKN)
        call tpk_slot
        ld bc,20
        ldir
        jp tup_l
tup_n:  ld hl,tpk_i
        inc (hl)
        jp tup_l
tpark_end:
