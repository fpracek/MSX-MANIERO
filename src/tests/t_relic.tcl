# reliquiario (T_CHREL 127 + M25 72 a destra: un forziere a 2 caselle come gli altri): +1000, bit del livello in rl_mask (E3CC),
# avviso "RELIC n/4" (RB, 0xCE10), aperto = 130+131. Cellar (livello 2, sbloccato da qui), aperto dalla meta' destra.
# Poi pl_init (segmento 14) con il bit gia' trovato toglie da BIG il reliquiario E la sua meta' destra; senza il bit li lascia.
# PL = indirizzo di pl_init: si legge dai simboli (sjasmplus --sym=x.sym editor.asm), cambia a ogni modifica del segmento 14.
# Esito in relic_result.txt (righe OK / ERRORE), schermata relic1.png.
set throttle off
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
set PL 0x8E46
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/relic_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc str {a} { set o ""; for {set i 0} {$i<32} {incr i} { append o [format %c [rd [expr {$a+$i}]]] }; return $o }
proc chk {tag cond} { if {[uplevel 1 [list expr $cond]]} { L "OK      $tag" } else { L "ERRORE  $tag ($cond)" } }
proc cell {c r} { return [rd [expr {0xC000+$r*128+$c}]] }
proc find {v} { for {set r 0} {$r < 12} {incr r} { for {set c 0} {$c < 128} {incr c} { if {[cell $c $r] == $v} { return [list $c $r] } } }; return {} }
proc at {x} { wr16 0xC8A0 $x; wr 0xC8A8 0; wr 0xC8A9 0 }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
# pl_init (segmento 14 nella finestra 8000) chiamato da un pezzo di codice in RAM che poi torna al PC interrotto
proc runinit {} {
  set b {0xF5 0xC5 0xD5 0xE5 0xDD 0xE5 0xFD 0xE5  0x3E 0x0E 0x32 0x00 0x90 0xCD PLLO PLHI 0x3E 0x3F 0x32 0x00 0x90  0xFD 0xE1 0xDD 0xE1 0xE1 0xD1 0xC1 0xF1}
  set b [string map [list PLLO [expr {$::PL & 255}] PLHI [expr {$::PL >> 8}]] $b]
  set a 0xCE80
  foreach v $b { wr $a $v; incr a }
  set pc [reg PC]
  wr $a 0xC3; wr [expr {$a+1}] [expr {$pc & 255}]; wr [expr {$a+2}] [expr {$pc >> 8}]
  reg PC 0xCE80
}
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 44 { wr 0xCCB2 1; tap 8 0x40 0.1 }              ;# La Torre superato: Cellar sbloccato
after time 46 { tap 7 0x80 }
foreach t {50 52 54 56 58 60 63 66 69 72 75 78} { after time $t { tap 8 0x01 0.1 } }
after time 84 noen
after time 86 {
  lassign [find 127] ::rc ::rr
  L "reliquiario in ($::rc,$::rr), a destra [cell [expr {$::rc+1}] $::rr]; mask=[rd 0xE3CC] score=[format %02X%02X%02X [rd 0xC7C1] [rd 0xC7C0] [rd 0xC7BF]]"
  chk "reliquiario con la meta' destra M25" {[cell [expr {$::rc+1}] $::rr] == 72}
  set ::x [rd16 0xC8A0]
}
# verso la meta' destra a piccoli passi (la camera segue)
foreach {t f} {86.5 0.33 87 0.66 87.5 1.0} { after time $t [list apply {{f} { at [expr {int($::x + (($::rc+1)*16 - $::x)*$f)}] }} $f] }
after time 88.5 { set ::throttle on; tap 4 0x08 0.2 }
after time 89.5 {
  L "dopo: mask=[rd 0xE3CC] score=[format %02X%02X%02X [rd 0xC7C1] [rd 0xC7C0] [rd 0xC7BF]] it=[rd 0xE382] avviso=\[[str 0xCE10]\]"
  chk "bit di Cellar in rl_mask" {([rd 0xE3CC] & 2) != 0}
  chk "+1000" {[rd 0xC7C0] == 0x10}
  chk "avviso RELIC 1/4" {[string first "RELIC 1/4" [str 0xCE10]] >= 0}
  chk "aperto (130 131)" {[cell $::rc $::rr] == 130 && [cell [expr {$::rc+1}] $::rr] == 131}
  screenshot "$::R/relic1.png"
  # pl_init con il bit gia' trovato: reliquiario e meta' destra spariscono da BIG
  set ::big [expr {0xD800+29*64+20}]
  wr $::big 127; wr [expr {$::big+1}] 72
  runinit
}
after time 90 {
  chk "BIG con bit trovato: reliquiario e M25 tolti" {[rd $::big] == 0 && [rd [expr {$::big+1}]] == 0}
  wr 0xE3CC 0; wr $::big 127; wr [expr {$::big+1}] 72
  runinit
}
after time 90.5 {
  chk "BIG senza bit: restano 127 e 72" {[rd $::big] == 127 && [rd [expr {$::big+1}]] == 72}
  close $::log; exit
}
