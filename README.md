# THE MANOR

A fantasy platformer for **MSX2+** (SCREEN 5, V9958 hardware scrolling) with a built-in level editor, a 5-level campaign (four levels from the
*Il Maniero* ROM plus *La Torre*; 512x512 px levels, vertical scrolling, ladders between floors, arcade-style HUD), two-player co-op on one MSX,
and level sharing over the network: levels made by other players are downloaded from a server through **UNAPI** (UDP).
It runs from a **Yamanooto** cartridge (Konami5/SCC mapper + flash, used for the editor draft, the network settings and the campaign progress).

All on-screen text is in English. Documentation in `docs/` is mostly Italian.

> **Developers / AI assistants:** start from [`docs/TECHNICAL.md`](docs/TECHNICAL.md) - a self-contained technical overview of the project
> (architecture, memory map, conventions, pitfalls, test method, open items).

Art, tiles and the original levels come from *Il Maniero* by **Nicola Brogelli** (used with his permission, see `docs/MANIERO.md`).

---

## 1. Quick start (openMSX)

Everything needed to play is in [`dist/`](dist): `manor.rom` (the game), `unapinet.rom` (UNAPI network driver), `manor.tcl`
(openMSX launcher script), `run_game.bat` / `run_game.sh`, and the level server (`levelserver.py`, `start_server.*`, `adduser.py`, `seedlevels.py`).

