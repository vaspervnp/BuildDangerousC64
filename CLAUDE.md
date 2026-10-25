# CLAUDE.md — BuildDangerousC64

The Commodore 64 (PAL) port of Build Dangerous. The game it ports is the Amstrad CPC version
in `../BuildDangerousCPC`: its README, `scenario.md` and `src/*.asm` are the reference for
what the game *is*. The rules here are the same, frame for frame; this repo is about how the
C64 does it (README.md, "On the C64").

- `src/*.asm` mirror the CPC's files routine by routine, with the CPC's names and its
  variable names (the tests read them by name). The CPC's D/E (row/col) are the zero-page
  `row`/`col`; its IX hazard pointer is `hz`. Keep a change in step with the CPC's code.
- Watch the carry: Z80 `cp` sets carry for *less than*, 6502 `cmp` for *greater or equal*.
- Routines that call `draw_cell` must not share a loop counter with it: `hazard_find`
  (`hf_cnt`) and `rows_restore` (`rr_cnt`) have their own.
- Sprites are set with `spr_place` / `spr_hide` (video.asm) and written to the VIC by the
  frame interrupt. A whole-screen redraw (`room_change`, `scene_start`, `screen_clear`) must
  take off the sprites it doesn't put back.
- The pictures are painted by `tools/art/gen_c64_art.lua` in Aseprite (MCP; Aseprite runs on
  Windows, paths `\\wsl.localhost\Ubuntu\...`). `docs/art_spec.md` is the contract,
  `make art` checks it. `GFX_DIR=dir make` builds from other pictures.
- `make test` runs the CPC's scripts in headless VICE (`tools/c64run.py`); all must pass.
  `python3 tests/media.py` checks that the disk and the tape boot to the title.
- No loading pictures (the user asked): the disk is one PRG, the tape a boot file and the
  game.
- Music: `music/*.txt` (format in `tools/mkmusic64.py`), played by `src/music.asm` from the
  frame interrupt. The effects take voices through `sid_own` (sound.asm `sid_level`); the
  music never writes an owned voice. N / F1 toggles it (`music_key`); M and both fires stay
  sign-off and pause (the user's choice). `tools/render_music.py` records the tunes (VICE
  real time, not warp: warp records silence).
