# menu: la riga dei tasti resta fissa ~4 s e poi scorre con i crediti
cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
for {set i 0} {$i < 14} {incr i} { after time [expr {18+$i*1.5}] "screenshot $R/mq_[format %02d $i].png" }
after time 40 { exit }