Requirements: a recent [openMSX](https://openmsx.org) that includes the `unapinet` extension with the **Panasonic_FS-A1ST** system ROMs (any MSX2+ or turbo R machine works, see below).

### Windows
1. Copy the `dist/` folder somewhere.
2. If `openmsx.exe` is not in the PATH: `set OPENMSX=C:\openMSX\openmsx.exe`.
3. Double-click `run_game.bat` (or `run_game.bat Panasonic_FS-A1ST` from a console; the machine name is optional).

### Linux / macOS
```
cd dist
./run_game.sh                # machine defaults to Panasonic_FS-A1ST
SERVER=1 ./run_game.sh       # also starts the level server in the background
```

### What the launcher does (to start it by hand)
`manor.tcl` is equivalent to:
```
openmsx -machine Panasonic_FS-A1ST -ext unapinet
  (console)  carta unapinet.rom
  (console)  cartb manor.rom -romtype Yamanooto
  (console)  reset
```
- **Slot A must hold `unapinet.rom`.** The BIOS initialises the cartridges in slot order and the game never hands control back, so the UNAPI driver has to start first (otherwise the game says "No UNAPI card"). It is only needed for the network features.
- **Slot B holds `manor.rom` with mapper type `Yamanooto`.** With "auto detect" openMSX picks *Konami with SCC*, which has no flash: saving does not work and the menu shows "NO FLASH".
- The extension `unapinet` (openMSXnet UnapiNet) is the network bridge on the openMSX side.

### Flash persistence
openMSX keeps the Yamanooto flash image on disk (`persistent/roms/<rom name>/`) and it **overrides the ROM file**. `manor.tcl` deletes the image when `manor.rom` is newer than it (this erases the draft, the network settings and the progress). If you replace the ROM by hand and the old game keeps starting, delete that folder.

### Machines
| Machine | Result |
|---|---|
| Panasonic_FS-A1ST (turbo R, V9958) | reference machine, smooth hardware scroll |
| C-BIOS_MSX2+ (V9958) | works |
| MSX2 (V9938), e.g. Philips_NMS_8250 | the editor works, **the campaign is not available** ("The campaign needs an MSX2+") |

---

## 2. Controls

| | |
|---|---|
| Player 1 | cursor keys + SPACE (jump), `N` (action), `M` (use the weapon), or joystick 1 (button A jump, button B action + weapon) |
| Player 2 | joystick 2, or `A` `D` `W` `S` + `Z` (jump) + `X` (action) + `C` (use the weapon) |

Two weapons: the **gun** (long range, uses ammo) and the **whip** (short range, no ammo). The action key switches between them when there is no door or chest
to open; on a joystick press DOWN + button B. The bottom strip shows `AMMO` or `WHIP`. You start with the whip only: the gun is in a chest (campaign levels 2, 4 and 5) and you keep it until you die; then it lies where you
fell and whoever touches it (without one) picks it up. The whip also puts out torches (+10 points each).

In the campaign the exit door opens only with the action key (and the key, if the level has one); without it the game shows THE DOOR IS LOCKED!

ESC leaves a test / goes back. The keyboard controls of both players can be changed in **OPTIONS > REDEFINE KEYS** (saved to flash); the table shows the defaults.

Title menu: **PLAY** (1 PLAYER, 2 PLAYERS), **ONLINE** (PLAY ONLINE, SERVER LEVELS, NETWORK SETTINGS), **CREATE LEVELS**, **OPTIONS** (REDEFINE KEYS, MUSIC, SOUND FX). UP/DOWN and ENTER or SPACE; ESC goes back.

Editor keys (full list: [`docs/EDITOR_KEYS.pdf`](docs/EDITOR_KEYS.pdf)):

| Key | Action | Key | Action |
|---|---|---|---|
| arrows | move the cursor | T | test-play the level |
| SPACE | place the selected tile | S / L | save / reload the draft (flash) |
| X or DEL | erase | C | check that coins and exit are reachable |
| `,` `.` | previous / next tile | SELECT | new level (erases the draft) |
| P | pick the tile under the cursor | U | name the level and publish it (the name must not exist on the server yet) |
| TAB | block list (arrows, ENTER to choose) | D | browse server levels |
| ENTER on an enemy | enemy properties | N | network settings |
| F1 | menu (saves the draft first) | | |

A level must be **cleared by its creator** in test-play before it can be published (`docs/VALIDATION.md`).

---

### Two players over the network
Choose **ONLINE > PLAY ONLINE** on both MSX. Both players connect to the same server
(see below), pick the same room with LEFT/RIGHT (1-9); the first one in is the host and chooses the level, the other starts automatically.
Each machine simulates the whole game and they exchange only the keys (lockstep, 5 frames of input delay). Details: [`docs/COOP.md`](docs/COOP.md).
To try it on one PC: `sh src/tests/run_online.sh` starts the server and two openMSX.

## 3. Level server (UDP, port 9100)

The "service" is a small **UDP** server written in Python (standard library only, Python 3.8+): [`net/server/levelserver.py`](net/server/levelserver.py)
(a ready copy is in `dist/`). It is not HTTP: the game talks UDP through the UNAPI network card.

### Start it
```
cd dist
python levelserver.py                 # only this computer (127.0.0.1)
python levelserver.py 0.0.0.0         # reachable from the LAN / internet (open UDP port 9100)
```
or double-click `start_server.bat` (Windows) / run `./start_server.sh`.

On the first start it creates a `store/` folder with the 5 campaign levels (tall levels, same graphics and HUD as the local game) and the user `testuser` / key `TESTKEY-0123456` (the same values the game ships with in its network settings).

### Create users
```
python adduser.py maria SECRET-1       # user name: max 11 characters, key: max 15
```
Users are stored in `store/users.json`. Limits: levels up to 4096 bytes, 50 levels per user, no moderation.

### Configure the game
Title menu -> **ONLINE** -> **NETWORK SETTINGS** (or **N** in the editor): server `127.0.0.1` (or the address/DNS name of the server), port `9100`, user and key. ENTER saves (to flash).

### Publish and download
1. **CREATE LEVELS**: draw a level (start point and portal are required), **S** to save.
2. **T**: play it and reach the portal ("Cleared! Validated").
3. **U**: publish. The status line shows "Published id N" and the draft is erased from flash.
4. **ONLINE > SERVER LEVELS** (or **D** in the editor): pages of 6 levels; UP/DOWN select, LEFT/RIGHT change page, ENTER downloads and plays. Your editor work is not touched.

Security note: the key travels **in clear text** over UDP; use it only on trusted networks. More in [`docs/PROVA_RETE.md`](docs/PROVA_RETE.md).

### Leaderboards (per level: time, items, lives lost)
Clearing a campaign level shows your time, items and lives lost, sends them to the server and shows your rank and the top table;
**TAB** in the campaign menu opens the leaderboard of the selected level. The server computes the points
(`5000 + 100 per item - 400 per life lost - 5 per second`), keeps each player's (or pair's) best run per level, and keeps separate
boards for solo and pairs (same computer, or online with the partner's name merged automatically). Times are **certified**: the game asks the server for a one-use ticket when a level starts, and the server rejects a result whose time does not match its own clock (no invented times, slow-motion or turbo emulation). Works for campaign and server levels. Optional read-only web page:
`python levelserver.py 0.0.0.0 --http 8080`. Details: [`docs/LEADERBOARD.md`](docs/LEADERBOARD.md).

### Self test
`python net/server/selftest.py` exercises the protocol against a local server (no MSX needed).

---

## 4. Build from source

Needs [sjasmplus](https://github.com/z00m128/sjasmplus) (1.20+); the generators need Python 3 + Pillow.
```
sh src/build.sh
```
produces `src/editor.rom` (the game) and `src/editor_test.rom` (same without the title menu, used by the automated tests).
Copy `src/editor.rom` to `dist/manor.rom` to run it with the launcher.

Regenerating assets (only when changing art/levels): `python tools/gen_tiles.py`, `gen_sprites.py`, `gen_swsprites.py`, `gen_music.py`, `make_levels.py` (see `docs/TECHNICAL.md`, section "Tools").

### Automated tests
`src/tests/*.tcl` are openMSX Tcl scripts. Always run them through the wrapper (it deletes the persistent flash first, otherwise openMSX keeps starting the old ROM):
```
sh src/tests/rt.sh Panasonic_FS-A1ST src/tests/t_tall.tcl
```
(scripts contain absolute paths of the author's machine; adjust the `E:/TEMP/Claude/SAMPRWORLD/repo` prefix in the scripts you run). Never run two batches at the same time.

---

## 5. Repository layout
- `dist/` - ready-to-run files (ROM, launcher, server)
- `src/` - Z80 source (sjasmplus) and `tests/`
- `tools/` - tile, sprite, music and level generators (Python + Pillow); importers from the Il Maniero ROM
- `assets/` - generated tileset, sprites, audio, campaign levels, Il Maniero art
- `net/` - UNAPI bridge driver, level server, test clients and spikes
- `docs/` - technical notes (flash layout, level format, scrolling, sprites, HUD, co-op, audio, validation)

## 6. Status
Verified in openMSX (scripted tests, a bot that cleared *Tower*, now campaign level 5). **Not yet tested on real hardware**: flash timing and 64 KB alignment on the Yamanooto, real UNAPI cards, and the new line-interrupt HUD (IM 2 vector on real machines).
Known open items are listed in `docs/TECHNICAL.md` (section "Open items").
