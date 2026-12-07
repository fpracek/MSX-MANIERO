# capitolo 5 della campagna (livello bonus, dopo il boss): cartello CHAPTER 5 e avvio del livello. I livelli si sbloccano in ordine: si forza cp_done.
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/chap5_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
after time 24 { tap 7 0x80 }
after time 40 { wr 0xCCB2 0x0F; foreach t {41 42 43 44} { after time [expr {$t-40}] { tap 8 0x40 } } }
after time 46 { L "sel=[rd 0xCCB1]"; tap 7 0x80 }
after time 49 { screenshot "$R/chap5_a.png" }
after time 58 { L "in gioco: sel=[rd 0xCCB1] x=[rd16 0xC8A0] y=[rd16 0xC8A5] tall=[rd 0xC7AF] flat=[rd 0xC8FF]"; screenshot "$R/chap5_b.png" }
after time 60 { close $log; exit }
