# sale la scala a destra con input vero: la finestra deve scorrere verso l'alto
cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/climb16_result.txt" w]
proc ev {n} { puts $::log "EV $n frame=[machine_info VDP_frame_count] nrd=[rd 0xC7B9] cr=[rd 0xC7AE] ncr=[rd 0xC7B2]"; flush $::log }
debug set_bp 0xAB33 {} {ev SHIFT}
debug set_bp 0xAC82 {} {ev WO_D}
debug set_bp 0xA046 {} {ev FILL}
debug set_bp 0xACA0 {} {ev NOREDRAW}
proc st {tag} { puts $::log "$tag: x=[rd16 0xC8A0] y=[rd16 0xC8A5] cr=[rd 0xC7AE] climb=[rd 0xC8BA] dead=[rd 0xC8B1] ymin=[rd16 0xC7B5] ncr=[rd 0xC7B2] irq=[rd 0xC7F3] st=[rd 0xC7F0]"; flush $::log }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 51 {
  # scala piu' a destra con la base al piano di partenza: x di una colonna con T_LADDER nella riga 9 (y=144)
  set best -1
  for {set c 0} {$c < 64} {incr c} { if {[rd [expr {0xC000 + 9*128 + $c}]] == 23} { set best $c } }
  puts $::log "ladder col $best"
  debug write memory 0xC8A0 [expr {460 & 255}]; debug write memory 0xC8A1 [expr {460 >> 8}]
}
after time 52 { keymatrixdown 8 0x80 }
after time 54 { keymatrixup 8 0x80 }
for {set t 54} {$t < 80} {incr t 1} { after time $t [list st t$t] }
after time 55 { keymatrixdown 8 0x20 }

after time 60.10 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/sq09.png }
after time 60.60 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/sq10.png }
after time 61.10 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/sq11.png }
after time 55.90 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h00.png }
after time 55.97 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h01.png }
after time 56.04 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h02.png }
after time 56.11 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h03.png }
after time 56.18 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h04.png }
after time 56.25 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h05.png }
after time 56.32 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h06.png }
after time 56.39 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h07.png }
after time 56.46 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h08.png }
after time 56.53 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h09.png }
after time 56.60 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h10.png }
after time 56.67 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h11.png }
after time 56.74 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h12.png }
after time 56.81 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h13.png }
after time 56.88 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h14.png }
after time 56.95 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h15.png }
after time 57.02 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h16.png }
after time 57.09 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h17.png }
after time 57.16 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h18.png }
after time 57.23 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h19.png }
after time 57.30 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h20.png }
after time 57.37 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h21.png }
after time 57.44 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h22.png }
after time 57.51 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/h23.png }
after time 74 { keymatrixup 8 0x20 }
after time 70 { screenshot "$R/climb_a.png" }
after time 78 { screenshot "$R/climb_b.png" }
after time 80 { close $log; exit }
