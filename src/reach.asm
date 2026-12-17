; reach.asm - ingressi in pagina 1 dell'avviso "monete irraggiungibili" (il codice sta nel segmento 32: swreach.asm) e i suoi messaggi
; (i messaggi restano qui: vengono mostrati dopo il ritorno, con il segmento 32 gia' smappato)
do_check: ld a,1
rc_run:  ld c,a
         ld hl,rc_run_x
         jp fx32
seg3_tr: ld e,a                 ; A viene passato alla routine
         ld a,3
         ld (0xB000),a
         ld a,e
         call sw_jbc
         ld a,HEROSEG
         ld (0xB000),a
         ret
m_rcn:    db "  Unreachable coins: ",0
m_rcexit: db "  Exit unreachable!",0
m_rcok:   db "  All items reachable",0
