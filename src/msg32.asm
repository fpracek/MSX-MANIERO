; msg32.asm - avvisi usati di rado (segmento 32, finestra 8000; ingressi in pagina 1 con fx32, che al ritorno cambia A e i flag).

; ---- campagna a sblocco (campaign.asm, cp_play): il livello cp_sel si gioca solo se il precedente e' superato (bit in cp_done, che
; resta nella flash). C = 1 se bloccato (dopo un avviso di 70 fotogrammi), 0 se libero (fx32 non conserva i flag). Vale per i 4 livelli fissi (cp_done basta un byte).
cp_gate_x:
        ld a,HEROSEG
        ld (0xB000),a
        ld c,0
        ld a,(cp_sel)
        or a
        ret z
        ld b,a
        ld a,(cp_done)
cg_r:   rrca
        djnz cg_r
        ret c
        ld a,SM_BK              ; print_char deve rimappare questo segmento
        ld (pc_bk),a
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
        xor a
        ld (pc_bk),a
        ld c,1
        ret
s_cplk: db "LOCKED: CLEAR PREV.",0

; A = codice d'errore di rete -> HL = messaggio (chiamato da netui.asm: err_msg, con il codice in C)
err_msg_x:
        ld a,c
        ld hl,m_nounapi
        cp 1
        ret z
        ld hl,m_dns
        cp 2
        ret z
        ld hl,m_noopen
        cp 3
        ret z
        ld hl,m_notmo
        cp 4
        ret z
        ld hl,m_toobig
        cp 7
        ret z
        ld hl,m_badfmt
        cp 8
        ret z
        ld hl,m_srverr
        ret
