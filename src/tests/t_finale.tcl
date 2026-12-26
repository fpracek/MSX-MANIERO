# campagna a 5 livelli: titolo dell'elenco, cartello, brano e finale di ogni livello. Variabili d'ambiente:
#   NETPORT (facoltativa) = porta di un levelserver.py di prova: con la scheda UNAPI, prova anche la classifica
#   NOUSER (facoltativa) = prova senza utente; VIEW (facoltativa) = solo la classifica dall'elenco (TAB)
#   MANOR_ROM = ROM da provare, OUT = cartella dei risultati, LEVEL = 0-4, STORY = indirizzo di stf_g (finale), SNDROW = snd_row
# Tower (LEVEL 4): il boss si batte davvero (vita a 1, poi un proiettile); gli altri livelli: vittoria forzata.
set throttle off
if {[info exists env(NETPORT)]} {
  carta $env(UNAPI_ROM)
  debug set_bp 0xD000 {} { wr16 0xE218 $::env(NETPORT); if {[info exists ::env(NOUSER)]} { wr 0xE236 0 }; L "modulo: azione [rd 0xE386]" }
}
cartb $env(MANOR_ROM) -romtype Yamanooto
reset
set R $env(OUT)
# in rete, dall'avvio del livello in poi, si resta a velocita' normale: il server confronta il tempo con il suo orologio
if {[info exists env(NETPORT)]} { after time 47.5 { set throttle on; trace add variable ::throttle write {apply {{args} {if {!$::throttle} {set ::throttle on}}}} } }
set LV $env(LEVEL)
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc tap {row mask {t 0.1}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
# con throttle off le schermate sono vecchie: si torna a velocita' normale 1,5 s prima
proc shot {n} { set ::throttle on; after time 1.5 [list shot2 $n] }
proc shot2 {n} { screenshot "$::R/l$::LV-$n.png"; set ::throttle off }
set log [open "$R/l$LV.txt" w]
proc L {s} { puts $::log $s; flush $::log }
proc str {a} { set s ""; while {[set c [rd $a]] != 0 && [string length $s] < 40} { append s [format %c $c]; incr a }; return $s }
proc noen {} { for {set i 0} {$i < 8} {incr i} { wr [expr {0xCA00+8*$i}] 0 }; if {!$::won} { after time 0.1 noen } }
set won 0; set song -1; set fin 0
# brano: in snd_row, all'istruzione "add hl,de" (DE = A_SONG + 256 * brano)
debug set_bp $env(SNDROW) {} { set d [expr {([reg D]) - 0xAA}]; if {$d != $::song && [rd 0xCCB1] == $::LV} { set ::song $d; L "brano $d (cp_sel [rd 0xCCB1])" } }
debug set_bp $env(STORY) {} { if {!$::fin && [string match "MISSION*" [str [reg HL]]]} { set ::fin 1; L "FINALE: [str [expr {[reg HL]+19}]] / rl_mask=[format %02X [rd 0xE3CC]]" } }
after time 24 { tap 7 0x80 0.25 }
after time 40 { tap 7 0x80 0.25 }
after time 44 { shot elenco; wr 0xCCB2 0xFF; for {set i 0} {$i < $::LV} {incr i} { after time [expr {0.5*$i+0.1}] { tap 8 0x40 } } }
after time 47 { if {[info exists env(VIEW)]} return; L "scelto cp_sel=[rd 0xCCB1]"; tap 7 0x80 0.25 }
# livello 1: prima l'introduzione, poi il cartello
if {$LV == 0} { after time 48 { set throttle on }; foreach t {49 50 51 52 53 54 55 56 57} { after time $t [list screenshot "$R/l$LV-cartello$t.png"] }; after time 57.5 { set throttle off } } else { after time 48 { set throttle on }; foreach t {49 49.7 50.4 51.1} { after time $t [list screenshot "$R/l$LV-cartello$t.png"] }; after time 51.5 { set throttle off } }
after time 70 { L "in gioco: tall=[rd 0xC7AF] boss=[rd 0xCE40] vite=[rd 0xC8B1]"; noen }
after time 71 { shot gioco }
proc place {yw} { wr16 0xCE43 [expr {[rd 0xC7AE]*16+$yw}]; wr16 0xCE48 116; wr16 0xCE4A 116; wr16 0xCE41 116 }
after time 73 {
  if {[rd 0xCE40] == 1} { wr 0xE3CC 0xFF; wr 0xCE47 0; wr 0xCE45 1; place 112; wr16 0xC8A0 36
    wr 0xE3B8 50; wr 0xE3B9 108; wr 0xE3BA 0; wr 0xE3BB 120; wr 0xE3BC 0
  } else { wr 0xC8B6 1; wr 0xC8BE 1 } }
after time 74 { L "vittoria: win=[rd 0xC8B6] boss=[rd 0xCE40]"; set won 1 }
# in rete: il risultato parte appena vinto, prima del riepilogo; SUMWAIT = secondi prima di chiudere il riepilogo (predefinito 3): la
# corsa deve entrare in classifica anche con SUMWAIT=25
if {[info exists env(NETPORT)]} {
  if {[info exists env(VIEW)]} {
    after time 46.8 { tap 7 0x08 0.25 }
    after time 55 { screenshot "$R/l$LV-rete.png"; close $log; exit }
  }
  after time 75.5 { screenshot "$R/l$LV-riep.png" }
  set sw [expr {[info exists env(SUMWAIT)] ? $env(SUMWAIT) : 3}]
  after time [expr {73+$sw}] { tap 8 0x01 }
  after time [expr {75+$sw}] { tap 8 0x01 }
  after time [expr {82+$sw}] { screenshot "$R/l$LV-rete.png"; close $log; exit }
}
if {![info exists env(NETPORT)]} { foreach t {84 88 92 96 100} { after time $t { tap 8 0x01 } } }
after time 104 { shot risultato }
# schermata LEVEL CLEARED (INVIO) e poi il finale o l'elenco
foreach t {106 112 118} { after time $t { if {!$::fin} { tap 7 0x80 0.25 } } }
proc wfin {} { if {$::fin} { after time 14 { shot finale } } else { after time 0.5 wfin } }
wfin
after time 140 { shot fine; L "finale mostrato: $fin"; close $log; exit }
