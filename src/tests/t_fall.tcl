cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
set log [open "$R/fall_result.txt" w]
proc rd {a} { return [debug read memory $a] }
proc wr {a v} { debug write memory $a $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc L {s} { global log; puts $log $s; flush $log }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
proc ents {} { set s ""; for {set i 0} {$i < 8} {incr i} { set b [expr {0xCA00+$i*8}]; if {[rd $b]} { append s "e$i x=[rd16 [expr {$b+1}]] y=[rd [expr {$b+3}]] | " } }; return $s }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 42.5 { tap 8 0x01 0.05 }
after time 44 { tap 8 0x01 0.05 }
# porta la finestra in alto
foreach t {50 51 52 53 54} { after time $t { wr16 0xC8A5 4; wr16 0xC8A8 0; wr16 0xC8A0 288; L "cr=[rd 0xC7AE] y=[rd16 0xC8A5]" } }
proc sw0 {} { set s ""; for {set v 0} {$v < 3} {incr v} { set o [expr {$v*17}]; append s "v$v ok=[rd [expr {0xCD50+$o}]] y=[rd [expr {0xCDBC+$o}]] " }; return $s }
for {set t 50.0} {$t < 55} {set t [expr {$t+0.1}]} { after time $t [list apply {{t} { L "t=$t cr=[rd 0xC7AE] e0y=[rd 0xCA03] e0on=[rd 0xCA00] [sw0]" }} $t] }
after time 56 { close $log; exit }
