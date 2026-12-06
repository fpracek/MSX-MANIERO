# classifica di un livello del SERVER con ticket: menu -> SERVER LEVELS -> 5a voce (livello piatto aggiunto al server di prova)
# -> vittoria forzata -> risultato certificato (porta 9199, archivio separato). Seconda partita con il tempo manomesso
# (r_t troppo basso): il server la respinge.
# Richiede: il server di prova avviato da prepare_score_srv.py (porta 9199);  openmsx ... -ext unapinet
carta E:/TEMP/Claude/SAMPRWORLD/repo/dist/unapinet.rom
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/score_srv_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc port {} { wr16 0xE218 9199 }
proc tk {} { return [format %08X [expr {[rd16 0xE3A0] + 65536*[rd16 0xE3A2]}]] }
debug set_bp 0xD000 {} { port; L "modulo act=[rd 0xE386] lvl=[rd16 0xE384] sid=[rd16 0xE3A4] tk=[tk]" }
foreach a {0xE403 0xE406} { debug set_bp $a {} { port } }
after time 24 { tap 8 0x40 }
after time 25 { tap 8 0x40 }
after time 26 { tap 7 0x80 }                                          ;# SERVER LEVELS
after time 38 { screenshot "$R/ss1.png" }
foreach t {39 40 41 42 43} { after time $t { tap 8 0x40 } }              ;# 5a voce
after time 45 { screenshot "$R/ss1b.png"; tap 7 0x80 }               ;# scarica e gioca
after time 58 { L "in gioco: foreign=[rd 0xC8F9] r_t=[rd16 0xE380] tk=[tk] sid=[rd16 0xE3A4]"; screenshot "$R/ss2.png" }
after time 60 { wr 0xE382 5; wr 0xC8B6 1; wr 0xC8BE 1 }              ;# vittoria forzata con 5 oggetti
after time 72 { screenshot "$R/ss3.png" }
after time 73 { tap 7 0x80 }                                          ;# INVIO: esce dal risultato (si torna al menu)
after time 75 { tap 7 0x80 }                                          ;# di nuovo SERVER LEVELS
foreach t {89 90 91 92} { after time $t { tap 8 0x40 } }              ;# 5a voce
after time 94 { tap 7 0x08 }                                          ;# TAB: classifica del livello selezionato (senza giocare)
after time 102 { screenshot "$R/ss4.png"; tap 7 0x80 }                ;# INVIO: torna all'elenco
after time 106 { tap 7 0x80 }                                         ;# gioca di nuovo
after time 120 { L "partita 2: r_t=[rd16 0xE380] tk=[tk]"; wr16 0xE380 200; wr 0xE382 9; wr 0xC8B6 1; wr 0xC8BE 1 }   ;# tempo manomesso
after time 132 { screenshot "$R/ss5.png"; close $log; exit }
