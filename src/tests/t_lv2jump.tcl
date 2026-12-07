cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
proc ens {} {
  set s ""
  for {set i 0} {$i < 8} {incr i} {
    set a [expr {0xCA00 + 8*$i}]
    if {[rd $a] != 0} { append s " e$i:t=[rd $a] x=[rd16 [expr {$a+1}]] y=[rd [expr {$a+3}]]" }
  }
  return $s
}
set f [open "$R/lv2jump_result.txt" w]
after time 24 { tap 7 0x80 }
after time 28 { wr 0xCCB2 7; tap 8 0x40 0.1 }
after time 40 { tap 7 0x80 }
for {set t 56} {$t < 64} {set t [expr {$t+0.1}]} { after time $t [list apply {{t} { global f; puts $f "t=$t sel=[rd 0xCCB1] hero=([rd16 0xC8A0],[rd16 0xC8A5]) vy=[rd16 0xC8A8] gnd=[rd 0xC8B3] cr=[rd 0xC7AE] dead=[rd 0xC8B1] vflag=[rd 0xC8B3][ens]"; flush $f }} $t] }
after time 55 { screenshot "$R/lv2_a.png" }
after time 73 { close $f; exit }
