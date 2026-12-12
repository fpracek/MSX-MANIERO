cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
proc rd {a} { return [debug read memory $a] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
set f [open "$R/enfall_result.txt" w]
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 42.5 { tap 8 0x01 0.05 }
after time 44 { tap 8 0x01 0.05 }
after time 50 { keymatrixdown 8 0x80 }
for {set t 50} {$t < 62} {set t [expr {$t+1.3}]} { after time $t { tap 8 0x01 0.3 } }
after time 66 { keymatrixup 8 0x80; keymatrixdown 8 0x40 }
after time 84 { keymatrixup 8 0x40 }
proc ens {} {
  set s ""
  for {set i 0} {$i < 8} {incr i} {
    set a [expr {0xCA00 + 8*$i}]
    if {[rd $a] != 0} { append s " e$i:t=[rd $a] x=[rd16 [expr {$a+1}]] y=[rd [expr {$a+3}]]" }
  }
  return $s
}
for {set t 52} {$t < 86} {set t [expr {$t+0.5}]} { after time $t [list apply {{t} { global f; puts $f "t=$t hero=([rd16 0xC8A0],[rd16 0xC8A5]) cr=[rd 0xC7AE][ens]"; flush $f }} $t] }
after time 87 { close $f; exit }
