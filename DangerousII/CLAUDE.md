# CLAUDE.md — Relax Dangerous (C64)

The Commodore 64 port of Relax Dangerous, the sequel. Run everything from this directory.
The game it ports is `../../BuildDangerousCPC/DangerousII` (its README, `src/*.asm`); the
engine and tools are the C64 Build Dangerous's (`..`), so `../CLAUDE.md` applies here too:
the CPC's names, row/col for D/E, `hz` for IX, the carry, `hf_cnt`/`rr_cnt`, sprites through
`spr_place`/`spr_hide`, `make test` must pass.

- The build packs the game (`tools/mkprg.py`, `src/unpack.asm`): `build/rd.img` is the
  game as in memory, `build/rd.prg` the file. Low part $0801–$c000 (`data_end`), high part
  from $d000 (sprite frames, then the music from $e000). The tests stop at `start`, unpacked.
- Sprite slots: see README "On the C64" (the conga's dancers share 4-6 with the particles
  and the "?"; Lakis's face 4-7; Tasha 7).
- Local labels (`_x`) are scoped by the last global label: don't put a global label in the
  middle of a routine whose locals are used across it.
- No loading pictures (the user asked, as for the first game).
- Pictures: `tools/art/gen_c64_art.lua` (Aseprite MCP), `docs/art_spec.md`. Music:
  `music/*.txt`; `tools/gen_volcano.py` writes `music/volcano.txt`.
