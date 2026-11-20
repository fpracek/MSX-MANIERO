# sale la scala a destra con input vero: la finestra deve scorrere verso l'alto
cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/climb14_result.txt" w]
set act 0
set cnt 0
proc rd16 {a} { return [expr {[debug read memory $a]+256*[debug read memory [expr {$a+1}]]}] }
proc fl {} { set ::act 1; set ::cnt 0; puts $::log "FILL start cam=[rd16 0xC7F9] pcam=[rd16 0xC8A0]" }
proc bl {} { if {$::act} { incr ::cnt; if {$::cnt <= 6 || $::cnt % 30 == 0} { puts $::log "  blit #$::cnt A=[reg A] bc_r=[debug read memory 0xC8DC] x=[rd16 0xC8D1] w0=[rd16 0xC8D3] w1=[rd16 0xC8D5] pg=[debug read memory 0xC8DD]" } } }
proc rs {} { if {$::act} { puts $::log " ring_strip DE=[format %04X [reg DE]] HL=[format %04X [reg HL]] r0=[debug read memory 0xCCCE] r1=[debug read memory 0xCCCF]" } }
debug set_bp 0xA046 {} fl
debug set_bp 0x4E50 {} bl
debug set_bp 0x5389 {} rs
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
after time 70 { screenshot E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests/c9.png }
after time 74 { keymatrixup 8 0x20 }
after time 70 { screenshot "$R/climb_a.png" }
after time 78 { screenshot "$R/climb_b.png" }
after time 80 { close $log; exit }
