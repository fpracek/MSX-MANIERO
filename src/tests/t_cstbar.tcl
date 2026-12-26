# barra del tempo del travestimento (cstbar.asm). Variabili d'ambiente: MANOR_ROM = ROM, OUT = cartella dei risultati,
# PART = 1 raccolta vera e scadenza naturale; 2 attacco, avviso durante il travestimento, giocatore 2
set throttle off
cartb $env(MANOR_ROM) -romtype Yamanooto
reset
set R $env(OUT); set PART $env(PART)
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc wr16 {a v} { wr $a [expr {$v & 255}]; wr [expr {$a+1}] [expr {($v >> 8) & 255}] }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/bar$PART.txt" w]
proc L {s} { puts $::log $s; flush $::log }
proc noen {} { for {set i 0} {$i < 8} {incr i} { wr [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
# larghezza della barra letta dalla VRAM (pagina 0, 1, 2; riga 199, da x = 136): byte diversi dal nero x 2
proc px {pg} { set n 0; set c 0; for {set i 0} {$i < 20} {incr i} { set v [debug read VRAM [expr {$pg*0x8000+199*128+68+$i}]]; if {$v != 0x11} { incr n 2; set c $v } }; return "$n/[format %02X $c]" }
proc st {n} { L "[format %-10s $n] cst=[rd 0xE3FE],[rd 0xE3FF] w=[rd 0xE3A6] col=[rd 0xE3A7] avviso=[rd 0xE3A8] px=[px 0] [px 1] [px 2] morto=[rd 0xC8B1] fotogrammi=[rd16 0xE380]" }
proc shot {n} { st $n; screenshot "$::R/bar-$n.png" }
# tasto di sparo dalla mappa dei tasti (KMAP, bit 3)
after time 66 { set FR [rd 0xEDCA]; set FM [rd 0xEDCB]; L "sparo: riga $FR maschera $FM" }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 47 { tap 7 0x80 }
after time 66 { noen; set throttle on; st inizio }
if {$PART == 1} {
  # la divisa (tile 114) due caselle a destra dell'eroe, in MAP e in BIG: ci arriva camminando
  after time 67 { set c [expr {[rd16 0xC8A0]/16+2}]; set r [expr {([rd16 0xC8A5]+8)/16}]
    wr [expr {0xC000+128*$r+$c}] 114; wr [expr {0xD800+64*($r+[rd 0xC7AE])+$c}] 114; tap 8 0x80 0.8 }
  for {set i 0} {$i < 13} {incr i} { after time [expr {68+$i}] [list shot n$i] }
  after time 81 { close $log; exit }
} else {
  after time 67 { wr 0xE3FE 150 }
  after time 69 { shot prima; keymatrixdown $::FR $::FM; after time 0.1 { keymatrixup $::FR $::FM } }
  after time 70 { shot attacco }
  after time 71 { wr 0xE3FE 150; wr 0xE3FF 60 }
  after time 72.5 { shot due }
  after time 73 { set t "        AVVISO DI PROVA         "; for {set k 0} {$k < 32} {incr k} { scan [string index $t $k] %c v; wr [expr {0xCE10+$k}] $v }; wr 0xCE30 0; wr16 0xE3AA 0xCE10; wr 0xE3A8 100; wr 0xC7C9 0x20 }
  after time 74 { shot avviso }
  after time 76.5 { shot dopoavviso }
  after time 80 { shot restap1 }
  after time 81 { wr 0xE3FE 0; wr 0xE3FF 140 }
  after time 82.5 { shot solop2; close $log; exit }
}
