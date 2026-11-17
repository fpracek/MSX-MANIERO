# IL MANIERO launcher script for openMSX (loaded with -script).
# Slot A = UnapiNet driver, slot B = game (Yamanooto mapper: flash for draft/settings/progress).
set d [file dirname [file normalize [info script]]]
set rom $d/maniero.rom

# openMSX keeps the Yamanooto flash image on disk (persistent/roms/<romname>/<romname>.SRAM) and it
# OVERRIDES the ROM file: after updating maniero.rom the old game would keep starting.
# If the ROM is newer than the saved flash image, drop the image (this erases draft and progress).
# user-data folder of openMSX: Windows Documents/openMSX, Linux ~/.openMSX, macOS ~/Library/Preferences/openMSX
set home [expr {[info exists ::env(USERPROFILE)] ? $::env(USERPROFILE) : $::env(HOME)}]
set cands {}
if {[info exists ::env(OPENMSX_USER_DATA)]} { lappend cands $::env(OPENMSX_USER_DATA) }
lappend cands [file join $home Documents openMSX] [file join $home .openMSX] [file join $home Library Preferences openMSX]
foreach ud $cands {
    set sram [file join $ud persistent roms [file tail $rom] "[file tail $rom].SRAM"]
    if {[file exists $sram] && [file mtime $rom] > [file mtime $sram]} {
        file delete -force [file dirname $sram]
        puts "maniero.rom is newer than the saved flash: flash image reset (draft/progress cleared)"
    }
}

carta $d/unapinet.rom
cartb $rom -romtype Yamanooto
reset
