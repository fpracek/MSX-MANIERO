# t_chest4 con i watchpoint su bl_die (E3C8), rl_mask (E3CC) e ch_k (E3C9): chi li scrive all'apertura. Esito in chest4w_result.txt.
set throttle off
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/chest4w_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc chk {tag cond} { if {[uplevel 1 [list expr $cond]]} { L "OK      $tag" } else { L "ERRORE  $tag ($cond)" } }
proc cell {c r} { return [rd [expr {0xC000+$r*128+$c}]] }
proc find {v} { for {set r 0} {$r < 12} {incr r} { for {set c 0} {$c < 128} {incr c} { if {[cell $c $r] == $v} { return [list $c $r] } } }; return {} }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
proc pos {} { return "hero=([rd16 0xC8A0],[rd16 0xC8A5]) cr=[rd 0xC7AE] pc=[format %04X [reg PC]] sp=[format %04X [reg SP]]" }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 44 { wr 0xCCB2 0x0F }                           ;# livelli precedenti superati: tutti sbloccati
after time 44.4 { tap 8 0x40 0.1 }
after time 44.9 { tap 8 0x40 0.1 }
after time 45.4 { tap 8 0x40 0.1 }
after time 45.9 { tap 8 0x40 0.1 }
after time 47 { tap 7 0x80 }
foreach t {50 52 54 56 58 60 63 66 69 72 75 78} { after time $t { tap 8 0x01 0.1 } }
after time 84 noen
after time 86 {
  set ::lv [rd 0xCCB1]
  lassign [find 127] ::rc ::rr
  if {$::rc eq ""} { L "ERRORE  reliquiario non visibile nella finestra (livello $::lv)"; close $::log; exit }
  L "livello $::lv, reliquiario in ($::rc,$::rr), a destra [cell [expr {$::rc+1}] $::rr]; mask=[rd 0xE3CC] [pos]"
  chk "reliquiario con la meta' destra M25" {[cell [expr {$::rc+1}] $::rr] == 72}
  set ::x [rd16 0xC8A0]; set ::y [rd16 0xC8A5]
}
# verso la meta' destra del reliquiario a piccoli passi (lontano dalla camera il motore riporta l'eroe nella visuale)
foreach {t f} {86.5 0.33 87 0.66 87.5 1.0} { after time $t [list apply {{f} {
  wr16 0xC8A0 [expr {int($::x + (($::rc+1)*16 - $::x)*$f)}]; wr16 0xC8A5 [expr {int($::y + ($::rr*16 - $::y)*$f)}]; wr 0xC8A8 0; wr 0xC8A9 0 }} $f] }
after time 88.4 { set ::throttle on; set ::t0 [rd16 0xE380]; L "prima: [pos]"; screenshot "$::R/c4_0.png" }
after time 88.45 { debug set_watchpoint write_mem 0xE3C8 {} { L "bl_die<-[rd 0xE3C8] pc=[format %04X [reg PC]]" }; debug set_watchpoint write_mem 0xE3CC {} { L "rl_mask write pc=[format %04X [reg PC]] v=[rd 0xE3CC]" }; debug set_watchpoint write_mem 0xE3C9 {} { L "ch_k<-[rd 0xE3C9] pc=[format %04X [reg PC]]" } }
after time 88.5 { tap 4 0x08 0.2 }
after time 89.5 {
  set ::bit [expr {1 << ($::lv & 3)}]
  L "dopo: mask=[rd 0xE3CC] snd=[rd 0xE3B2] r_t=[rd16 0xE380] [pos]"
  screenshot "$::R/c4_1.png"
  chk "reliquiario: bit del livello in rl_mask" {([rd 0xE3CC] & $::bit) != 0}
  chk "aperto (130 131)" {[cell $::rc $::rr] == 130 && [cell [expr {$::rc+1}] $::rr] == 131}
  set ::t1 [rd16 0xE380]
}
after time 90.5 {
  L "t90.5: r_t=[rd16 0xE380] [pos]"
  chk "il gioco va avanti (r_t cresce)" {[rd16 0xE380] != $::t1 && $::t1 != $::t0}
  screenshot "$::R/c4_2.png"
  close $::log; exit
}
