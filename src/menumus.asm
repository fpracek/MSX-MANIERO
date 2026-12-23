; menumus.asm - musica della schermata iniziale (SCC). Segmento 36, finestra A000: non puo' stare in 8000, dove compaiono i registri
; dell'SCC. Si entra da menu2.asm (mm_go, mm_poll) e da marquee.asm (mq_mus) con C = segmento da rimettere nella finestra 8000 all'uscita.
; Dati in assets/menumus.bin (tools/gen_music.py). Variabili di audio.asm (0xCA60..): in partita snd_init le inizializza di nuovo.
;   mm_init: onde, brano dall'inizio    mm_tick: un fotogramma (muto se MUSIC e' OFF)    mm_off: volumi a zero
MUSSEG  equ 36

mm_init: push bc
        ld a,SCCMAP
        ld (BANKW),a
        xor a
        ld (SCCE),a
        ld hl,mm_waves
        ld de,SCCW
        ld bc,128
        ldir
        call mm_sil
        ld a,0x1F
        ld (SCCE),a
        ld hl,mm_song
        ld (s_row),hl
        ld hl,s_cb
        ld b,6
mmi_c:  ld (hl),0
        inc hl
        djnz mmi_c
        ld a,1
        ld (s_ft),a
        jp mm_ex
mm_off: push bc
        ld a,SCCMAP
        ld (BANKW),a
        call mm_sil
mm_ex:  pop bc
        ld a,c
        ld (BANKW),a
        ret
mm_sil: xor a
        ld hl,SCCV
        ld b,5
mms_l:  ld (hl),a
        inc hl
        djnz mms_l
        ret
mm_tick: push bc
        ld a,SCCMAP
        ld (BANKW),a
        ld a,(o_mus)
        or a
        jr nz,mmt_1
        call mm_sil
        jp mm_ex
mmt_1:  ld hl,s_ft              ; fotogrammi alla prossima riga
        dec (hl)
        jr nz,mmt_e
        ld a,(mm_tempo)
        ld (hl),a
        ld hl,(s_row)
        ld a,(hl)
        inc a                   ; 0xFF = fine: da capo
        jr nz,mmt_2
        ld hl,mm_song
mmt_2:  ld c,0
mmt_n:  ld a,(hl)               ; 3 note: 0 = silenzio, 0xFE = continua
        inc hl
        cp 0xFE
        jr z,mmt_x
        push hl
        ld e,a
        ld b,0
        ld hl,s_cb
        add hl,bc
        or a
        jr z,mmt_v
        ld hl,vol_tab
        add hl,bc
        ld a,(hl)
        ld hl,s_cb
        add hl,bc
mmt_v:  ld (hl),a
        inc hl
        inc hl
        inc hl
        ld (hl),b               ; eta' = 0
        ld a,e
        or a
        jr z,mmt_p
        ld l,e
        ld h,b
        add hl,hl
        ld de,mm_notes
        add hl,de
        ld e,(hl)
        inc hl
        ld d,(hl)
        ld hl,SCCF
        add hl,bc
        add hl,bc
        ld (hl),e
        inc hl
        ld (hl),d
mmt_p:  pop hl
mmt_x:  inc c
        ld a,c
        cp 3
        jr nz,mmt_n
        ld (s_row),hl
mmt_e:  ld a,(s_cb)             ; volumi: melodia e basso fissi, arpeggio che cala di 1 ogni 2 fotogrammi fino a 2
        ld (SCCV),a
        ld a,(s_cb+1)
        ld (SCCV+1),a
        ld a,(s_cb+2)
        or a
        jr z,mmt_a
        ld hl,s_age+2
        ld b,(hl)
        inc (hl)
        srl b
        sub b
        jr c,mmt_m
        cp 2
        jr nc,mmt_a
mmt_m:  ld a,2
        ld b,12                 ; eta' ferma
        ld (hl),b
mmt_a:  ld (SCCV+2),a
        jp mm_ex

MM_DAT: incbin "../assets/menumus.bin"
mm_tempo equ MM_DAT             ; fotogrammi per riga
mm_waves equ MM_DAT+1           ; 4 onde da 32 byte
mm_notes equ MM_DAT+129         ; periodi, 96 note x 2 byte
mm_song equ MM_DAT+321          ; righe da 3 byte, terminate da 0xFF
