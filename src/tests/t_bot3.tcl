cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
set f [open $R/bot3.txt w]
after time 20 { debug write memory 0xC760 0 }
after time 24 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 40 { keymatrixdown 7 0x80; after time 0.25 {keymatrixup 7 0x80} }
after time 49 { keymatrixdown 8 0x80 }
for {set k 0} {$k < 120} {incr k} {
  after time [expr {50 + $k*0.1}] [list apply {{k} { global R f; set camy [expr {[debug read memory 0xC6DA]+256*[debug read memory 0xC6DB]}]; puts $f "$k camy=$camy ev1=[debug read memory 0xC6E9] ev0r23=[debug read memory 0xC6E9]"; screenshot "$R/b3_$k.png" }} $k]
}
after time 64 { close $f; exit }
