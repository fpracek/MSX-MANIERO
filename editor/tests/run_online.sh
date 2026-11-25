#!/bin/sh
# due istanze openMSX + server; ROM = editor.rom (con menu). sh editor/tests/run_online.sh
rm -rf "$USERPROFILE/Documents/openMSX/persistent/roms/editor.rom"
cd "$(dirname "$0")/../.."
OM=/e/Dropbox/FAUSTO/SVILUPPI/MSX/EMULATORI/openMSX/openmsx.exe
(cd net/server && python levelserver.py 127.0.0.1 400 >/dev/null 2>&1 &)
sleep 1
for r in host guest; do
  ROOM=${ROOM:-3} ROLE=$r timeout 300 $OM -machine Panasonic_FS-A1ST -ext unapinet -script editor/tests/t_online.tcl >/dev/null 2>&1 &
  sleep 2
done
wait
