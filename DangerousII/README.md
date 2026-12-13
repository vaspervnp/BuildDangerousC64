# Dangerous II: Relax Dangerous — Commodore 64

The Commodore 64 (PAL) version of **Relax Dangerous**, the sequel to Build Dangerous, from
the Amstrad CPC ([../../BuildDangerousCPC/DangerousII](../../BuildDangerousCPC/DangerousII)),
in 6510 assembly (64tass). Built on the C64 Build Dangerous ([..](..)): its engine, tools
and test harness, with the sequel's changes ported routine by routine.

Inspector Thanos is on holiday, sworn not to work: an airport, a cruise ship, an all-in
hotel, a pharaoh's tomb, a ski resort and a volcano. The traps are still there, and he still
can't leave them alone — but Tasha mustn't see him at it. The story and the rules are the
CPC version's (its README and manual).

Bilingual: **English (default) and Greek**, L on the title screen.

Manuals: [English](docs/MANUAL.md) ([PDF](docs/MANUAL.pdf)) and
[Ελληνικά](docs/MANUAL_GR.md) ([PDF](docs/MANUAL_GR.pdf)), with screenshots from VICE.

## Running

```bash
make            # build/rd.d64 (disk) and build/rd.tap (tape)
make run        # x64sc with the disk autostarted
```

`LOAD"RD",8` (or `LOAD"*",8`) and `RUN`. One file, no loading pictures: the title comes up
as soon as it is in. On cassette, `build/rd.tap`: `LOAD` and `RUN`; a boot file at the
KERNAL's speed, then the C64 Vrouves' turbo loader reads the game.

## Controls

| Action | Keyboard | Joystick (port 2 or 1) |
|---|---|---|
| Move | Cursor keys (SHIFT for up/left) or Q A O P | Stick |
| Jump / duck / stairs | Up / Down | Up / Down |
| Set off a trap, pick something up | SPACE | Fire |
| Send the room's postcard (sign it off) | M | Fire 2 |
| Answer Lakis | Up / Down, SPACE | Stick, Fire |
| Pause | RUN/STOP | Fire + Fire 2 together |
| Leave (at the exit door) | Up | Up |
| Language (title) | L | — |
| Music on / off (any time) | S (the CPC's), N or F1 | — |
| Start / hurry the finale / continue | SPACE | Fire |

## The game

Everything about the rules is the CPC's, frame for frame: Tasha wandering from room to room
(and the flip-flops before she walks in), ice creams as alibis, Lakis on the phone and his
bandages, the siesta, the ship's rolls and the volcano's quakes, the conga line and Mrs
Eternia on skis, the avalanches, the Pharaoh's curse and his old traps, the timeshare,
baggage belts, ice, lava, the cork, the finale round the world, the wedding and the twist.
The same building and room files, the same texts (two pages, as on the CPC), the same random
numbers, called as often: the CPC's test scripts run on the C64 build, a few lines translated
(the walls' colour is `wall_colour`, not a CPC ink; the music test is the C64's own).

## On the C64

What the first game's C64 version does ([../README.md](../README.md), "On the C64"), plus:

- **Packed.** The sequel doesn't fit in one load under $c000, so the file is the game
  packed (`tools/mkprg.py`, the C64 Vrouves' LZ packer `tools/lz.py`) behind a small
  unpacker (`src/unpack.asm`): it unpacks the sprite frames straight into the VIC bank at
  $d000 and the music above them ($e000 on), moves the rest up out of the way and unpacks it
  in place to $0801 (the packer checks it never overtakes itself). Two seconds, then the
  title.
- **The text is packed** as on the CPC (byte pairs, `pack_text`), unpacked a string at a
  time into a buffer (`src/text.asm`); 124 tiles, so the font and the trap characters sit
  higher in the character set.
- **Sprites:** Thanos 0, Bambis 1, the fun team (or Don Mustachio) 2, what they throw — or
  the barrel, snowball or lump of lava that comes loose — 3, a trap's particles 4-5, the "?"
  6, Tasha 7. Lakis's face on the phone is 4-7 (Tasha is drawn again when he hangs up); his
  bandages are characters in front of it (the sprites go behind the characters while it is
  up). The conga's three dancers, or Mrs Eternia, are 4-6: while they dance the "?" is not
  shown and a trap's particles are left out. In the outdoor scenes the eight actors are the
  eight sprites.
- **The ship leans** by scrolling the picture sideways in 38 columns ($d016; the CPC moved
  its CRTC's sync). The curse turns the walls purple, the siesta dims them (dark grey, and
  brown for the orange).
- **Thanos's big face** at the wedding is his sprite frame drawn in characters, four by two
  a pixel, and the smile one of them.
- **Music for the SID:** the CPC's tunes, arranged for three voices (`music/*.txt`,
  `tools/mkmusic64.py`): a calypso for the title, lounge at the airport, *Drunken Sailor*
  on the ship, *La Cucaracha* at the hotel, the tomb's snake charmer, *The Blue Danube* on
  the ice, *In the Hall of the Mountain King* faster and faster in the volcano, the *Bridal
  Chorus* at the wedding; the first game's fanfare, trombone and funeral march. Like the
  CPC's, it hurries through the last half minute of a stop and stops for the siesta.
  `tools/gen_volcano.py` writes the volcano's.

## The pictures

Redrawn for the C64 in Aseprite (MCP): `tools/art/gen_c64_art.lua`, the contract in
[docs/art_spec.md](docs/art_spec.md), checked by `make art`.

## Building and testing

```bash
make test       # every tests/*.txt in headless VICE (tools/c64run.py)
python3 tests/media.py   # the disk and the tape boot to the title
make shots      # the manuals' screenshots (docs/shots.txt, tools/shots.py), both languages
make manuals    # docs/MANUAL.pdf, docs/MANUAL_GR.pdf (pip install markdown fpdf2)
make video      # build/video: five minutes of it, in English and in Greek, 1920x1080, with sound
```

`make video`: `build/video/relax_dangerous_en.mp4` and `relax_dangerous_gr.mp4`, five minutes
each, and not a word about how it ends. As on the CPC, each is cut from a whole game that plays
itself: `tools/play.py` (the CPC's, driving VICE through its monitor) plans its way round with
`tools/route.py`, waits for Tasha to look away, jumps, ducks, advises Lakis, and lets the funny
things go wrong once each. It takes every frame's picture at the frame interrupt, and VICE's
reSID records the sound beside it, in step with the emulation (VICE at its own speed: warp
records silence). `tools/video.py` makes the cuts listed in `videos/trip_en.txt` and
`videos/trip_gr.txt`, by frame number; they go with this version of the game, and have to be
found again after changing it (`video.py ... --sheet` shows them at a glance).

The tests run the packed file: they stop at the game's `start`, once it is unpacked.
