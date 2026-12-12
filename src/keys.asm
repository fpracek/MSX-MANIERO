; keys.asm - ridefinizione dei tasti dei due giocatori (voce REDEFINE KEYS del menu). Segmento 2, finestra 8000: si entra da k2c
; (editor.asm) con BANKW = 2; pc_bk = 0x3D fa tornare print_char / fx15 a questo segmento.
; KMAP / KMAP2 (giocatore 1 / 2): 8 coppie (riga della matrice, maschera) per i bit 0-7 di p_in1 / p_in2 (0 salto, 1 non usato,
; 2 azione, 3 sparo, 4 sinistra, 5 su, 6 giu', 7 destra); le legge read_inputs (coop.asm, kb_map) ogni fotogramma. I joystick
; restano sempre attivi. Salvataggio nel record impostazioni della flash: SETREC+0x54 (giocatore 1, 16 byte), SETREC+0x64 = 'L'
; ('L' senza MUSIC / SOUND FX, 'K' con il solo giocatore 1), SETREC+0x65 (giocatore 2, 16 byte), SETREC+0x75 / 0x76 = o_mus / o_sfx. Quei byte contengono sempre le mappe in uso
; (kr_put): ns_save (netset.asm) non li azzera, cp_save ricarica il record che li contiene.
KMAP    equ 0xEDC4              ; tra la copia degli effetti (SFXRAM, audio.asm) e il gestore delle interruzioni (irq.asm)
KMAP2   equ KMAP+16
kr_i    equ KMAP+32             ; comando in corso di assegnazione (0-6; 7 = nessuno)
kr_p    equ KMAP+33             ; giocatore della mappa in uso: 0 / 16 (scostamento in KMAP)
kr_q    equ KMAP+34             ; giocatore che si sta ridefinendo (per il cursore)
o_mus   equ KMAP+35             ; MUSIC (1 = on): snd_init lo copia in s_on (audio.asm)
o_sfx   equ KMAP+36             ; SOUND FX (1 = on): sfx_play lo copia in x_on
        ASSERT KMAP >= SFXRAM+(A_SONG-A_SFX)
        ASSERT kr_q < ISRADR
KR_SET  equ SETREC+0x54
KR_SET2 equ SETREC+0x65

; all'avvio (cp_load, con il record impostazioni gia' letto se c'e'): mappe salvate o quelle predefinite
kr_boot:
        ld hl,kr_def
        ld de,KMAP
        ld bc,32
        ldir
        ld hl,0x0101            ; musica ed effetti accesi
        ld (o_mus),hl
        ld a,(v_sfound)
        or a
        jr z,kb_p
        ld a,(SETREC+0x64)
        cp 'M'
        jr nz,kb_l
        ld hl,(SETREC+0x75)
        ld (o_mus),hl
        ld a,'L'
kb_l:   cp 'L'
        jr nz,kb_k
        call kr_get
        jr kb_p
kb_k:   cp 'K'                  ; record con il solo giocatore 1
        jr nz,kb_p
        ld hl,KR_SET
        ld de,KMAP
        ld bc,16
        ldir
kb_p:   xor a                   ; al ritorno fxa (editor.asm) rimappa pc_bk xor SCCMAP: qui l'SCC
        ld (pc_bk),a
; KMAP / KMAP2 -> record impostazioni in RAM (con il segno 'L')
kr_put: ld hl,KMAP
        ld de,KR_SET
        ld bc,16
        ldir
        ld de,KR_SET2
        ld c,16
        ldir
        ld hl,(o_mus)
        ld (SETREC+0x75),hl
        ld a,'M'
        ld (SETREC+0x64),a
        ret
; record impostazioni in RAM -> KMAP / KMAP2
kr_get: ld hl,KR_SET
        ld de,KMAP
        ld bc,16
        ldir
        ld hl,KR_SET2
        ld c,16
        ldir
        ret

; la schermata (da mn_keys, dopo load_settings: v_sfound = 0 se la flash non ha ancora un record impostazioni)
kr_main:
        ld a,0x3D
        ld (pc_bk),a
        call kr_rec
        ld a,1                  ; al ritorno il menu si ridisegna tutto (menu2.asm)
        ld (mn_rd),a
        xor a
        ld (mn_dty),a           ; MUSIC / SOUND FX: salvati qui con i tasti
        call scr_new
        jp km_s
