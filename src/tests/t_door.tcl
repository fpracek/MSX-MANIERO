# porta d'uscita: senza tasto azione non si esce; con N e senza chiave compare THE DOOR IS LOCKED!; con la chiave e N si vince
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/door_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
debug set_bp 0x78FD {} { L "t_die chiamato: sp=[reg SP] pc_ret=[format %04X [rd16 [reg SP]]]" }
debug set_bp 0xB1ED {} { L "dt_go" }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 41 noen
after time 52 {
  L "tall=[rd 0xC7AF] needk=[rd 0xC7AD] keys=[rd 0xC8F8] win=[rd 0xC8B6]"
  set col [expr {[rd16 0xC8A0] / 16 + 2}]; set row [expr {[rd16 0xC8A5] / 16}]
  wr [expr {0xC000 + ($row-1)*128 + $col}] 33
  wr [expr {0xC000 + $row*128 + $col}] 34
  L "portale nel window: col=$col row=$row"
  wr16 0xC8A0 [expr {$col*16}]
}
after time 55 { L "senza N: win=[rd 0xC8B6] bn=[rd 0xE3A8] x=[rd16 0xC8A0] y=[rd16 0xC8A5]"; screenshot "$R/door0.png" }
after time 56 { tap 4 0x08 1.0 }
after time 57 { L "con N, senza chiave: win=[rd 0xC8B6] bn=[rd 0xE3A8] lat=[rd 0xE3A9] in1=[rd 0xC762]"; screenshot "$R/door1.png" }
after time 59 { L "dopo 100 fr: win=[rd 0xC8B6] bn=[rd 0xE3A8]"; screenshot "$R/door2.png" }
after time 59.5 { wr 0xC8F8 1; wr16 0xC8A0 [expr {4*16}]; tap 4 0x08 0.5 }
after time 58.5 { L "t58.5: x=[rd16 0xC8A0] y=[rd16 0xC8A5] dead=[rd 0xC8B1] life=[rd 0xC7C8]" }
after time 60.5 { L "t63.3: x=[rd16 0xC8A0] y=[rd16 0xC8A5] dead=[rd 0xC8B1] win=[rd 0xC8B6] in1=[rd 0xC762] tile=[rd [expr {0xC000+9*128+4}]]" }
after time 62 { L "con chiave e N: win=[rd 0xC8B6]"; close $log; exit }
