# classifica senza partita: campagna -> TAB (vista), per isolare l'apertura della rete
carta E:/TEMP/Claude/SAMPRWORLD/repo/dist/unapinet.rom
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/score2_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x08 }
after time 50 { screenshot "$R/sv1.png"; L "err=[rd 0xD5CE] net=[rd 0xD5D0] port=[expr {[rd 0xE218]+256*[rd 0xE219]}]"; close $log; exit }
