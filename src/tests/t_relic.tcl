# reliquiario (T_CHREL 127): +1000, bit in rl_mask (E3CC), avviso "RELIC n/4"; pl_init lo toglie se gia' trovato
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/relic_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc str {a} { set o ""; for {set i 0} {$i<32} {incr i} { append o [format %c [rd [expr {$a+$i}]]] }; return $o }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
proc runinit {} {
  set b {0xF5 0xC5 0xD5 0xE5 0xDD 0xE5 0xFD 0xE5  0x3E 0x0E 0x32 0x00 0x90 0xCD PLLO PLHI 0x3E 0x3F 0x32 0x00 0x90  0xFD 0xE1 0xDD 0xE1 0xE1 0xD1 0xC1 0xF1}
  set b [string map [list PLLO [expr {$::PL & 255}] PLHI [expr {$::PL >> 8}]] $b]
  set a 0xCE80
  foreach v $b { wr $a $v; incr a }
  set pc [reg PC]
  wr $a 0xC3; wr [expr {$a+1}] [expr {$pc & 255}]; wr [expr {$a+2}] [expr {$pc >> 8}]
  reg PC 0xCE80
}
set PL 0x8C7F
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 41 noen
after time 52 {
  set ::row [expr {[rd16 0xC8A5]/16}]
  L "prima: tile(16,$::row)=[rd [expr {0xC000+$::row*128+16}]] mask=[rd 0xE3CC] score=[rd 0xC7BF],[rd 0xC7C0] sel=[rd 0xCCB1]"
  wr 0xC8A0 [expr {15*16}]
}
after time 53 { tap 4 0x08 0.2 }
after time 54 {
  L "dopo: tile=[rd [expr {0xC000+$::row*128+16}]] mask=[rd 0xE3CC] score=[rd 0xC7BF],[rd 0xC7C0],[rd 0xC7C1] it=[rd 0xE382]"
  L "avviso: [str 0xCE10]"
  # pl_init con bit gia' trovato: il reliquiario in BIG sparisce
  set ::big [expr {0xD800+(29)*64+20}]
  wr $::big 127
  runinit
}
after time 55 {
  L "BIG con bit trovato: [rd $::big] (atteso 0)"
  wr 0xE3CC 0; wr $::big 127
  runinit
}
after time 56 { L "BIG senza bit: [rd $::big] (atteso 127)"; screenshot "$R/relic1.png"; close $log; exit }
