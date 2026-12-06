; summary.asm - riepilogo di fine livello (ALLINEAMENTO 8.5). Incluso da bullets.asm (segmento 14, finestra 8000).
; Dopo la vittoria in campagna, prima del risultato / classifica: monete, nemici, forzieri, moneta bonus, pagina del diario, reliquiario,
; vite perse. PERFECT (moneta bonus presa e nessuna vita persa) = +1000 punti. Si chiude con SPAZIO / INVIO / ESC.
; Contatori: ch_n (forzieri aperti) e lv_f (bit 0 pagina, bit 1 reliquiario di questo livello) si azzerano in bm_init.

sum_main:
        ld a,0x31               ; print_char deve rimappare il segmento 14 (questo codice), non l'SCC: pc_bk = SCCMAP ^ 14
        ld (pc_bk),a
        call sum_body
        xor a
        ld (pc_bk),a
        ret
sum_body:
        call hide_cursor
        ld hl,p_clear
        call vdp_cmd
        ld a,15
        ld (FORCLR),a
        ld a,1
        ld (BAKCLR),a
        ld a,6
        ld hl,sm_t
        call o_msg
        ld a,24
        ld hl,sm_c
        call o_msg
        ld a,(p_coins)
        call print_num3
        ld a,34
        ld hl,sm_k
        call o_msg
        ld a,(p_kills)
        call print_num3
        ld a,44
        ld hl,sm_h
        call o_msg
        ld a,(ch_n)
        call print_num3
        ld a,54
        ld hl,sm_b
        call o_msg
        ld a,(bm_st)
        xor 2
        sub 1
        sbc a,a
        or a
        call sm_yn
        ld a,64
        ld hl,sm_p
        call o_msg
        ld a,(lv_f)
        and 1
        call sm_yn
        ld a,74
        ld hl,sm_r
        call o_msg
        ld a,(lv_f)
        and 2
        call sm_yn
        ld a,84
        ld hl,sm_l
        call o_msg
        ld a,(r_dt)
        call print_num3
        ld a,(bm_st)
        cp 2
        jr nz,sm_w
        ld a,(r_dt)
        or a
        jr nz,sm_w
        ld a,102
        ld hl,sm_f
        call o_msg
        ld de,0x1000
        call hud_add
        ld a,SFX_PERF+1
        ld (bl_snd),a
sm_w:   ld a,120
        ld hl,sm_e
        call o_msg
sm_wk:  ei
        halt
        ld a,8
        ld hl,v_prev8
        call edge
        and 1
        ret nz
        ld a,7
        ld hl,v_prev7
        call edge
        and 0x84
        jr z,sm_wk
        ret

; NZ = SI, Z = NO
sm_yn:  ld hl,sm_si
        jr nz,sm_p2
        ld hl,sm_no
sm_p2:  jp print_str

sm_t:   db "LEVEL SUMMARY",0
sm_c:   db "COINS       ",0
sm_k:   db "ENEMIES     ",0
sm_h:   db "CHESTS      ",0
sm_b:   db "BONUS COIN  ",0
sm_p:   db "DIARY PAGE  ",0
sm_r:   db "RELIC       ",0
sm_l:   db "LIVES LOST  ",0
sm_f:   db "PERFECT!  +1000",0
sm_e:   db "SPACE = CONTINUE",0
sm_si:  db "YES",0
sm_no:  db "NO",0
