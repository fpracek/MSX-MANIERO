cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
set f [open $R/flatr.txt w]
after time 25 { tap 8 0x40 }
after time 27 { tap 7 0x80 }
after time 30 {
  set t [rd [expr {0xC000+11*128+5}]]
  puts $f "floor tile $t"
  for {set c 90} {$c < 110} {incr c} { wr [expr {0xC000+8*128+$c}] $t; wr [expr {0xC000+11*128+$c}] $t }
  for {set c 6} {$c < 128} {incr c} { wr [expr {0xC000+11*128+$c}] $t }
}
after time 32 { tap 5 0x02 }
after time 38 { screenshot "$R/flatr_0.png" }
after time 39 { wr16 0xC8A0 1500; wr16 0xC8A5 150 }
after time 52 { screenshot "$R/flatr_1.png"; puts $f "x=[rd 0xC720]+[rd 0xC721]*256 y=[rd 0xC725]+[rd 0xC726]*256 camy=[rd 0xC6DA] cam=[rd 0xC8C0]+[rd 0xC8C1]*256 m=[rd [expr {0xC000+8*128+95}]] big=[rd [expr {0xD800+(16+8)*64+31}]] flat=[rd 0xC8FF] tall=[rd 0xC74F]"; close $f; exit }
