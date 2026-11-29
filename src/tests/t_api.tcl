set f [open "E:/TEMP/Claude/SAMPRWORLD/repo/src/tests/api.txt" w]
foreach c {{machine_info time} {machine_info vdp_line} {openmsx_info time} {debug list} {machine_info} } {
  puts $f "$c => [catch $c r] $r"
}
close $f
exit
