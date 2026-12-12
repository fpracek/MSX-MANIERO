# campagna a sblocco: il livello 2 e' bloccato finche' il livello 1 non e' superato (cp_done = 0xCCB2)
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/gate_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
after time 24 { tap 7 0x80 }
after time 30 { wr 0xCCB2 0; tap 8 0x40 0.1 }
after time 32 { screenshot "$R/gate0.png"; tap 7 0x80 }
after time 33 { screenshot "$R/gate1.png"; L "livello 2 senza progressi: sel=[rd 0xCCB1] done=[rd 0xCCB2]" }
after time 36 { L "dopo l'avviso: sel=[rd 0xCCB1]"; screenshot "$R/gate2.png"; wr 0xCCB2 1; tap 7 0x80 }
after time 42 { screenshot "$R/gate3.png"; L "con livello 1 superato: schermata (story?)" ; exit }
