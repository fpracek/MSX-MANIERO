cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc wr16 {a v} { debug write memory $a [expr {$v & 255}]; debug write memory [expr {$a+1}] [expr {($v >> 8) & 255}] }
after time 20 { debug write memory 0xC760 0 }
after time 24 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 40 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
for {set k 0} {$k < 60} {incr k} {
  after time [expr {50 + $k*0.4}] [list apply {{k} { global R; if {$k % 6 == 3} { wr16 0xC8A5 [expr {20 + ($k/6)*40}] }; screenshot "$R/bb_$k.png" }} $k]
}
after time 76 { exit }
