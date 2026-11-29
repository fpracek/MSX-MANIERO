# 2 giocatori: P1 sale la scala a destra mentre P2 resta in basso; screenshot ogni 2 fotogrammi + camera
cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {d 0.25}} { keymatrixdown $row $mask; after time $d [list keymatrixup $row $mask] }
set log [open "$R/c2_result.txt" w]
foreach t {21 22 23 24} { after time $t { tap 8 0x40 } }; after time 25 { tap 7 0x80 }; foreach t {27 28 29 30} { after time $t { tap 8 0x20 } } ; after time 31 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
proc wr16 {a v} { debug write memory $a [expr {$v & 255}]; debug write memory [expr {$a+1}] [expr {($v >> 8) & 255}] }
after time 51 { wr16 0xC720 480; wr16 0xC738 440; wr16 0xC8C0 300 }
after time 54 { keymatrixdown 8 0x20 }
set n 0
proc shot {} { global n R log; if {$n < 200} { screenshot "$R/c2_[format %03d $n].png"; puts $log "c2 $n camy=[rd16 0xC6DA] h0y=[rd16 0xC725] h1y=[rd16 0xC73D] h0x=[rd16 0xC720] h1x=[rd16 0xC738] cr=[rd 0xC7AE]"; flush $log; incr n; after time 0.034 shot } }
after time 54.2 { shot }
after time 70 { exit }
