# THE MANOR - technical overview (for developers and AI assistants)

This document is meant to be given as context to an AI coding assistant (or read by a new developer) before working on the repository.
It summarises what the project is, how it is built, the non-obvious constraints, and the traps already hit. Details live in `docs/*.md`
(Italian) and in the comments of the sources. Where this document and the code disagree, the code wins.

## 1. What it is
- A platformer for **MSX2+** (V9958) written entirely in **Z80 assembly** (sjasmplus syntax), released as a single **512 KB ROM** for the
  **Yamanooto** cartridge (Konami5-style 8 KB banking + SCC sound chip + flash memory).
- Features: title menu, 5-level campaign (*La Torre* + four levels of the *Il Maniero* ROM, 512x512 px, vertical + horizontal scrolling, ladders), level editor,
  test-play, two-player co-op on one machine, enemy AI with per-enemy properties, SCC music/effects, arcade HUD, and **level sharing over UDP**
  via a UNAPI network card (Python server in `net/server`).
- Rules of the project: **all on-screen text is English**; comments/docs may be Italian. Push to the shared repository only what the owner asks.
- Credits: tiles, palette, sprites and original levels are from *Il Maniero* by Nicola Brogelli (used with permission).

## 2. Hardware and memory model
- Target machines: MSX2+ / turbo R (V9958). A plain MSX2 (V9938) still runs the **editor** with a slower step-scroll fallback, but **not the campaign**
  (tall levels need software sprites + hardware scroll). VDP detection: S#1 ID bits (`detect_vdp` in `ring.asm`, result in `p_ring`).
- Screen: **SCREEN 5**, 256x212 (192 used), 16 colours from a custom palette (`assets/palette.bin`). Tiles are 16x16.
- **CPU memory map** (the game runs with interrupts disabled except during tall-level play, see 5.6):
  - `0000-3FFF` main BIOS ROM (page 0), untouched.
  - `4000-7FFF` page 1 = cartridge, fixed segments 0-1: main code (`editor.asm` and the files it includes), **almost full** (83 bytes free; an `ASSERT` stops the build on overflow - move code to segments 32-62, see 5.1).
  - `8000-BFFF` page 2 = two bank windows: `8000-9FFF` (bank register `0x9000`, constant `BANKW`) and `A000-BFFF` (bank register `0xB000`). Konami5 mapper. Bank value `0x3F` in the `8000` window maps the **SCC** (`SCCMAP`), so any code that switches that window must restore it (the SCC sits at `9800`).
  - `C000-FFFF` RAM (page 3). Stack top `0xF380`.
- **ROM segments (8 KB each)**: 0-1 main code; 2 tile names; **3 engine code (software sprites, scroll, tall levels, HUD, line IRQ) + compiled hero frames**; 4 sprite data (`HEROSEG`); 5, 7, 8 tileset (`tileseg_tab`); 6 campaign levels (`assets/campaign.bin`); 9 network runtime (copied to RAM at boot); 14 HUD font (window 8000); 10-13 and 33-35 compiled sprite frames (`swfr10..13.inc`, `swfr33..35.inc`); 16 network settings flash sector; 24-31 draft flash sector; 32 level summary, level checker, rare notices (~6.2 KB free); 36 menu music (~7 KB free); **37-62 free for new code and data**; 63 must stay unused (its number, 0x3F, written to the 8000 window register maps the SCC). Never put code in 16-31: the game erases those sectors. The ROM is padded to 512 KB; flash sectors must be **64 KB aligned**.
- **Trampolines**: code in segment 3 is entered through trampolines in page 1 (`swspr.asm`: `sw_tr` clobbers A, `seg3_tr` preserves A). **Never call a trampoline from inside segment 3 code** (the window would be unmapped): call the `_i` routines directly.
- **Key RAM map** (all defined as `equ`s, grep them): `HS0/HS1` 0xC720 (saved hero states), `PXV` 0xC760 (engine variables, 160 bytes, free space at +0x9B..), `MAP` 0xC000 (12 rows, **stride 128**), `V` 0xC800 (src/game variables), `P` 0xC840 (15-byte VDP command parameter table), `ENT` 0xCA00 (enemies), `FBUF` 0xCC00, `SWO/SWOK/SWX/SWY` 0xCD00.. (software sprite object list), `REC` 0xD000 (draft record), `BIG` 0xD800 (tall level, 32 rows x 64 cols), `TXBUF/RXBUF` 0xE000/E100, `SETREC` 0xE200, `NETRT` 0xE400, IM 2 vector table 0xEC00-0xED00 and ISR at 0xEDED.

