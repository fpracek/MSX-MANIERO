cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc tap {row mask} { keymatrixdown $row $mask; after time 0.25 [list keymatrixup $row $mask] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 52 {
  set f [open "$R/ring.txt" w]
  for {set p 0} {$p < 3} {incr p} {
    foreach r {0 1 2 3 120 124 125 126 127 128 188 189 190 191 192 193 194 195 196 197} {
      set b [debug read_block VRAM [expr {$p*0x8000 + $r*128 + 8}] 24]
      binary scan $b H* h
      puts $f "p$p r$r $h"
    }
  }
  close $f; exit }