; record impostazioni da riscrivere (da menu.asm dopo load_settings; anche per MUSIC / SOUND FX, azione 6): se la flash non ne ha
; ancora uno se ne prepara uno nuovo, poi i tasti e le opzioni (kr_put)
kr_rec: ld a,(v_sfound)
        or a
        jr nz,kr_put
        ld hl,SETREC            ; nessun record: se ne prepara uno con i valori predefiniti della rete (come ns_load)
        ld de,SETREC+1
        ld bc,0x53
        ld (hl),0
        ldir
        ld hl,'N'+256*'S'
        ld (SETREC),hl
        ld hl,9100
        ld (SETREC+0x18),hl
        ld hl,(cp_done)
        ld (SETREC+0x52),hl
        jr kr_put               ; le mappe attuali restano nel record: ESC le rimette
km_s:   ld hl,kr_txt
        call kr_tx
        ld a,7
        ld (kr_i),a
        call kr_rows
        call fade_in
; scelta del giocatore: 1 / 2, ESC = fine
km_ch:  ld hl,kr_f1
        call kr_tx
        ld a,7
        ld (kr_i),a
        call kr_rows
        call kr_rel
kc_w:   call vwait
        ld a,7
        call readrow
        bit 2,a
        jr z,km_x
        xor a
        call readrow
        bit 1,a                 ; 1
        ld b,0
        jr z,kc_p
        bit 2,a                 ; 2
        ld b,16
        jr nz,kc_w
kc_p:   ld a,b
        ld (kr_p),a
        xor a
        ld (kr_i),a
        ld hl,kr_f2
        call kr_tx
km_l:   call kr_rows            ; il comando da assegnare: cursore nella colonna del giocatore
        call kr_rel             ; prima si lasciano tutti i tasti
km_w:   call vwait
        ld a,7
        call readrow
        bit 2,a                 ; ESC: annulla (le mappe tornano quelle del record)
        jr z,km_esc
        call kr_scan            ; D = riga, E = maschera del tasto premuto
        jr c,km_w
        call kr_dup             ; gia' usato (dall'altro giocatore o da un comando precedente): non vale
        jr z,km_w
        ld a,(kr_i)
        ld c,a
        ld b,0
        ld hl,kr_ord
        add hl,bc
        call kr_ent
        ld (hl),d
        inc hl
        ld (hl),e
        ld a,(kr_i)
        inc a
        ld (kr_i),a
        cp 7
        jr c,km_l
        call kr_rows            ; finito: niente cursore
        call kr_put
        ld hl,kr_f3
        call kr_tx
        ld b,60
km_p:   call vwait
        djnz km_p
        jp km_ch
km_esc: call kr_get
        jp km_ch
km_x:   call kr_rel
        xor a
        ld (pc_bk),a
        ld (pa_on),a
        ret

; HL -> numero di comando (bit di p_in) -> HL = la sua voce nella mappa del giocatore kr_p. Conserva BC, DE.
kr_ent: ld a,(kr_p)
        add a,(hl)
        add a,(hl)
        add a,KMAP & 0xFF
        ld l,a
        ld h,KMAP >> 8
        ret

; D, E = tasto -> Z se e' gia' di un comando dell'altro giocatore o di un comando precedente (kr_i) di questo
kr_dup: call kr_sw
        ld b,7
        call krd_c
        call kr_sw
        ret z
        ld a,(kr_i)
        or a
        jr z,krd_no
        ld b,a
krd_c:  ld hl,kr_ord            ; B comandi di kr_ord del giocatore kr_p
krd_l:  push hl
        call kr_ent
        ld a,(hl)
        cp d
        jr nz,krd_n
        inc hl
        ld a,(hl)
        cp e
krd_n:  pop hl
        ret z
        inc hl
        djnz krd_l
krd_no: or 1                    ; NZ
        ret
kr_sw:  push af                 ; l'altro giocatore (conserva i flag)
        ld a,(kr_p)
        xor 16
        ld (kr_p),a
        pop af
        ret

; aspetta che nessun tasto sia premuto
kr_rel: call vwait
        call kr_scan
        jr nc,kr_rel
        ret

; primo tasto premuto (righe 0-8) -> D = riga, E = maschera, CF = 0; CF = 1 nessuno
kr_scan:
        ld d,0
