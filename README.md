# Build Dangerous — Commodore 64

The Commodore 64 (PAL) version of **Build Dangerous**, the comedy hazard-inspection game of
the Amstrad CPC ([../BuildDangerousCPC](../BuildDangerousCPC)), written in 6510 assembly
(64tass).

Inspector Thanos — immortal, deadpan, running out of contract renewals — has to sweep every
room of a building before the owner cuts the ribbon. Disarming a trap means setting it off.
The real mistake is a **Miss**: signing off a room with a trap still live in it. The story,
the six buildings, the traps and the scoring are in [scenario.md](scenario.md) and the CPC
version's README and manual.

Bilingual: **English (default) and Greek**, L on the title screen.

The sequel, **Relax Dangerous**, is in [DangerousII](DangerousII) (its own Makefile and
README).

**Player's manual:** [English](docs/MANUAL.md) ([PDF](docs/MANUAL.pdf)) ·
[Ελληνικά](docs/MANUAL_GR.md) ([PDF](docs/MANUAL_GR.pdf))

![Screenshots from VICE](docs/screenshots.png)

## Running

```bash
make            # build/bd.d64 (disk) and build/bd.tap (tape)
make run        # x64sc with the disk autostarted
```

On a C64 or in an emulator: `LOAD"BD",8` (or `LOAD"*",8`) and `RUN`. One file, no loading
pictures: the title comes up as soon as the game is in (about a minute and a half on a
stock 1541).

On cassette, `build/bd.tap`: `LOAD` and `RUN` (or SHIFT+RUN/STOP). A small boot file loads
at the KERNAL's speed, then the turbo loader of the C64 Vrouves reads the game (about two
minutes in all, the border flickering with the bits). A red border: a block did not load;
wind back a little and PLAY.

## Controls

| Action | Keyboard | Joystick (port 2 or 1) |
|---|---|---|
| Move | Cursor keys (SHIFT for up/left) or Q A O P | Stick |
| Jump (on a floor; left/right steer it) | Up | Up |
| Duck (while held) | Down | Down |
| Stairs (at the foot / top) | Up / Down; on a flight left/right follow it | Stick |
| Set off a trap | SPACE | Fire |
| Sign off the room | M | Fire 2 (port 2, a two-button stick or pad) |
| Answer Tasha | Up / Down, SPACE | Stick, Fire |
| Pause | RUN/STOP | Fire + Fire 2 together |
| Leave (at the exit door) | Up | Up |
| Language (title) | L | — |
| Music on / off (any time) | N or F1 | — |
| Start / skip a scene / continue | SPACE | Fire |

## The game

Everything about the rules is the CPC's, frame for frame: the same movement (walk, fall,
jump, duck, stairs, escalators, ladders), the twelve traps and their vignettes, sign-off and
Misses, the clock, Tasha's phone calls, Bambis the nephew, the workers and their tools, the
owner who re-arms traps, the blackouts, the hints and the sixth sense, the outdoor scenes,
the campaign, the score, the endings. The same building and room files
(`assets/buildings`, `assets/rooms`) and texts (`assets/text/strings.txt`; only the key
names changed: STOP for ESC). Even the random numbers are the CPC's (the same xorshift,
called as often), so the CPC's test scripts run on the C64 build unchanged and pass.

## On the C64

- **A multicolour character screen.** The CPC's room is 40 × 25 cells of 8 × 8 tiles, so on
  the C64 a cell is a character and a tile is a character: drawing the room is writing
  characters and colours. A cell shows black (the background, which the trap effects flash),
  the building's wall colour ($d022, a colour per building as on the CPC), orange ($d023)
  and a colour of its own (colour RAM). During a blackout the wall goes dark blue and orange
  black: only the cells' own colours still show.
- **Hazards are characters made on the fly** (`src/hazards.asm`): the overlay laid over the
  tile under it, one character per hazard of the room (`CH_HAZARD` on).
