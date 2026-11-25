# confronta la vista mostrata con il master (righe di anello 0-191): righe larghe diverse = artefatti (sprite esclusi per larghezza)
cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
set log [open "$R/vramcmp.txt" w]
proc rdv {addr n} { return [debug read_block "physical VRAM" $addr $n] }
proc cmp {} {
    global log n
    set r2 [debug read "VDP regs" 2]
    set pg [expr {($r2 >> 5) & 3}]
    set v [rdv [expr {$pg*0x8000}] [expr {192*128}]]
    set m [rdv 0x18000 [expr {192*128}]]
    binary scan $v c* vb; binary scan $m c* mb
    set out {}
    for {set y 0} {$y < 192} {incr y} {
        set base [expr {$y*128}]; set cnt 0; set xmin 999; set xmax -1
        for {set x 0} {$x < 128} {incr x} {
            if {[lindex $vb [expr {$base+$x}]] != [lindex $mb [expr {$base+$x}]]} { incr cnt; if {$x < $xmin} {set xmin $x}; if {$x > $xmax} {set xmax $x} }
        }
        if {$cnt >= 14} { lappend out "$y:$xmin-$xmax/$cnt" }
    }
    puts $log "f$n pg=$pg camy=[rd16 0xC6DA] y=[rd16 0xC8A5] rows=[join $out ,]"; flush $log
    incr n
}
set n 0
proc loop {} { global n; if {$n < 1700} { cmp; after time 0.0334 loop } }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 51 { debug write memory 0xC8A0 [expr {460 & 255}]; debug write memory 0xC8A1 [expr {460 >> 8}] }
after time 52 { keymatrixdown 8 0x80 }
after time 54 { keymatrixup 8 0x80 }
after time 55 { keymatrixdown 8 0x20 }
after time 55.5 { loop }
after time 64 { keymatrixup 8 0x20 }
proc tp {} { debug write memory 0xC8A0 [expr {300 & 255}]; debug write memory 0xC8A1 [expr {300 >> 8}]; debug write memory 0xC8A5 80; debug write memory 0xC8A6 0 }
after time 64.5 tp
for {set k 0} {$k < 30} {incr k} {
  after time [expr {66 + $k*1.3}] [list keymatrixdown 8 [expr {($k % 2) ? 0x80 : 0x10}]]
  after time [expr {66.9 + $k*1.3}] [list keymatrixup 8 [expr {($k % 2) ? 0x80 : 0x10}]]
  after time [expr {66.2 + $k*1.3}] { keymatrixdown 8 0x01 }
  after time [expr {66.5 + $k*1.3}] { keymatrixup 8 0x01 }
}
after time 125 { exit }