ksc_l:  ld a,d
        call readrow
        cpl
        or a
        jr nz,ksc_f
        inc d
        ld a,d
        cp 9
        jr c,ksc_l
        scf
        ret
ksc_f:  ld e,1
ksc_b:  ld c,a
        and e
        ret nz                  ; (AND azzera CF)
        ld a,c
        sla e
        jr ksc_b

; testi: x, y, colori (pa_on), stringa; 0xFF = fine
kr_tx:  ld a,(hl)
        inc a
        ret z
        ld e,(hl)
        ld d,0
        ld (GRPACX),de
        inc hl
        ld e,(hl)
        ld (GRPACY),de
        inc hl
        ld a,(hl)
        ld (pa_on),a
        inc hl
        call print_str
        inc hl
        jr kr_tx

; le 7 righe (y = 60 + 16 * riga): nome del comando, tasto del giocatore 1 (x = 104), tasto del giocatore 2 (x = 176)
kr_rows:
        ld a,(kr_p)
        ld (kr_q),a
        ld hl,kr_lbl
        ld bc,60                ; B = riga, C = y
kro_l:  push hl
        ld l,c
        ld h,0
        ld (GRPACY),hl
        ld a,(kr_i)
        cp b
        ld a,PA_ICE
        jr nz,kro_c
        ld a,PA_FIRE
kro_c:  ld (pa_on),a
        ld hl,32
        ld (GRPACX),hl
        pop hl
        call print_str          ; nome del comando
        inc hl
        push hl
        xor a
        ld de,96
        call kr_col
        ld a,16
        ld de,168
        call kr_col
        pop hl
        ld a,c
        add a,16
        ld c,a
        inc b
        ld a,b
        cp 7
        jr c,kro_l
        ld a,(kr_q)
        ld (kr_p),a
        ret

