set out "E:/TEMP/Claude/SAMPRWORLD/repo/net/unapi/spike_result.txt"
set tries 0
proc rd {a} { return [debug read memory $a] }
proc check {} {
    global out tries
    incr tries
    if {[rd 0xDE00] == 0x55 || $tries > 3000} {
        set f [open $out w]
        puts $f "done=[format %02X [rd 0xDE00]] tries=$tries slot=[rd 0xDE01] players=[rd 0xDE02]"
        puts $f "fase1 (PING): inviati=[rd 0xDE04] ricevuti=[rd 0xDE05] jiffy=[rd 0xDE08]"
        puts $f "fase2 (RELAY): inviati=[rd 0xDE06] ricevuti=[rd 0xDE07] jiffy=[rd 0xDE09]"
        set h1 {}; set h2 {}
        for {set i 0} {$i < 16} {incr i} { lappend h1 [rd [expr {0xDE20+$i}]]; lappend h2 [rd [expr {0xDE30+$i}]] }
        puts $f "hist ping : $h1"
        puts $f "hist relay: $h2"
        foreach {n base} {ping 0xDA00 relay 0xDB00} {
            set l {}
            for {set i 0} {$i < 256} {incr i} { lappend l [rd [expr {$base+$i}]] }
            puts $f "rtt $n: $l"
        }
        close $f
        after time 1 exit
        return
    }
    after time 2 check
}
after time 2 check
