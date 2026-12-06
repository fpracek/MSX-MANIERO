# boss (colonnello): livello 4 della campagna, marcatore -> bs_*, sprite 32x32, colpi, sconfitta = vittoria
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/boss_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
proc bs {} { return "on=[rd 0xCE40] x=[rd16 0xCE41] y=[rd16 0xCE43] hp=[rd 0xCE45] dir=[rd 0xCE46] inv=[rd 0xCE47] yw=[rd16 0xCE4D]" }
after time 24 { tap 7 0x80 }
after time 28 { wr 0xCCB2 7; tap 8 0x40 0.1 }
after time 29 { tap 8 0x40 0.1 }
after time 30 { tap 8 0x40 0.1 }
after time 40 { tap 7 0x80 }
after time 41 noen
proc place {yw} { wr16 0xCE43 [expr {20*16+$yw}]; wr16 0xCE48 100; wr16 0xCE4A 100; wr16 0xCE41 100 }
after time 55 {
  L "sel=[rd 0xCCB1] tall=[rd 0xC7AF] cr=[rd 0xC7AE] [bs]"
  wr 0xC7C8 3
  place 112
  wr16 0xC8A0 20
}
after time 56 { L "t56 visibile: [bs] swo=[rd 0xCD34],[rd 0xCD35],[rd 0xCD37] [rd 0xCD38] [rd 0xCD3C] [rd 0xCD40]"; screenshot "$R/boss1.png" }
after time 57 {
  place 112
  wr 0xE3B8 50; wr 0xE3B9 108; wr 0xE3BA 0; wr 0xE3BB [expr {112+8}]; wr 0xE3BC 0
  wr16 0xC8A0 20; wr16 0xC8A5 144
  L "pre-bullet score=[rd 0xC7BF],[rd 0xC7C0],[rd 0xC7C1]"
}
after time 58 { L "bullet: [bs] life=[rd 0xE3B8] score=[rd 0xC7BF],[rd 0xC7C0],[rd 0xC7C1]" }
after time 62 {
  wr 0xC8B1 0
  place 112
  wr16 0xC8A0 100; wr16 0xC8A5 104; wr 0xC8A8 0x00; wr 0xC8A9 0x01
}
after time 63 { L "stomp: [bs] vy=[rd16 0xC8A8] score=[rd 0xC7BF],[rd 0xC7C0],[rd 0xC7C1] dead=[rd 0xC8B1]"; screenshot "$R/boss2.png"; wr16 0xC8A0 20; wr16 0xC8A5 144 }
after time 68 {
  wr 0xCE47 0; wr 0xCE45 1; place 112
  wr 0xE3B8 50; wr 0xE3B9 108; wr 0xE3BA 0; wr 0xE3BB [expr {112+8}]; wr 0xE3BC 0
  L "pre-kill score=[rd 0xC7BF],[rd 0xC7C0],[rd 0xC7C1]"
}
after time 69 { L "kill: [bs] win=[rd 0xC8B6] exit=[rd 0xC8BE] score=[rd 0xC7BF],[rd 0xC7C0],[rd 0xC7C1]" }
after time 80 { screenshot "$R/boss3.png"; close $log; exit }