## 3. Source layout (`src/`)
| File | Role |
|---|---|
| `editor.asm` | entry point, boot, VDP primitives (`wrreg`, `vdp_wait`, `vdp_cmd`, `vram_w*`, `vei`), editor loop, segment layout |
| `menu.asm`, `campaign.asm` | title menu, campaign list/progress |
| `o_type` (`editor.asm`) | typewriter text for the story cards (`story.asm`, segment 2, entered with `k2c`; `st_ls`): one character per frame, spaces do not wait, SPACE prints the rest at once (`ty_skip`, reset by `st_clr`, which also fades the empty page in first) |
| `fade.asm` | screen-to-screen fades (segment 15). `scr_new` (page 1) fades the current screen out, clears the page and leaves a pending fade-in that `edge` performs while the new screen polls keyboard row 7; `fade_out` / `fade_in` do one direction. Brightness in `pal_lv` (also updated by the game's `pal_i`). Screens that use `scr_new` must poll row 7 with `edge` in their wait loop |
| `keys.asm` | REDEFINE KEYS menu item (segment 2, window 8000, entered with `k2c`): columns 1UP / 2UP, `1` / `2` picks the player, then the 7 controls are asked in turn (a key already used by the other player or by an earlier control is ignored; ESC cancels, ESC again leaves). Keyboard controls live in `KMAP` / `KMAP2` (RAM 0xEDC4 / 0xEDD4: 8 pairs row / mask for bits 0-7 of `p_in1` / `p_in2`), read by `kb_map` from `read_inputs` (`coop.asm`) every frame; joysticks stay active. Saved in the flash settings record: `SETREC+0x54` (player 1), `SETREC+0x64` = `'L'`, `SETREC+0x65` (player 2); `kr_boot` (from `cp_load`) loads them or the defaults (P1 SPACE, N, M, arrows; P2 Z, X, C, A W S D). `SETREC+0x75` / `0x76` = MUSIC / SOUND FX (`o_mus` / `o_sfx`, copied into `s_on` / `x_on` by `snd_init` / `sfx_play`), marker `'M'`. `ns_save` keeps those bytes |
| `menu.asm`, `menu2.asm` | title menu. `menu.asm` (page 1) only runs the per-frame loop (scrolling line `mq_t3`, then `mn_step` in segment 2 via `k2c`) and the actions returned in `mn_act` (campaign, editor, server levels, network settings, keys, save options). `menu2.asm` (segment 2): menu tables `mn_tab` (parent, item count, title x, title, items: type, argument, text), navigation (ENTER/SPACE, ESC or BACK to the parent menu, cursor restored), drawing. Menus: PLAY (1 / 2 players), ONLINE (PLAY ONLINE, SERVER LEVELS > 1 / 2 players, NETWORK SETTINGS), CREATE LEVELS, OPTIONS (REDEFINE KEYS, MUSIC, SOUND FX: saved to flash when leaving OPTIONS). Items that start a game set `p_two` / `o_net` |
| `summary.asm` | end-of-level summary in arcade style (segment 32, entered with `fx32` (page 1) from `sum_main` in `bullets.asm`; also `mx_scores` for the title menu): real scores (`h_sc1`/`h_hi`/`h_sc2`), tile icons copied with LMMM, coins taken/total (`bm_tot`, set by `bm_init`), PERFECT +1000, LIFE/AMMO/KEY bar |
| `arcdraw.asm`, `arcfont.inc` | 80s arcade font of the title menu, the campaign list and the level summary (segment 15): `print_char` uses it while `pa_on` != 0 (colour ramp per glyph row, bit 7 = double size); the menu and `marquee.asm` set it and clear it after printing. The menu title is a pre-drawn outlined bitmap (`titlebmp.inc`, segment 2, copied to VRAM by `mn_draw`); `PUSH SPACE KEY` blinks from `marquee.asm` |
| `blocks.asm`, `props.asm`, `swprops.asm` | tile behaviours, enemy property editor (`swprops.asm` lives in segment 14) |
| `ai.asm`, `swai.asm` | extended enemy AI (sentry, climber, leader, follower): `gob_update` -> `gb_ext` -> `ai_i` (seg 3) -> `ai_x` (seg 15, `ai.asm`, entered through `ai_s14` in `bullets.asm`); result in `ai_r` |
| `play.asm`, `coop.asm` | test-play loop, physics, collisions, two-player state (`HS0/HS1`, `p_two`) |
| `enemy.asm` | enemy AI (goblin, bat, soldier...), spawn, hit tests (`ENT`, `ENP`) |
| `gun.asm` (page 1) | owning the gun: the game starts with the whip only. `wp_has` (0xE3B7, bit per player) is set by the `T_CHGUN` chest (`gun_chest`, from `ch_open`) or by touching a dropped gun (`T_GUN`, `gun_pick` from `t_pick`), cleared at power-on, first score init and game over. `gun_drop` (from `play_physics`, just before `respawn_hero`) leaves `T_GUN` in the death cell or the first empty cell up to 3 rows above; off the map the hero keeps it. `wp_init` (from `view_geo_i`) puts the gun in the hand of whoever owns it, `wp_got` gates `wp_tg` |
| `bullets.asm` (segment 14) | gun and whip: both use the player's `BUL` entry and software object 10/11 (bit 1 of the direction byte = whip, `wh_x`). `wp_tg` switches weapon, called by `ch_hero` (`chests.asm`) when the action key finds nothing to open. An extended whip puts out lit torches in its cell or the one above (`wh_torch` in `blocks.asm`: `T_TORCHOFF`, +10). Segment 14 is full (5 bytes free); see 5.1 for the others |
| `cstbar.asm` | disguise time bar (segment 15, entered from `hud.asm` with `b15s`): while `p_cst` is non-zero the AMMO/WHIP area shows COP + a bar (2 px every 32 frames, red in the last ~2 s); `cb_tick` asks for a redraw only when the width changes. Test: `t_cstbar.tcl` |
| `killcoin.asm` | coin left by a killed enemy (segment 15): `tpk_kill` turns the `ENT` entry into type 3 (`E_COIN`), `cn_tick` (from `bm_tick`) does bounce, pickup, expiry and overrides its `SWO` entry. Code that scans `ENT` for live enemies must accept types 1-2 only |
| `ring.asm`, `scroll.asm` | V9958 hardware scroll (R#26/R#27) with a 256 px **ring buffer**; V9938 fallback; tile blitting (`blit_cell`) |
| `swspr.asm`, `swengine.asm` | **software sprites with triple buffer** (see 5.2); main play loop `pl_sw`; trampolines |
| `swcam.asm`, `swreach.asm` | group camera for two players; reachability model of the level checker (segment 32, entered with `fx32` from `reach.asm`) |
| `msg32.asm` | rarely used notices (segment 32): `cp_gate_x` LOCKED campaign level (result in C), `err_msg_x` network error texts |
| `tall.asm` | tall levels: vertical window over a 32-row level (see 5.3) |
| `hud.asm`, `hudfont.inc` | arcade HUD strips, scores (BCD), lives |
| `irq.asm` | line interrupt that keeps the HUD still (see 5.6) |
| `audio.asm` | SCC music and effects |
| `menumus.asm` | Menu music (SCC), segment 36 |
| `reach.asm` | "C" check: are all coins/exit reachable |
| `draft.asm`, `publish.asm`, `netset.asm`, `netui.asm`, `netpub.asm` | flash draft/settings, UNAPI client, publish/browse UI |
| `swfr10..13.inc`, `swfr33..35.inc`, `swhero.inc`, `swtab.inc` | **generated** compiled sprite frames (do not edit; `tools/gen_swsprites.py`) |

## 4. Data formats
- **Level blob v1** (`docs/LEVEL.md`): header (`LV`, version, w, h, start, theme, title[16], n_ent), enemy property records (8 bytes), RLE tile map, CRC16-CCITT-FALSE. `h = 32` means a **tall level** (RLE of 64x32 tiles). Tile ids 0-127 (`assets/tilenames.inc`, `tileset.inc`).
- **Flash layout** (`docs/FLASH.md`): SET sector (network settings, 128-byte append-only records, last valid wins, includes campaign progress bits, keys and sound options) and DRAFT sector (level draft that survives for days; erased after publishing).
- **UDP protocol** (documented at the top of `net/server/levelserver.py`): LIST, GET, PUTBEG/PUTCHK/PUTEND, JOIN/INPUT/PING (online play), START/SCORE/TOP (leaderboards, `scores.py`); every reply = request code | 0x80, status byte (0 ok, 1 auth, 2 format, 3 too large ...). Levels are opaque blobs ending with CRC16.
- **Il Maniero ROM levels**: 64x64 u16 tile maps (8 px tiles) were extracted from the original 1 MB ASCII16 ROM (`assets/maniero/rom/`) and re-gridded to 32x32 cells of 16 px (`tools/import_rom_levels.py` -> `levels_rom.json`, `tools/make_tall.py` -> blobs/previews). Enemies were read from the original's RAM tables. Details: `docs/CAMPAIGN.md`, `docs/MANIERO.md`.

## 5. Design decisions and constraints worth knowing

### 5.1 Page-1 space and segment 3
Page 1 (83 bytes free) and segment 3 (45 bytes free) are nearly full: keep them for code that runs every frame. Segment 14 has 38 bytes left, 15 ~380 bytes, 2 ~350 bytes (measured on the 26/12/2026 build). New rarely used code goes to **segments 32-62** (see the end of `editor.asm`), entered with `fx32` (page 1, returns to the bank in `pc_bk`) or like segments 14/15 (`b14c`, `b15c` in `hud.asm`). The network module was moved to segment 9 for the same reason. Every segment has an `ASSERT` in `editor.asm`: when one fails the build stops and that segment overflowed; relocate, do not shrink blindly.

### 5.2 Software sprites, triple buffer (`docs/SWSPRITES.md`)
Hardware sprites (8 per line, 1 colour per line per sprite) cannot render the Il Maniero characters, so the hero, player 2 and the enemies are **compiled Z80 code** that writes only the opaque pixels directly to VRAM (generated frames in `swfr*.inc`; each frame has ~16 VRAM address pairs). VRAM pages: 0-2 = three views (256 px rings), 3 = **master** (tiles of the level; HUD strips at lines 176-191). Each frame: erase the old sprite in the view being prepared (HMMM from master), draw the new one, show it at the next vblank (`sw_show`). Software sprites exist only on V9958. In tall levels the ring is 192 lines high, so sprites crossing the seam are drawn through the work area and copied in two parts.

### 5.3 Tall levels and continuous vertical scroll (`docs/TALL.md`)
The whole level (32 rows) lives in `BIG`; the game logic (physics, enemies) works on `MAP`, a 12-row window starting at `p_cr` that follows the camera
with 2 rows of hysteresis (no redraw: MAP <- BIG, rebased y). The **picture** is drawn from `BIG`: master and the 3 views are **vertical rings of 192
lines** (level row k -> slot k mod 12), the camera Y (`p_camy`) moves one pixel at a time and the line interrupt shows ring line `camY mod 192`
(a second event restarts the ring at the seam; lines 0-1 are mirrored at 192-193). Only the entering tile row is drawn/copied, nothing is moved.
Key files: `vscroll.asm`, `tall.asm`, `ring.asm` (`tf_t`), `irq.asm`, `swengine.asm` (hooks, seam-splitting `sx_do`/`sd_cmd`).

### 5.4 HUD
Screen = 8 lines HUD (1UP/HI/2UP) + 176 game lines (11 tile rows) + 8 lines HUD (LIFE/AMMO/KEY). The two strips live in page 0 lines 196-211 and are drawn once
(only changed glyphs are redrawn); the interrupt shows them with R#23 = 196 / 20. Scores are 3-byte BCD (coin 10, gem 50, key 100, kill 50, win 1000), 3 lives per level.

### 5.5 Physics / level-design numbers
Max jump ~33 px (`JUMPV` = -0x3A0, gravity 0x30: a held jump climbs a 2-tile step, not a 3-tile one; releasing early gives ~14-20 px); head-bump against ceilings; keys at platform y+1; ladders; one-way platforms. The level checker (`swreach.asm`, `tools/make_levels.py`) models these rules; the campaign levels are verified with it.

### 5.6 Line interrupt for a fixed HUD (`irq.asm`)
R#26/R#27/R#23 scroll the whole screen, so the HUD used to be re-copied every frame. Now an **IM 2** ISR runs four times per frame (`isr_ev` table: line 8 = game scroll X/Y + page R#2; seam restart; line 184 = bottom HUD; line 191 = top HUD of the next frame). **The line compare of R#19 is against (display line + R#23)**, so every event programs R#19 = its line + the R#23 it just wrote. Only the line interrupt is enabled (IE0 off, vblank is still polled via S#0).
Rules that make it safe - **do not break them**:
1. Every pair of bytes written to port `0x99` in normal code is wrapped in `di` ... `call vei` (`vei` re-enables interrupts only if `irq_on`). Use the existing primitives (`wrreg`, `vdp_cmd`, `vram_w`, ...).
2. `vdp_wait` sets R#15 = 2 once and the ISR restores R#15 from the variable `vdp_r15` after reading S#1.
3. The compiled sprite frames contain hundreds of unprotected address pairs; the ISR inspects the interrupted PC (`sw_inframe`) and, if it is between the two `out`s of a pair, resets the VDP latch (this consumes the vblank flag, remembered in `isr_vb` and honoured by `sw_vwait`) and re-sends the first byte (register E) on exit. This depends on the exact code pattern emitted by `tools/gen_swsprites.py` (`ld a,e : add a,N : ld e,a : out (0x99),a : ld a,d : adc a,0 : ld d,a : out (0x99),a`).
4. Active only in tall levels (`irq_start` in `play_init`, `irq_stop` in `play_end`).
Only verified in openMSX so far; on real hardware the IM 2 vector comes from the data bus (the table is filled with the same byte for this reason).

## 6. Tools (`tools/`)
`gen_tiles.py`, `gen_maniero.py` (tileset/palette from the Il Maniero art), `gen_sprites.py`, `gen_swsprites.py` (compiled frames), `gen_music.py` (SCC data), `gen_hudfont.py`, `gen_arcfont.py` (menu font and title bitmap from `assets/maniero/src/arcade_font1.png`), `import_rom_levels.py`, `make_tall.py`, `make_levels.py` (builds `assets/campaign.bin` after running the planner/validator), `level.py`, `showlevel.py`, `mk_settings.py`. Python 3 + Pillow. Generated files are committed.
`tools/Creator/` is a Windows level editor (C#, .NET 4.7.2): it edits `assets/levels/*.lvl` (flat 128x12 and tall 64x32), the campaign
(`assets/campaign.bin` + `cp_n` in `src/campaign.asm`), checks levels with the same rules as `make_levels.py` and test-plays a level in openMSX by
patching segment 6 of `dist/manor.rom` (no rebuild). See `tools/Creator/README.md`. Note: `make_levels.py` overwrites the files it generates.

## 7. Build, run, test
- Build: `sh src/build.sh` (sjasmplus) -> `src/editor.rom` and `src/editor_test.rom`. Release copy: `dist/manor.rom`.
- Run: see `README.md` (openMSX, Yamanooto mapper type, UNAPI driver in slot A). Server: `dist/levelserver.py`.
- Tests: `src/tests/*.tcl` (openMSX scripts). **Always** run through `sh src/tests/rt.sh <machine> <script>` from the repository root: it deletes the persistent flash image, otherwise openMSX silently keeps running the previous ROM. Never run two batches concurrently. The scripts hard-code the author's paths (`E:/TEMP/Claude/SAMPRWORLD/repo`); change the prefix.
- `DEVBUILD` (editor key `V` = validate without playing) is 1 only with `-DTESTBUILD`. When the number of campaign levels changes, update `cp_n` (`campaign.asm`; the last level is the one that triggers the ending), the chapter cards (`storytext.inc`) and `CAMPAIGN_LEVELS` in both copies of `levelserver.py`.
- `t_finale.tcl` checks list title, chapter card, music and ending of each campaign level; `t_vkey.tcl` the `V` key. They take ROM and paths from environment variables.
- Useful scripts: `t_tall.tcl`, `t_tall2.tcl` (2 players), `t_tall3.tcl` (lives/game over), `t_coin.tcl`, `t_campbot.tcl` (bot following the planner; `TALL=1 LEVEL=4`), `t_frames.tcl`/`t_perf.tcl` (frame timing), `t_prof*.tcl` (PC-sampling profiler), `t_climb*.tcl`.
- Handy openMSX debugging: `debug read memory`, `debug read_block VRAM`, `machine_info VDP_msx_y_pos`, `debug set_bp`. `screenshot` is fine for static checks, but with `set throttle off` it can return a stale frame: set `throttle on` a couple of seconds before taking it.

## 8. Traps already hit (read before editing)
- **JR out of range** is the most common assembly error; use `jp` in big routines. Position-independent code (the ISR is copied to RAM) must keep relative jumps only.
- Routines clobber registers unexpectedly (`sw_tr` zeroes A, `hero_save(p_cur)` is wrong in 2P because the active block is the leader).
- `RESB`/`.sym` can be stale; regenerate symbols with `sjasmplus --sym=file editor.asm`.
- A flash sector write needs 64 KB alignment; openMSX persists the flash and overrides the ROM (see above).
- Tests passing in openMSX do not prove real-hardware timing (flash, VDP command speed, IM 2 vector).
- `screenshot` and `after time` jitter: take several samples for timing-sensitive checks.

## 9. Open items
- **Leaderboard and the level summary.** `lb_i` (`hud.asm`) calls the score module twice after a win: action 3 sends the run silently *before* the summary (the server allows only ~8 s more than the play time), action 0 shows the outcome after it. The module stays in `REC` (0xD000) in between and is **not** reloaded, because the outcome lives in its variables: nothing may write to `REC` during the summary. Checked with `t_finale.tcl` (`SUMWAIT=25`).
- The scripted bot completed *Tower* only (before the levels were retouched with the Creator); the other levels were never completed by it. The planner said they are reachable, but `make_levels.py` no longer reproduces the current maps: **do not re-run it**, it overwrites them.
- Gun and whip need software sprites (V9958); the ammo pool is shared by both players.
- Tall levels: an enemy outside the window is parked and stands still until it comes back; only 4 can be parked, further ones respawn at their start position (`tpark.asm`).
- Online play (lockstep over the server relay, `netonline.asm`) works between two openMSX on one PC; not tried over the internet. No automatic rejoin after a drop.
- No complete test on real hardware is documented (Yamanooto flash timing, UNAPI cards, line-interrupt HUD). `issue/issue1.0.jpg` is a photo of the result screen at "Sending your score..." (that text no longer exists: the run is now sent before the summary, with a blank screen); the problem it reports still has to be described.
- The ROM ships with development credentials (`assets/settings_dev.bin`, segment 16): replace them before a public release.
- The gun chest is only in campaign levels 2, 4 and 5.
- The level server has no replay validation and sends the key in clear text (`docs/VALIDATION.md`).

## 10. Working agreements
- On-screen strings in English; keep the style of nearby comments (Italian is fine).
- Prefer adding code in segments 32-62; keep page 1 free and segment 3 for per-frame code.
- After changing `src/` copy the release ROM to `dist/manor.rom` and re-run the tall-level tests (`t_tall*.tcl`) and, for engine changes, `t_play.tcl`.
