; swai.asm - segmento 3: ingressi per le routine dei nemici che vivono nel segmento 14 (swprops.asm, ai.asm) e ept_prune
; (spostata qui da props.asm per liberare la pagina 1).

; editor delle proprieta' (swprops.asm, segmento 14): print_char non deve rimappare l'SCC ma restare nel segmento 14
do_eprops_i:
        ld a,0x31
        ld (pc_bk),a
        ld hl,ep_ui
        call b14c
        xor a
        ld (pc_bk),a
        ret

; IA estese (ai.asm), chiamate da gob_update con IX = entita', IY = sue proprieta', A = tipo di IA (>= 4). Esito in ai_r.
ai_i:
        push ix
        push iy
        ld hl,ai_s14
        call b14c
        pop iy
        pop ix
        ret

ept_prune_i:
        IFDEF DBGIN
        ret                     ; build diagnostica: niente potatura (serve spazio per dbg_in)
        ELSE
        ld hl,epp_s14           ; il corpo sta nel segmento 15 (ai.asm)
        jp b14c
        ENDIF

; ---- dissolvenze (ALLINEAMENTO 5.4): la palette si scrive dalla ROM (palette) scalata di A/8, A = 0 (nero) .. 8 (normale)
pal_i:  ld (pal_lv),a            ; luminosita' attuale per le dissolvenze delle schermate (fade.asm)
        ld c,a
        ld a,i                  ; P/V = IFF2: gli interrupt si riabilitano solo se erano attivi
        push af
        di
        xor a
        ld e,16
        call wrreg
        di                      ; wrreg puo' riabilitare gli interrupt (vei): si riattivano qui sotto solo se lo erano all'ingresso
        pop af
        push af
        jp po,pl_n
        ei                      ; il calcolo (~9000 T) gira con gli interrupt attivi: la ISR non usa R#16 ne' la porta 0x9A,
                                ; quindi puo' inserirsi fra i dati della palette. Con DI le interruzioni di linea (riga 8,
                                ; cucitura dell'anello, HUD) arrivavano fino a ~50 righe in ritardo: all'avvio del livello,
                                ; durante la dissolvenza, comparivano le righe fuori dall'anello (fasce HUD, grafica sotto 212)
pl_n:   ld hl,palette
        ld b,16
pl_c:   push bc
        ld a,(hl)               ; rosso (bit 6-4) e blu (bit 2-0)
        inc hl
        ld e,(hl)               ; verde
        inc hl
        push hl
        push af
        ld a,e
        and 7
        call pl_sc
        ld e,a                  ; E = verde scalato
        pop af
        push af
        and 7
        call pl_sc
        ld l,a                  ; L = blu scalato
        pop af
        rrca
        rrca
        rrca
        rrca
        and 7
        call pl_sc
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
        djnz pl_c
        pop af
        ret po
        ei
        ret

; A = componente 0..7, C = luminosita' 0..8 -> A = (A * C + 4) / 8
pl_sc:  ld d,a
        ld b,c
        ld a,4
        inc b
        jr pl_s2
pl_s1:  add a,d
pl_s2:  djnz pl_s1
        rrca
        rrca
        rrca
        and 0x1F
        ret

; dissolvenza in entrata (8 passi da 2 fotogrammi), all'avvio della prova
p_fd    equ FBUF+0xB4           ; 0 = nessuna dissolvenza in entrata; 1.. = fotogramma (la luminosita' sale dopo 28 fotogrammi neri)
pal_st_i:
        ld hl,p_fd
        ld a,(hl)
        or a
        ret z
        inc a
        ld (hl),a
        sub 28                  ; fotogrammi neri prima della dissolvenza: i primi fotogrammi di gioco (HUD, split, riempimenti) non devono vedersi
        jr nc,ps_p
        xor a
ps_p:   srl a
        cp 8
        jr c,ps_s
        ld (hl),0               ; fine della dissolvenza
        ld a,8
ps_s:   ld hl,pal_lv
        cp (hl)
        ret z                   ; luminosita' invariata (fotogrammi neri, secondo fotogramma di ogni passo): palette gia' scritta
        jp pal_i


; vittoria: 50 fotogrammi di jingle, gli ultimi 16 con dissolvenza in uscita; poi palette di nuovo normale (da play_end)
fade_out_i:
        ld a,(p_win)
        or a
        ret z
        call ring_on            ; 192 righe (+ scroll a zero): l'ISR e' gia' ferma, senza lo split le due fasce dell'HUD (righe 196-211) si vedrebbero in fondo
        ld b,50
fo_l:   push bc
        ld a,b
        srl a
        cp 9
        jr c,fo_f
        ld a,8
fo_f:   call pal_i
        call vwait
        call snd_tick
        pop bc
        djnz fo_l
        ret                     ; palette nera e 192 righe fino a fade_end_i (play_end: prima ridisegna la pagina, senza che si veda)

; da play_end, a pagina pulita: 212 righe; dopo la vittoria la palette resta nera fino alla schermata seguente
fade_end_i:
        call vdp_wait
        ld e,2                  ; R#2: pagina 0 visibile
        ld a,0x1F
        call wrreg
        ld a,(p_win)
        or a
        ret z
        ld hl,p_clear           ; palette ancora nera: la pagina si pulisce prima di mostrarla (niente mappa scorsa nei fotogrammi prima del riepilogo)
        call vdp_cmd
        call ring_off           ; di nuovo 212 righe, scroll a zero
        call vdp_wait           ; la pulizia deve finire prima di mostrare la pagina
        ld a,1                  ; palette ancora nera: la dissolvenza in entrata la fa la schermata che segue (riepilogo, editor)
        ld (fd_pend),a          ; leggendo i tasti (fade.asm, fd_tk)
        ret
