cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
set f [open $R/blue2.txt w]
after time 25 { keymatrixdown 8 0x40; after time 0.25 {keymatrixup 8 0x40} }
after time 27 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 30 { for {set c 0} {$c < 128} {incr c 3} { debug write memory [expr {0xC000+3*128+$c}] 1 } }
after time 32 { keymatrixdown 5 0x02; after time 0.25 {keymatrixup 5 0x02} }
after time 38 { wr16 0xC8A5 20; wr16 0xC8A0 100 }
for {set k 0} {$k < 14} {incr k} { after time [expr {38.05 + $k*0.07}] [list apply {{k} { global R f; puts $f "k=$k camy=[expr {[rd 0xC6DA]+256*[rd 0xC6DB]}] y=[expr {[rd 0xC8A5]+256*[rd 0xC8A6]}]"; screenshot "$R/b2_$k.png" }} $k] }
after time 40 { close $f; exit }
