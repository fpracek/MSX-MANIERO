cartb E:/TEMP/Claude/SAMPRWORLD/repo/src/editor.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/src/tests
proc tap {row mask {t 0.25}} { keymatrixdown $row $mask; after time $t [list keymatrixup $row $mask] }
after time 24 { tap 7 0x80 }
after time 40 { tap 7 0x80 }
after time 41.9 { tap 8 0x01 0.05 }
after time 42.9 { tap 8 0x01 0.05 }
after time 42.9 { tap 8 0x01 0.05 }
after time 42.9 { tap 8 0x01 0.05 }
after time 42.9 { tap 8 0x01 0.05 }
set i 0
foreach t {43.40 43.50 43.60 43.70 43.80 43.90 44.00 44.10 44.20 44.30 44.40 44.50 44.60 44.70 44.80 44.90 45.00 45.10 45.20 45.30} { after time $t [list screenshot "$R/st_$i.png"]; incr i }
after time 47 { exit }
