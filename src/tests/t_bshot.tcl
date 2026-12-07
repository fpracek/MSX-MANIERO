# boss (colonnello): livello 4 della campagna, marcatore -> bs_*, sprite 32x32, colpi, sconfitta = vittoria
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/bshot_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
proc bs {} { return "on=[rd 0xCE40] x=[rd16 0xCE41] y=[rd16 0xCE43] hp=[rd 0xCE45] dir=[rd 0xCE46] inv=[rd 0xCE47] yw=[rd16 0xCE4D]" }
after time 24 { tap 7 0x80 }
after time 28 { wr 0xCCB2 7; tap 8 0x40 0.1 }
after time 29 { tap 8 0x40 0.1 }
after time 30 { tap 8 0x40 0.1 }
after time 40 { tap 7 0x80 }
after time 41 noen
proc place {yw} { wr16 0xCE43 [expr {20*16+$yw}]; wr16 0xCE48 116; wr16 0xCE4A 116; wr16 0xCE41 116 }
after time 55 {
  L "sel=[rd 0xCCB1] tall=[rd 0xC7AF] cr=[rd 0xC7AE] [bs]"
  wr 0xC7C8 3
  place 128
  wr16 0xC8A0 36
}

proc sh {} { return "on=[rd 0xCE58] x=[rd16 0xCE59] y=[rd16 0xCE5B] d=[rd 0xCE5D] t=[rd 0xCE5E] tm=[rd 0xCE4C] hp=[rd 0xCE45] bdir=[rd 0xCE46] swo17=[rd 0xCD44],[rd16 0xCD45],[rd 0xCD47] hx=[rd16 0xC8A0] hy=[rd16 0xC8A5] dead=[rd 0xC8B1] die=[rd 0xE3C8]" }
after time 55.5 { wr 0xCE45 5; wr 0xCE46 0; wr16 0xC8A0 40; wr16 0xC8A5 128 }
for {set t 56} {$t < 70} {set t [expr {$t+0.25}]} { after time $t [list apply {{t} { L "t=$t [sh]" }} $t] }
after time 57.5 { screenshot "$R/bshot1.png" }
after time 58.5 { screenshot "$R/bshot2.png" }
after time 71 { close $log; exit }
