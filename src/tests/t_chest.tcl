# forzieri a 2 caselle (chests.asm, ch_left in gun.asm): tutti uguali, la meta' sinistra dice il contenuto, la destra e' M25 (72).
# Cellar (livello 2, sbloccato da qui: pavimento libero lungo), sulla riga dell'eroe: casuale (71+72, dalla sinistra), tesoro (125+72, dalla destra), vita (124+72, dalla sinistra),
# munizioni (123+72, dalla destra), meta' sinistra da sola (125), esca (126+72, ultima: costa una vita). Aperti: 130+131 (la meta' da
# sola: 130). Tasto azione N. Esito in chest_result.txt (righe OK / ERRORE), schermata chest1.png.
# L'eroe si sposta di poche caselle alla volta: lontano dalla camera il motore lo riporta nella visuale.
set throttle off
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/chest_result.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc st {tag} { L "$tag: ammo=[rd 0xE3B0] life=[rd 0xC7C8] score=[format %02X%02X%02X [rd 0xC7C1] [rd 0xC7C0] [rd 0xC7BF]] dead=[rd 0xC8B1] it=[rd 0xE382] x=[rd16 0xC8A0]" }
proc bcd {v} { return [expr {($v >> 4) * 10 + ($v & 15)}] }
proc tile {c} { return [rd [expr {0xC000+$::row*128+$c}]] }
proc put {c v} { wr [expr {0xC000+$::row*128+$c}] $v }
proc chk {tag cond} { if {[uplevel 1 [list expr $cond]]} { L "OK      $tag" } else { L "ERRORE  $tag ($cond)" } }
proc at {c} { wr16 0xC8A0 [expr {$c*16}]; wr 0xC8A8 0; wr 0xC8A9 0 }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 44 { wr 0xCCB2 1; tap 8 0x40 0.1 }              ;# La Torre superato: Cellar sbloccato
after time 46 { tap 7 0x80 }
foreach t {50 52 54 56 58 60 63 66 69 72 75 78} { after time $t { tap 8 0x01 0.1 } }
after time 84 noen
after time 87 {
  set ::col [expr {[rd16 0xC8A0]/16}]; set ::row [expr {([rd16 0xC8A5]+8)/16}]
  set c $::col
  put [expr {$c+2}] 71;  put [expr {$c+3}] 72               ;# casuale
  put [expr {$c+5}] 125; put [expr {$c+6}] 72               ;# tesoro
  put [expr {$c+8}] 124; put [expr {$c+9}] 72               ;# vita
  put [expr {$c+11}] 123; put [expr {$c+12}] 72             ;# munizioni
  put [expr {$c+14}] 125; put [expr {$c+15}] 0              ;# meta' sinistra da sola (tesoro)
  put [expr {$c+17}] 126; put [expr {$c+18}] 72             ;# esca
  wr 0xE3B0 0                                               ;# munizioni a 0: la casuale deve favorirle
  wr 0xC7C8 2
  st "inizio (col=$c row=$::row)"
  set ::sc0 [rd 0xC7C0]
  at [expr {$c+1}]; after time 0.5 { tap 4 0x08 0.2 }      ;# davanti alla meta' sinistra (punto a destra dell'eroe)
}
after time 88.5 {
  st "casuale"
  chk "casuale aperto (130 131)" {[tile [expr {$::col+2}]] == 130 && [tile [expr {$::col+3}]] == 131}
  chk "casuale: un contenuto (munizioni, vita o tesoro)" {[rd 0xE3B0] == 5 || [rd 0xC7C8] == 3 || [rd 0xC7C0] != $::sc0}
  set ::sc0 [rd 0xC7C0]
  at [expr {$::col+6}]; after time 0.5 { tap 4 0x08 0.2 }   ;# sulla meta' destra del tesoro
}
after time 90 {
  st "tesoro"
  chk "tesoro dalla meta' destra: +500" {[bcd [rd 0xC7C0]] == [bcd $::sc0] + 5}
  chk "tesoro aperto (130 131)" {[tile [expr {$::col+5}]] == 130 && [tile [expr {$::col+6}]] == 131}
  set ::life0 [rd 0xC7C8]
  at [expr {$::col+7}]; after time 0.5 { tap 4 0x08 0.2 }   ;# davanti alla meta' sinistra della vita
}
after time 91.5 {
  st "vita"
  chk "vita dalla meta' sinistra: +1 (o tesoro se al massimo)" {[rd 0xC7C8] == $::life0 + 1 || [rd 0xC7C8] == 5}
  chk "vita aperto (130 131)" {[tile [expr {$::col+8}]] == 130 && [tile [expr {$::col+9}]] == 131}
  wr 0xE3B0 1
  at [expr {$::col+12}]; after time 0.5 { tap 4 0x08 0.2 }  ;# sulla meta' destra delle munizioni
}
after time 93 {
  st "munizioni"
  chk "munizioni dalla meta' destra: 5" {[rd 0xE3B0] == 5}
  chk "munizioni aperto (130 131)" {[tile [expr {$::col+11}]] == 130 && [tile [expr {$::col+12}]] == 131}
  at [expr {$::col+13}]; after time 0.5 { tap 4 0x08 0.2 }  ;# davanti alla meta' sinistra da sola
}
after time 94.5 {
  st "meta' da sola"
  chk "meta' sinistra da sola: si apre (130), a destra niente" {[tile [expr {$::col+14}]] == 130 && [tile [expr {$::col+15}]] == 0}
  set ::throttle on
  set ::life1 [rd 0xC7C8]
  at [expr {$::col+16}]; after time 0.5 { tap 4 0x08 0.2 }  ;# davanti alla meta' sinistra dell'esca
}
after time 95.8 {
  st "esca"
  chk "esca: costa una vita (l'eroe rinasce alla partenza)" {[rd 0xC7C8] == $::life1 - 1}
  chk "esca aperta (130 131)" {[tile [expr {$::col+17}]] == 130 && [tile [expr {$::col+18}]] == 131}
  chk "nessun forziere chiuso o T_CHOPS rimasto" {[lsearch -exact [list [tile [expr {$::col+2}]] [tile [expr {$::col+5}]] [tile [expr {$::col+8}]] [tile [expr {$::col+11}]] [tile [expr {$::col+17}]]] 129] < 0}
  screenshot "$::R/chest1.png"
  close $::log; exit
}
