# classifica: campagna livello 1 -> vittoria (teletrasporto al portale) -> schermata del risultato + invio al server (porta 9199,
# archivio separato) -> INVIO -> TAB: tabella del livello. Richiede: python levelserver.py 127.0.0.1 600 --port 9199 --store <dir>
carta E:/TEMP/Claude/SAMPRWORLD/repo/dist/unapinet.rom
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
set P_TWO 0xC760
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/score_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
set pair 0
debug set_bp 0xD000 {} { wr16 0xE218 9199; if {$::pair} { wr $::P_TWO 1 } }                         ;# a ogni ingresso nel modulo: porta del server di prova (copia RAM delle impostazioni)
after time 24 { tap 7 0x80 }                                          ;# INVIO: Play the campaign
after time 40 { tap 7 0x80 }                                          ;# INVIO: livello 1
after time 52 { L "in gioco: x=[rd16 0xC8A0] y=[rd16 0xC8A5] r_t=[rd16 0xE380] items=[rd 0xE382] morti=[rd 0xE383]" }
after time 53 { wr 0xE382 7; wr 0xC8B6 1; wr 0xC8BE 1 }               ;# vittoria forzata (p_win, p_exit) con 7 oggetti
after time 62 { L "vinto: win=[rd 0xC8B6] r_t=[rd16 0xE380] items=[rd 0xE382] morti=[rd 0xE383]"; screenshot "$R/sc1.png" }
after time 70 { screenshot "$R/sc2.png"; L "err=[rd 0xD5CE] net=[rd 0xD5D0] port=[rd16 0xE218] host=[rd 0xE21A] ip=[rd 0xE214].[rd 0xE215].[rd 0xE216].[rd 0xE217]" }
after time 71 { tap 7 0x80 }                                          ;# INVIO: esce dalla schermata del risultato
after time 74 { screenshot "$R/sc3.png"; tap 7 0x08 }                 ;# TAB: classifica del livello
after time 80 { screenshot "$R/sc4.png" }
after time 81 { tap 7 0x80 }
after time 84 { screenshot "$R/sc5.png"; set ::pair 1; tap 7 0x80 }                ;# di nuovo livello 1: stavolta si registra come coppia locale
after time 100 { L "partita 2: r_t=[rd16 0xE380]"; wr 0xC8B6 1; wr 0xC8BE 1 }
after time 112 { screenshot "$R/sc6.png" }
after time 113 { tap 7 0x80 }
after time 116 { tap 7 0x08 }
after time 122 { screenshot "$R/sc7.png"; close $log; exit }
