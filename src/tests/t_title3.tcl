cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor_test.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask {d 0.25}} { keymatrixdown $row $mask; after time $d [list keymatrixup $row $mask] }
proc rd {a} { return [debug read memory [expr {$a}]] }
proc str {a n} { set s ""; for {set i 0} {$i<$n} {incr i} { set c [rd [expr {$a+$i}]]; if {$c == 0} break; append s [format %c $c] }; return $s }
set log [open "$R/title_result3.txt" w]
after time 20 { tap 5 0x08 }                 ;# V: valida (build di sviluppo)
after time 22 { tap 5 0x04 }                 ;# U: pubblica -> chiede il nome
after time 24 { screenshot "$R/title_1.png" }
after time 25 { tap 2 0x40 }
after time 26 { tap 7 0x20 }                 ;# BS (cancella la a)
after time 26.6 { tap 2 0x40 }               ;# a
after time 27 { tap 2 0x80 }                 ;# b
after time 28 { tap 0 0x02 }                 ;# 1
after time 29.5 { puts $log "prima di ENTER: '[str 0xEB5E 17]'"; screenshot "$R/title_2.png" }
after time 30 { tap 7 0x80 }                 ;# ENTER
after time 33 { puts $log "REC titolo: '[str 0xD00D 16]'  intestazione: [format %02X%02X [rd 0xD005] [rd 0xD006]]  tres=[rd 0xEB6F] nent=[rd 0xD01D] next=[format %02X%02X [rd 0xD01E] [rd 0xD01F]]"; screenshot "$R/title_3.png"; close $log; exit }
