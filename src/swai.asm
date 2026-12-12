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


; ---- storia (ALLINEAMENTO 1.2 / 5.2): testi in storytext.inc (segmento 2, mappato in 8000 con BANKW = 2; pc_bk = 0x3D fa tornare
; print_char a quel segmento). Ingresso da pagina 1 (swspr.asm: story), A = 0 cartello del capitolo (con l'introduzione al primo
; livello), A = 1 finale dopo l'ultimo livello (solo a boss sconfitto).
story_i:
        ld c,a
        ld a,2
        ld (BANKW),a
        ld a,0x3D
        ld (pc_bk),a
        ld a,c
        call st_body
        xor a
        ld (pc_bk),a
        ld a,SCCMAP
        ld (BANKW),a
        ret

st_body:
        or a
        jr nz,stb_f
        ld a,(cp_sel)
        or a
        jr nz,stb_b
        call st_clr
        ld hl,st_intro
        ld d,30
        call st_ls
        ld b,0
        call st_wait
stb_b:  call st_clr
        ld a,(cp_sel)
        cp 9                    ; fino a 9 capitoli: oltre il quarto sono livelli bonus (testo generico)
        jr c,stb_c
        ld a,8
stb_c:
        add a,a
        ld e,a
        ld d,0
        ld hl,st_ch
        add hl,de
        ld a,(hl)
        inc hl
        ld h,(hl)
        ld l,a
        ld d,60
        call st_ls
        ld b,150
        jp st_wait
stb_f:  ld a,(p_win)
        or a
        ret z
        ld a,(cp_sel)
        cp 3
        ret nz
        call st_clr
        ld a,(rl_mask)
        and 0xF0
        cp 0xF0
        ld hl,st_fin_f
        jr z,stf_g
        ld hl,st_fin_s
stf_g:  ld d,24
        call st_ls
        ld a,d
        add a,8
        ld hl,st_rel
        call o_msg
        ld a,(rl_mask)
        call st_pc
        ld hl,st_pag
        call print_str
        ld a,(rl_mask)
        rrca
        rrca
        rrca
        rrca
        call st_pc
        ld hl,st_of
        call print_str
        ld c,4
stf_w:  ld b,0
        call st_wait
        ret c
        dec c
        jr nz,stf_w
        ret

st_clr: call hide_cursor
        call scr_new            ; dissolvenza (fade.asm)
        call fade_in            ; la pagina vuota torna visibile: poi il testo si scrive un carattere alla volta (o_type)
        xor a
        ld (ty_skip),a
        ld a,15
        ld (FORCLR),a
        ld a,1
        ld (BAKCLR),a
        ret

; HL = righe consecutive (blocco chiuso da uno 0 in piu'), D = y della prima -> D = y della riga successiva all'ultima
st_ls:  ld a,(hl)
        or a
        ret z
        push de
        ld a,d
        call o_type             ; a macchina da scrivere (editor.asm)
        pop de
        inc hl
        ld a,d
        add a,12
        ld d,a
        jr st_ls

; stampa il numero di bit alti nel nibble basso di A
st_pc:  ld b,0
        ld c,4
stp_l:  rrca
        jr nc,stp_n
        inc b
stp_n:  dec c
        jr nz,stp_l
        ld a,b
        add a,'0'
        jp print_char

; attende B fotogrammi (0 = 256) o un tasto (SPAZIO / INVIO / ESC): CF = 1 se premuto. In rete solo il tempo. Prima ignora i tasti ancora
; premuti dalla schermata precedente (15 fotogrammi).
st_wait:
        push bc
        ld b,15
stw_s:  ei
        halt
        djnz stw_s
        ld a,8
        ld hl,v_prev8
        call edge
        ld a,7
        ld hl,v_prev7
        call edge
        pop bc
stw_l:  ei
        halt
        ld a,(o_net)
        or a
        jr nz,stw_n
        push bc
        ld a,8
        ld hl,v_prev8
        call edge
        and 1
        jr nz,stw_k
        ld a,7
        ld hl,v_prev7
        call edge
        and 0x84
stw_k:  pop bc
        jr z,stw_n
        scf
        ret
stw_n:  djnz stw_l
        or a
        ret

; ---- campagna a sblocco (campaign.asm, cp_play): il livello cp_sel si gioca solo se il precedente e' superato (bit in cp_done, che
; resta nella flash). CF = 1 se bloccato (dopo un avviso di 70 fotogrammi). Vale per i 4 livelli fissi (cp_done basta un byte).
cp_gate_i:
        ld a,(cp_sel)
        or a
        ret z
        ld b,a
        ld a,(cp_done)
cg_r:   rrca
        djnz cg_r
        ccf
        ret nc
        ld hl,8
        ld (GRPACX),hl
        ld hl,160
        ld (GRPACY),hl
        ld hl,s_cplk
        call print_str
        ld b,70
cg_w:   push bc
        call vwait
        pop bc
        djnz cg_w
        scf
        ret
s_cplk: db "LOCKED: CLEAR PREV.",0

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
