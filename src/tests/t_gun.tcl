# pistola nel forziere (gun.asm): La Torre, si parte con la frusta; T_CHGUN da' la pistola; morendo resta a terra (T_GUN) nella cella o
# piu' su se occupata; si raccoglie toccandola; fuori mappa la si tiene. Esito in gun.txt, schermate g_drop / g_pick / g_up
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
proc st {m} { L "$m: hero=([rd16 0xC8A0],[rd16 0xC8A5]) has=[rd 0xE3B7] sel=[rd 0xE3B5],[rd 0xE3B6] lbl=[format %04X [rd16 0xCE32]] ammo=[rd 0xE3B0] bul=[rd 0xE3B8]/[rd 0xE3BC] c7r10=[rd 0xC507] c10r10=[rd 0xC50A] c7r9=[rd 0xC487] dead=[rd 0xC8B1] bn=[rd 0xE3A8]" }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 46 { tap 7 0x80 }
foreach t {50 52 54 56 58 60 63 66 69 72 75 78} { after time $t { tap 8 0x01 0.1 } }
after time 84 noen
after time 86 { set ::throttle on }
proc find {v} { set s ""; for {set r 0} {$r < 12} {incr r} { for {set c 0} {$c < 128} {incr c} { if {[rd [expr {0xC000+$r*128+$c}]] == $v} { append s " ($c,$r)" } } }; return $s }
proc st {m} { L "$m: hero=([rd16 0xC8A0],[rd16 0xC8A5]) cr=[rd 0xC7AE] has=[rd 0xE3B7] sel=[rd 0xE3B5],[rd 0xE3B6] lbl=[format %04X [rd16 0xCE32]] ammo=[rd 0xE3B0] dead=[rd 0xC8B1] GUN@[find 134] CHGUN@[find 94] CHOPS@[find 129]" }
after time 84 noen
after time 86 { set ::throttle on }
after time 87 { st "1 inizio" }
after time 88 { wr16 0xC8A0 112; wr16 0xC8A5 160; tap 4 0x08 0.2 }
after time 89 { st "2 forziere aperto"; wr16 0xC8A0 64; wr16 0xC8A5 160 }
after time 90 { wr16 0xC8A0 160; wr16 0xC8A5 160; wr 0xC8B1 2 }
after time 91 { st "3 morto in (10,10): GUN deve stare in (10,10), has=0 sel=1"; screenshot "$::R/g_drop.png" }
after time 92 { wr16 0xC8A0 160; wr16 0xC8A5 160 }
after time 92.5 { st "4 raccolta: has=1 sel=0, niente GUN"; screenshot "$::R/g_pick.png" }
after time 94 { wr16 0xC8A0 128; wr16 0xC8A5 160; wr 0xC8B1 2 }
after time 95 { st "5 morto sul forziere aperto (8,10): GUN in (8,9)"; screenshot "$::R/g_up.png" }
after time 96 { wr16 0xC8A0 128; wr16 0xC8A5 144 }
after time 96.3 { st "6 raccolta in alto: has=1" }
after time 98 { wr16 0xC8A5 0xFFD0; wr 0xC8B1 2 }
after time 99 { st "7 morto fuori mappa: la tiene, has=1 sel=0" }
after time 100 { wr 0xE3B7 0; wr16 0xC8A0 160; wr16 0xC8A5 160; wr 0xC8B1 2 }
after time 101 { st "8 morto senza pistola: niente GUN" }
after time 102 { close $log; exit }
