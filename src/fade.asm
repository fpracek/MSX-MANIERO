; fade.asm - dissolvenze tra le schermate (menu, campagna, cartelli della storia, riepilogo, risultato, impostazioni, livelli del server,
; nome del livello). Segmento 15, finestra 8000 (incluso dopo summary.asm); ingressi in pagina 1 (editor.asm: scr_new, fade_out,
; fade_in, fd_tk) tramite fx15, che al ritorno rimette nella finestra 8000 quello che indica pc_bk (come print_char).
;   scr_new: dissolvenza in uscita della schermata attuale (8 passi da 2 fotogrammi), poi pagina pulita (al buio) e dissolvenza in
;            entrata "in attesa": la fa fd_tk a ogni lettura dei tasti della riga 7 (edge), cioe' quando la nuova schermata e' disegnata
;            e aspetta i tasti. Tutte le schermate che usano scr_new leggono la riga 7 con edge nel loro ciclo d'attesa.
;   fade_out: solo la dissolvenza in uscita (avvio della partita: poi la dissolvenza in entrata la fa il gioco, p_fd)
;   fade_in: dissolvenza in entrata subito (per le schermate che prima di aspettare i tasti usano la rete)
; La luminosita' attuale sta in pal_lv (la aggiorna anche pal_i del gioco, swai.asm).
pal_lv  equ 0xE3AE              ; luminosita' della palette: 0 nero .. 8 normale
fd_pend equ 0xE3AF              ; 0 = nessuna dissolvenza in entrata in attesa; 1.. = fotogrammi (un passo ogni 2)

fx_new: call fx_out
        ld a,1
        ld (fd_pend),a
        ld hl,p_clear
        jp vdp_cmd

fx_out: xor a
        ld (fd_pend),a
        ld a,(pal_lv)
        cp 9
        jr c,fxo_l
        ld a,8
fxo_l:  or a
        ret z
        dec a
        call fx_step
        jr fxo_l

fx_in:  xor a
        ld (fd_pend),a
        call vdp_wait           ; il disegno deve essere finito
        ld a,(pal_lv)
fxi_l:  cp 8
        ret nc
        inc a
        call fx_step
        jr fxi_l

fx_step:
        push af
        call fx_pal
        call vwait
        call vwait
        pop af
        ret

; un passo della dissolvenza in entrata in attesa (da fd_tk, una volta per fotogramma)
fx_tick:
        ld hl,fd_pend
        inc (hl)
        bit 0,(hl)
        ret nz                  ; un passo ogni 2 fotogrammi
        ld a,(pal_lv)
        inc a
        cp 8
        jr c,fx_pal
        ld (hl),0               ; fine
        ld a,8

; palette dalla ROM (palette, pagina 1) scalata di A/8 (come pal_i in swai.asm, che resta per il gioco)
fx_pal: ld (pal_lv),a
        ld c,a
        ld a,i                  ; P/V = IFF2: gli interrupt si riabilitano solo se erano attivi
        push af
        di
        xor a
        ld e,16
        call wrreg
        di
        ld hl,palette
        ld b,16
fxp_c:  push bc
        ld a,(hl)               ; rosso (bit 6-4) e blu (bit 2-0)
        inc hl
        ld e,(hl)               ; verde
        inc hl
        push hl
        push af
        ld a,e
        and 7
        call fx_sc
        ld e,a
        pop af
        push af
        and 7
        call fx_sc
        ld l,a
        pop af
        rrca
        rrca
        rrca
        rrca
        and 7
        call fx_sc
        add a,a
        add a,a
        add a,a
        add a,a
        or l
        out (0x9A),a
        ld a,e
        out (0x9A),a
        pop hl
        pop bc
        djnz fxp_c
        pop af
        ret po
        ei
        ret

; A = componente 0..7, C = luminosita' 0..8 -> A = (A * C + 4) / 8
fx_sc:  ld d,a
        ld b,c
        ld a,4
        inc b
        jr fxs_2
fxs_1:  add a,d
fxs_2:  djnz fxs_1
        rrca
        rrca
        rrca
        and 0x1F
        ret
