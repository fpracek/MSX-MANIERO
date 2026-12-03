cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc wr16 {a v} { debug write memory $a [expr {$v & 255}]; debug write memory [expr {$a+1}] [expr {($v >> 8) & 255}] }
set f [open $R/bot4.txt w]
after time 20 { debug write memory 0xC760 0 }
after time 24 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 40 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
set ys {60 100 140 180 220 260 300 340 380 420 460}
set i 0
foreach y $ys {
  after time [expr {50 + $i*2.5}] [list wr16 0xC8A5 $y]
  after time [expr {52 + $i*2.5}] [list apply {{i} { global R f; puts $f "$i camy=[expr {[debug read memory 0xC6DA]+256*[debug read memory 0xC6DB]}] cr=[debug read memory 0xC7AE]"; flush $f; screenshot "$R/b4_$i.png" }} $i]
  incr i
}
after time 80 { close $f; exit }
