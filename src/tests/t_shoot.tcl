# sparo: campagna livello 1, M = spara; munizioni 3 -> 2, proiettile in volo (BUL), HUD, 5 monete = +1, 0 munizioni = niente sparo
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/shoot_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc st {} { return "ammo=[rd 0xE3B0] coin=[rd 0xE3B1] bul0=[rd 0xE3B8] x=[rd16 0xE3B9] y=[rd 0xE3BB] swo10=[rd 0xCD28] hero_x=[rd16 0xC8A0]" }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 43 {
  set ents ""; set pick -1
  for {set i 0} {$i<8} {incr i} { set b [expr {0xCA00+$i*8}]; if {[rd $b] != 0} { append ents "e$i:t=[rd $b] x=[rd16 [expr {$b+1}]] y=[rd [expr {$b+3}]] hp=[rd [expr {0xC690+$i*8+3}]]; "; if {$pick < 0 && [rd [expr {$b+3}]] > 100} { set pick $i } } }
  L "nemici: $ents pick=$pick"
  set ::pick $pick
  if {$pick >= 0} {
    set b [expr {0xCA00+$pick*8}]
    set ex [rd16 [expr {$b+1}]]; set ey [rd [expr {$b+3}]]
    set hx [expr {$ex-48}]; set face 0
    if {$hx < 16} { set hx [expr {$ex+48}]; set face 1 }          ;# nemico vicino al bordo sinistro: eroe a destra, rivolto a sinistra
    debug write memory 0xC8A0 [expr {$hx & 255}]; debug write memory 0xC8A1 [expr {($hx >> 8) & 255}]
    debug write memory 0xC8A5 $ey
    debug write memory 0xC8AD $face
    L "hero -> x=$hx y=$ey face=$face; sc=[rd 0xC7BF]"
  }
}
after time 44 { tap 4 0x04 0.2 }
after time 45 {
  set b [expr {0xCA00+$::pick*8}]
  L "dopo sparo: type=[rd $b] kills=[rd 0xC8E9] ammo=[rd 0xE3B0] bul=[rd 0xE3B8] score=[rd 0xC7BF]-[rd 0xC7C0]-[rd 0xC7C1] dead=[rd 0xC8B1]"
  screenshot "$R/shoot_kill.png"
}
after time 46 { close $log; exit }
