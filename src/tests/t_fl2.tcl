cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc wr16 {a v} { debug write memory $a [expr {$v & 255}]; debug write memory [expr {$a+1}] [expr {($v >> 8) & 255}] }
after time 20 { debug write memory 0xC760 0 }
after time 24 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 40 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
for {set i 0} {$i < 100} {incr i} {
  after time [expr {50 + $i*0.06}] [list wr16 0xC8A5 [expr {420 - ($i%45)*9}]]
  after time [expr {50.05 + $i*0.06}] [list screenshot "$R/fl_$i.png"]
}
after time 70 { exit }
