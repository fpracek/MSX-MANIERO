# caduta lunga nel livello 1 (pavimento in ultima riga): eroe lasciato cadere in colonna 25 dalla riga 23 con la finestra in alto (camera in ritardo). TRIAL=0 niente tasti, 1 sinistra premuta
set trial $::env(TRIAL)
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc rd {a} { return [debug read memory [expr {$a}]] }
proc wr {a v} { debug write memory [expr {$a}] $v }
proc rd16 {a} { return [expr {[rd $a] + 256*[rd [expr {$a+1}]]}] }
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
set log [open "$R/fall5_${trial}_${::env(TAG)}.txt" w]
set tag $::env(TAG)
proc L {s} { global log; puts $log $s; flush $log }
proc noen {} { for {set i 0} {$i < 8} {incr i} { debug write memory [expr {0xCA00+8*$i}] 0 }; after time 0.1 noen }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 41 noen
set ph 0; set fr 0
proc tick {} {
    global ph fr trial
    set cr [rd 0xC7AE]; set y [rd16 0xC8A5]; set x [rd16 0xC8A0]; set vy [rd16 0xC8A8]; set d [rd 0xC8B1]; set g [rd 0xC8AC]
    if {$ph == 0} {                       ;# porta la finestra su (cr <= 17) restando in colonna 30
        wr 0xC8A0 0x92; wr 0xC8A1 1; wr 0xC8A8 0; wr 0xC8A9 0
        if {$cr > 14} { wr 0xC8A5 4; wr 0xC8A6 0 } else { set ph 1; L "finestra cr=$cr" }
    } elseif {$ph == 1} {                 ;# in alto sul foro: riga 18 (y finestra = (18-cr)*16)
        wr 0xC8A0 0x92; wr 0xC8A1 1
        wr 0xC8A5 [expr {(23-$cr)*16}]; wr 0xC8A6 0; wr 0xC8A8 0; wr 0xC8A9 0
        incr fr
        if {$fr > 10} { set ph 2; set fr 0; if {$trial == 1} { keymatrixdown 8 0x10 } }
    } else {
        incr fr
        L "f=$fr cr=$cr x=$x y=$y vy=$vy g=$g dead=$d"
        if {$d > 0 || $fr > 200} { L FINE; exit }
    }
    after time 0.02 tick
}
after time 52 tick