- **Everyone who moves is a hardware sprite**, multicolour (black and a skin colour shared,
  a colour of each frame's own): Thanos and his vignette frames (0), Bambis (1), the worker or
  the owner (2), the thrown tool (3), the two particles of a vignette (4, 5), the "?" of the
  sixth sense (6); in a phone call Tasha's face is sprites 4-7, and in the outdoor scenes the
  six actors are sprites 0-5. No multiplexer is needed: there are never more than eight.
  Where the CPC redrew the background under a sprite, the C64 just moves the sprite.
- **Text is hires characters** (the font is 56 glyphs, Latin and Greek capitals); the
  double-size words of the endings are made into characters as they are printed.
- **Music, written for the SID** (`music/*.txt`, compiled by `tools/mkmusic64.py`, played
  by `src/music.asm` from the frame interrupt: the player of the C64 Vrouves). The CPC had
  only jingles; the C64 has a title tune, a theme for every building - a whistled tune for
  Sunny Vale, bossa muzak in the Mall, a lounge waltz in the Grand Hotel, an uneasy organ
  over a heart monitor in the Hospital, hard rock in Hard Knock, brass for the Skyscraper
  finale - a fanfare and a sad trombone for the outdoor endings, a funeral march for the
  game over and the title's march in triumph for the ending. Three voices: melody, bass
  through the filter, drums and arpeggio chords. N or F1 turns it off and on; it is quiet
  in the outdoor scenes (the crowd, the speeches), while paused, and in a blackout (the
  power is off). Which building plays which tune: `music <name>` in `assets/buildings/*.txt`.
- **Sound effects: the CPC's, on the SID** (`src/sound.asm`). With the music playing they
  borrow voice 3 while they sound (the drums and chords), with it off they have all three
  voices, as on the CPC. The same step lists (AY tone
  periods, noise, volumes, slides and decays), turned into SID registers as they are
  written; the AY's volume steps become envelope sustain levels.
- **The screen shake** of the vignettes is the vertical scroll; the background flashes are
  $d021.

Memory: code and data $0801-$9c58 (13K code), variables in the zero page and $0200-$07ff,
screen $c000, character set $c800, sprite frames $d000 on (under the I/O and the KERNAL,
both switched out: $01 = $35).

## The pictures

Redrawn for the C64 in Aseprite (through its MCP): `tools/art/gen_c64_art.lua` paints every
sheet from letter grids and saves `assets/gfx/*.aseprite` (the sources) and `*.png` (what the
build reads). [docs/art_spec.md](docs/art_spec.md) is the contract: sizes, frame orders and
the C64's colour rules, which `make art` (`tools/c64gfx.py check`) enforces.

## Building and testing

Requirements: `64tass`, VICE (`x64sc`, `c1541`), Python 3 with Pillow.

```bash
make test
```

runs every script in `tests/` — the CPC version's harness scripts, unchanged — on the real
game in a headless x64sc, driven through its binary monitor (`tools/c64run.py`,
`tests/vice.py`): it holds keys (through `test_kb` / `test_jf`, read instead of the hardware
when `test_mode` is set), counts passes of the main loop, checks variables by name and saves
screenshots to `build/shots/`. 22 scripts, about 800 checks plus the planned clean runs
through all six buildings (`tests/route_*.txt`, from `tools/route.py`). `python3
tests/media.py` loads the disk and the tape like a user would and checks that the title
comes up. `python3 tools/render_music.py` records every tune from VICE to
`build/music/*.wav`. `make shots` stages the manuals' scenes in VICE (the test scripts and
`docs/shots_*.txt`, `tools/screenshots.py`) into `docs/img/`; `make manuals` turns
`docs/MANUAL*.md` into PDFs (`tools/mkmanual.py`, the CPC version's; needs `markdown` and
`fpdf2`).

| Path | Contents |
|---|---|
| `src/` | 6510 source (64tass). `main.asm` includes everything; a file per CPC file. |
| `assets/gfx/` | The C64 pictures (`.aseprite` sources, `.png` exports). |
| `assets/buildings/`, `assets/rooms/`, `assets/text/`, `assets/title.txt` | The CPC version's data. |
| `tools/c64gfx.py` | Pictures → characters, overlays and sprites; buildings, rooms, texts → asm. |
| `tools/c64run.py` | The test runner. |
| `tools/route.py` | The CPC's route planner (clean runs as test scripts). |
| `music/`, `tools/mkmusic64.py`, `src/music.asm` | The SID music (from the C64 Vrouves' player). |
| `tools/mktap.py`, `src/tapeboot.asm`, `src/tape.asm` | The cassette (from the C64 Vrouves). |
