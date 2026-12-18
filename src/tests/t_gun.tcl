# (spostare l'eroe solo di poco: lontano dalla camera il motore lo riporta nella visuale)
# pistola e forzieri a 2 caselle (gun.asm, chests.asm): Cellar (livello 2, sbloccato da qui), si parte con la frusta. Il forziere della
# pistola si apre dalla meta' destra (M25), il reliquiario dalla sinistra: entrambi diventano CHOPL+CHOPR. Morendo la pistola resta a
# terra (T_GUN) nella cella o piu' su se occupata; si raccoglie toccandola; fuori mappa la si tiene. Esito in gun.txt, schermate g_*.png
set throttle off
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/gun.txt" w]
proc L {s} { global log; puts $log $s; flush $log }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
proc cell {c r} { return [rd [expr {0xC000+$r*128+$c}]] }
proc find {v} { set s ""; for {set r 0} {$r < 12} {incr r} { for {set c 0} {$c < 128} {incr c} { if {[cell $c $r] == $v} { append s " ($c,$r)" } } }; return $s }
proc st {m} { L "$m: hero=([rd16 0xC8A0],[rd16 0xC8A5]) has=[rd 0xE3B7] sel=[rd 0xE3B5],[rd 0xE3B6] lbl=[format %04X [rd16 0xCE32]] ammo=[rd 0xE3B0] relic=[rd 0xE3CC] GUN@[find 134] CHGUN@[find 94] REL@[find 127] M25@[find 72] OPL@[find 130] OPR@[find 131] CHOPS@[find 129]" }
proc hero {x y} { wr16 0xC8A0 $x; wr16 0xC8A5 $y; wr 0xC8A8 0; wr 0xC8A9 0 }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 44 { wr 0xCCB2 1; tap 8 0x40 0.1 }
after time 46 { tap 7 0x80 }
foreach t {50 52 54 56 58 60 63 66 69 72 75 78} { after time $t { tap 8 0x01 0.1 } }
after time 84 noen
after time 86 { set ::throttle on }
after time 87 {
  st "1 inizio (frusta)"
  regexp {\((\d+),(\d+)\)} [find 94] -> ::gc ::gr
  regexp {\((\d+),(\d+)\)} [find 127] -> ::rc ::rr
  L "   pistola in ($::gc,$::gr), reliquiario in ($::rc,$::rr)"
  hero [expr {($::gc+1)*16}] [expr {$::gr*16}]; tap 4 0x08 0.2
}
after time 88 { st "2 forziere della pistola aperto dalla meta' destra: has=1 sel=0, OPL/OPR al suo posto"; screenshot "$::R/g_open.png" }
after time 91 { set ::dc [expr {$::gc-1}]; L "   cella della morte ($::dc,$::gr) = [cell $::dc $::gr]"; hero [expr {$::dc*16}] [expr {$::gr*16}]; wr 0xC8B1 2 }
after time 92 { st "4 morto: GUN nella cella della morte, has=0 sel=1"; screenshot "$::R/g_drop.png" }
after time 93 { hero [expr {$::dc*16}] [expr {$::gr*16}] }
after time 93.5 { st "5 raccolta: has=1 sel=0, niente GUN" }
after time 95 { hero [expr {$::gc*16}] [expr {$::gr*16}]; wr 0xC8B1 2 }
after time 96 { st "6 morto sul forziere aperto: GUN una riga sopra"; screenshot "$::R/g_up.png" }
after time 97 { hero [expr {$::gc*16}] [expr {($::gr-1)*16}] }
after time 97.3 { st "7 raccolta in alto: has=1" }
after time 99 { wr16 0xC8A5 0xFFD0; wr 0xC8B1 2 }
after time 100 { st "8 morto fuori mappa: la tiene, has=1 sel=0" }
after time 102 { hero [expr {$::rc*16}] [expr {$::rr*16}]; tap 4 0x08 0.2 }
after time 103 { st "9 reliquiario aperto dalla meta' sinistra: relic<>0, OPL/OPR"; screenshot "$::R/g_relic.png" }
after time 104 { close $log; exit }
