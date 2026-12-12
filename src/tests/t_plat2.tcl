# pl_init: marcatori T_PLATH (121) / T_PLATV (122) in BIG -> voci di PLT, marcatori tolti; chiamata via stub in RAM (A000 non e' il segmento 3)
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/plat2_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 41 noen
after time 52 {
  set px [rd16 0xC8A0]; set py [rd16 0xC8A5]; set cr [rd 0xC7AE]
  set col [expr {$px/16}]; set row [expr {$py/16}]
  set br [expr {$cr+$row}]
  L "hero col=$col row=$row cr=$cr  BIG row $br: [join [lmap i {0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17} {rd [expr {0xD800+$br*64+$col+$i}]}] ,]"
  L "BIG row [expr {$br+1}]: [join [lmap i {0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17} {rd [expr {0xD800+($br+1)*64+$col+$i}]}] ,]"
  set ::cH [expr {$col+3}]
  wr [expr {0xD800+$br*64+$::cH}] 121                      ;# H
  set ::cV [expr {$col+1}]; set ::rV [expr {$br-8}]
  wr [expr {0xD800+$::rV*64+$::cV}] 122                    ;# V (in alto)
  set ::br $br
  # stub a 0xCE80
  set b {0xF5 0xC5 0xD5 0xE5 0xDD 0xE5 0xFD 0xE5  0x3E 0x0E 0x32 0x00 0x90 0xCD 0x85 0x8C 0x3E 0x3F 0x32 0x00 0x90  0xFD 0xE1 0xDD 0xE1 0xE1 0xD1 0xC1 0xF1}
  set a 0xCE80
  foreach v $b { wr $a $v; incr a }
  set pc [reg PC]
  wr $a 0xC3; wr [expr {$a+1}] [expr {$pc & 255}]; wr [expr {$a+2}] [expr {$pc >> 8}]
  reg PC 0xCE80
}
after time 53 {
  set s ""
  for {set i 0} {$i < 16} {incr i} { append s "[rd [expr {0xE3DC+$i}]] " }
  L "PLT: $s"
  L "H: x0 atteso=[expr {$::cH*16}] y0 atteso=[expr {($::br)*16+8}]; marcatori in BIG: H=[rd [expr {0xD800+$::br*64+$::cH}]] V=[rd [expr {0xD800+$::rV*64+$::cV}]]"
  L "BIG riga H dopo: [join [lmap i {0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17} {rd [expr {0xD800+$::br*64+$::cH-3+$i}]}] ,]"
  close $log; exit
}
