cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory $a] }
set log [open "$R/left3_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 46 { noen }
after time 50 { debug write memory 0xC8C0 10 }
after time 52 { L "cam dopo 2s=[expr {[rd 0xC8C0]+256*[rd 0xC8C1]}]" }
after time 53 { debug write memory 0xC8C0 12 }
after time 55 { L "cam da 12 dopo 2s=[expr {[rd 0xC8C0]+256*[rd 0xC8C1]}]"; exit }