; A = giocatore (0 / 16), DE = x del cursore, B = riga: cursore (se e' il comando in corso di quel giocatore) e nome del tasto
kr_col: ld (kr_p),a
        ld (GRPACX),de
        ld d,' '
        ld a,(kr_i)
        cp b
        jr nz,kcl_c
        ld a,(kr_q)
        ld e,a
        ld a,(kr_p)
        cp e
        jr nz,kcl_c
        ld d,'>'
kcl_c:  ld a,PA_FIRE
        ld (pa_on),a
        ld a,d
        call print_char
        ld a,PA_CHROME
        ld (pa_on),a
        push bc
        ld c,b                  ; tasto: mappa[kr_ord[riga]] -> nome kr_nm + 6 * (riga della matrice * 8 + bit)
        ld b,0
        ld hl,kr_ord
        add hl,bc
        call kr_ent
        ld a,(hl)
        add a,a
        add a,a
        add a,a
        ld d,a
        inc hl
        ld a,(hl)
krn_b:  rrca
        jr c,krn_f
        inc d
        jr krn_b
krn_f:  ld l,d
        ld h,0
        ld e,l
        ld d,h
        add hl,hl
        add hl,de
        add hl,hl               ; * 6
        ld de,kr_nm
        add hl,de
        ld b,6
krn_p:  ld a,(hl)
        call print_char
        inc hl
        djnz krn_p
        pop bc
        ret

kr_ord: db 4,7,5,6,0,2,3        ; ordine delle domande: sinistra, destra, su, giu', salto, azione, sparo
kr_lbl: db "LEFT",0,"RIGHT",0,"UP",0,"DOWN",0,"JUMP",0,"ACTION",0,"FIRE",0
kr_def: db 8,0x01, 0,0, 4,0x08, 4,0x04, 8,0x10, 8,0x20, 8,0x40, 8,0x80   ; giocatore 1: SPAZIO, -, N, M, frecce
        db 5,0x80, 0,0, 5,0x20, 3,0x01, 2,0x40, 5,0x10, 5,0x01, 3,0x02   ; giocatore 2: Z, -, X, C, A W S D
kr_txt: db 76,16,PA_FIRE,"REDEFINE KEYS",0
        db 112,40,PA_FIRE,"1UP",0
        db 184,40,PA_FIRE,"2UP",0
        db 0xFF
kr_f1:  db 28,180,PA_ICE,"PRESS 1 OR 2  ESC = EXIT ",0
        db 0xFF
kr_f2:  db 28,180,PA_ICE,"PRESS A KEY  ESC = CANCEL",0
        db 0xFF
kr_f3:  db 28,180,PA_FIRE,"        KEYS SET!        ",0
        db 0xFF
; nomi dei tasti della matrice (riga * 8 + bit), 6 caratteri
kr_nm:
        db 48,32,32,32,32,32   ; '0'
        db 49,32,32,32,32,32   ; '1'
        db 50,32,32,32,32,32   ; '2'
        db 51,32,32,32,32,32   ; '3'
        db 52,32,32,32,32,32   ; '4'
        db 53,32,32,32,32,32   ; '5'
        db 54,32,32,32,32,32   ; '6'
        db 55,32,32,32,32,32   ; '7'
        db 56,32,32,32,32,32   ; '8'
        db 57,32,32,32,32,32   ; '9'
        db 45,32,32,32,32,32   ; '-'
        db 61,32,32,32,32,32   ; '='
        db 92,32,32,32,32,32   ; '\\'
        db 91,32,32,32,32,32   ; '['
        db 93,32,32,32,32,32   ; ']'
        db 59,32,32,32,32,32   ; ';'
        db 39,32,32,32,32,32   ; "'"
        db 96,32,32,32,32,32   ; '`'
        db 44,32,32,32,32,32   ; ','
        db 46,32,32,32,32,32   ; '.'
        db 47,32,32,32,32,32   ; '/'
        db 68,69,65,68,32,32   ; 'DEAD'
        db 65,32,32,32,32,32   ; 'A'
        db 66,32,32,32,32,32   ; 'B'
        db 67,32,32,32,32,32   ; 'C'
        db 68,32,32,32,32,32   ; 'D'
        db 69,32,32,32,32,32   ; 'E'
        db 70,32,32,32,32,32   ; 'F'
        db 71,32,32,32,32,32   ; 'G'
        db 72,32,32,32,32,32   ; 'H'
        db 73,32,32,32,32,32   ; 'I'
        db 74,32,32,32,32,32   ; 'J'
        db 75,32,32,32,32,32   ; 'K'
        db 76,32,32,32,32,32   ; 'L'
        db 77,32,32,32,32,32   ; 'M'
        db 78,32,32,32,32,32   ; 'N'
        db 79,32,32,32,32,32   ; 'O'
        db 80,32,32,32,32,32   ; 'P'
        db 81,32,32,32,32,32   ; 'Q'
        db 82,32,32,32,32,32   ; 'R'
        db 83,32,32,32,32,32   ; 'S'
        db 84,32,32,32,32,32   ; 'T'
        db 85,32,32,32,32,32   ; 'U'
        db 86,32,32,32,32,32   ; 'V'
        db 87,32,32,32,32,32   ; 'W'
        db 88,32,32,32,32,32   ; 'X'
        db 89,32,32,32,32,32   ; 'Y'
        db 90,32,32,32,32,32   ; 'Z'
        db 83,72,73,70,84,32   ; 'SHIFT'
        db 67,84,82,76,32,32   ; 'CTRL'
        db 71,82,65,80,72,32   ; 'GRAPH'
        db 67,65,80,83,32,32   ; 'CAPS'
        db 67,79,68,69,32,32   ; 'CODE'
        db 70,49,32,32,32,32   ; 'F1'
        db 70,50,32,32,32,32   ; 'F2'
        db 70,51,32,32,32,32   ; 'F3'
        db 70,52,32,32,32,32   ; 'F4'
        db 70,53,32,32,32,32   ; 'F5'
        db 69,83,67,32,32,32   ; 'ESC'
        db 84,65,66,32,32,32   ; 'TAB'
        db 83,84,79,80,32,32   ; 'STOP'
        db 66,83,32,32,32,32   ; 'BS'
        db 83,69,76,69,67,84   ; 'SELECT'
        db 82,69,84,85,82,78   ; 'RETURN'
        db 83,80,65,67,69,32   ; 'SPACE'
        db 72,79,77,69,32,32   ; 'HOME'
        db 73,78,83,32,32,32   ; 'INS'
        db 68,69,76,32,32,32   ; 'DEL'
        db 76,69,70,84,32,32   ; 'LEFT'
        db 85,80,32,32,32,32   ; 'UP'
        db 68,79,87,78,32,32   ; 'DOWN'
        db 82,73,71,72,84,32   ; 'RIGHT'
