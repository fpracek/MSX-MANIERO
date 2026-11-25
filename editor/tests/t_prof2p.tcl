# regolarita' del passo: fotogrammi video fra due fotogrammi di gioco (watch su sw_fn). TWO=1 per 2 giocatori
set two [info exists ::env(TWO)]
cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc tap {row mask {d 0.25}} { keymatrixdown $row $mask; after time $d [list keymatrixup $row $mask] }
array set cnt {}
set on 0
proc samp {} { global cnt on; if {$on} { set p [reg PC]; if {[info exists cnt($p)]} {incr cnt($p)} else {set cnt($p) 1} }; after time 0.0003 samp }
samp
set on 0
if {$two} { foreach t {21 22 23 24} { after time $t { tap 8 0x40 } }; after time 25 { tap 7 0x80 }; foreach t {27 28 29 30} { after time $t { tap 8 0x20 } } ; after time 31 { tap 7 0x80 } } else { after time 24 { tap 7 0x80 } }
after time 40 { tap 7 0x80 }
after time 52 { keymatrixdown 8 0x80 }
after time 55 { set ::on 1 }
for {set k 0} {$k < 40} {incr k} { after time [expr {55 + $k*1.2}] { tap 8 0x01 0.3 } }
after time 56 { keymatrixup 8 0x80; keymatrixdown 8 0x10 }
for {set k 0} {$k < 12} {incr k} { after time [expr {56 + $k*4}] { keymatrixup 8 0x10; keymatrixdown 8 0x80 }; after time [expr {58 + $k*4}] { keymatrixup 8 0x80; keymatrixdown 8 0x10 } }
after time 100 { set f [open "$R/prof.txt" w]; foreach p [lsort [array names cnt]] { puts $f "$p $cnt($p)" }; close $f; exit }
