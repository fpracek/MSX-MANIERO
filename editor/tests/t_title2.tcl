# nome gia' presente sul server (porta 9101, server di prova): il gioco deve mostrare "Name already on server"
carta E:/TEMP/Claude/SAMPRWORLD/repo/dist/unapinet.rom
cartb E:/TEMP/Claude/SAMPRWORLD/repo/editor/editor_test9101.rom -romtype Yamanooto
reset
set R E:/TEMP/Claude/SAMPRWORLD/repo/editor/tests
proc tap {row mask {d 0.25}} { keymatrixdown $row $mask; after time $d [list keymatrixup $row $mask] }
after time 20 { tap 5 0x08 }                 ;# V: valida
after time 22 { tap 5 0x04 }                 ;# U
foreach {t row mask} {24 3 0x01  25.2 3 0x04  26.4 4 0x02  27.6 4 0x02  28.8 2 0x40  30 4 0x80} { after time $t [list tap $row $mask] }   ;# c e l a r
after time 31.5 { screenshot "$R/title_d1.png" }
after time 32 { tap 7 0x80 }                 ;# ENTER
after time 38 { screenshot "$R/title_d2.png"; exit }
