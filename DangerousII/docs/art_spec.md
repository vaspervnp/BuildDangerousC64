# C64 art: what the pictures must be

Every picture of the C64 version is painted in Aseprite by `tools/art/gen_c64_art.lua`
(run through the Aseprite MCP) and saved as `assets/gfx/<name>.aseprite` (the source) and
`assets/gfx/<name>.png` (what the build reads, through `tools/c64gfx.py`). `python3
tools/c64gfx.py check` tells whether a picture breaks a rule.

The game is the Amstrad CPC's *Relax Dangerous* (`../../BuildDangerousCPC/DangerousII`), the
sequel to *Build Dangerous*: the same things are shown, redrawn for the C64. What is the first
game's is drawn as in the first game's C64 pictures (`../tools/art/gen_c64_art.lua`). The
CPC's pictures are a reference for *what* each one shows, not how: the C64's pixels and
colours are different.

## Colours

Only the 16 colours of the C64 "pepto" palette (`tools/c64palette.py`), exact RGB values.
Transparent = alpha 0. Letters used in the Lua grids:

| | colour | | colour |
|---|---|---|---|
| K | black 0 | O | orange 8 |
| W | white 1 | N | brown 9 |
| R | red 2 | S | light red 10 (skin) |
| C | cyan 3 | D | dark grey 11 |
| P | purple 4 | M | grey 12 |
| G | green 5 | L | light green 13 |
| B | blue 6 | U | light blue 14 (tiles: the wall colour) |
| Y | yellow 7 | E | light grey 15 |
| . | transparent | | |

## Characters (tiles.png, hazards.png): multicolour, 4 x 8 pixels each

A picture pixel is one C64 multicolour pixel: twice as wide as high (Aseprite: pixel ratio 2:1).
A cell can show only:

- **black** (the background; the screen's background colour, also flashed by trap effects),
- **light blue U = the building's wall colour**: it is replaced by each building's own (light
  blue, light green, light red, cyan, light grey, purple), so use it for walls, wallpaper,
  window glass and the like, never for something that must keep its colour,
- **orange O** (shared by every cell: floors, wood, frames),
- **one more colour of its own** per cell, from white, red, cyan, purple, green, blue, yellow.

During a blackout U turns dark blue and O black: only the cells' own colours still show (the
CPC lets only white show), so sockets, the HUD's hats and the like should use their own colour.

`tiles.png`: 496 x 8, the 124 tiles in this order (the CPC's `DangerousII/src/tiles.asm`;
its `DangerousII/tools/art.py` describes what the holiday redraws and adds; `tools/c64gfx.py`
ROOM_LEGEND gives each its room character). 0-69 are the first game's (`../docs/art_spec.md`)
except:
11 HUD energy = a straw hat, full, 12 lost (blue), 17 half; 13 HUD box = a blank postcard, 14
the postcard sent (with a stamp); 19-27 the welcome drink (in place of the clock) full .. empty
in eighths, drunk from the top; 36 a lifebelt; 39 a departures board; 45-46 water slides going
up (rising right/left: orange edges, cyan water), 47-48 going down (white water); 49 deckchair
canvas stripes (title logo letters: T), 50 barrier stripes (title Z), 51 the sea (title I, and
the surface of water); 52 suitcase; 53 travel poster; 54 loudspeaker; 55-56 airport seats
left/right; 60-61 vending machine top/bottom.
The holiday's own, 70-123:
70 baggage belt moving right, 71 moving left (both are floor: solid, walked on), 72 the alibi =
an ice cream (HUD icon), 73 a bandage (see below), 74 porthole, 75-76 a painted lifeboat (2
cells), 77 ship's wheel, 78-81 the captain at the bar (2 x 2 cells: top left, top right,
bottom left, bottom right; white cap, beard and uniform, a glass), 82 water, 83 rail, 84
curtain, 85 dial, 86 pipe horizontal, 87 pipe vertical, 88-89 sunbed (2), 90 a dish under a
cloche, 91 parasol top, 92 its pole, 93-94 hieroglyphs, 95 a round "T" seal ("Inspected. T."),
96 column top, 97 column shaft, 98-99 a mummy's case top/bottom, 100 torch, 101 souvenir
pyramids, 102 souvenir sphinxes, 103 pot, 104 spikes, 105-107 the boulder's other three
quarters (top right, bottom left, bottom right; its top left quarter is hazard overlay 32),
108 ice (floor), 109-110 pine top/bottom, 111-112 snowman top/bottom, 113 skis on the wall,
114 fireplace, 115-118 cable car (2 x 2), 119 lava surface (too hot to stand on: it must look
hot), 120 lava below, 121 the champagne cork (solid, cork-coloured), 122 garland, 123 lava lamp.

Tile 73 is special: the game lays it as a character IN FRONT of the sprites of Lakis's
portrait (sprite priority), so only its orange and own-colour pixels show in front; its black
and light blue pixels show the sprite through. So it is drawn on black: a white sticking
plaster with an orange pad.

The wall colour U is each building's own: the airport light blue, the hotel light green, the
ship cyan, the tomb yellow, the ski resort light grey, the volcano light red. Use it for
walls, glass, snow and the like; shadows on the boulder and the spikes are black.

Rooms are 40 x 23 cells of these (`assets/rooms/*.txt`), the HUD and caption rows are black.

`hazards.png`: 152 x 8, 38 overlays (`tools/c64gfx.py` HAZARD_TYPES): for each of the hazard
types 0-12 its armed "tell", then its dealt-with look (overlays 0-25):
electric (a live socket / taped over), bite (an open bear trap / sprung), drown (a porthole
with a handle / bolted across), head (a coconut under the palm leaves / gone), cut (a deckchair
half folded / flat), impale (a massage mat, spines up / down), squash (a warning sign / struck
out), fire (a sunbed, smoking / cold), ice (air conditioning with icicles / off), poison (a
cocktail, boiling / drunk), suck (an aeroplane toilet, whistling / lid down), catapult (a slide
that goes up / flat), evidence (the owner's folder / taken); then 26-27 the alibi (an ice cream
/ nothing), 28-29 the timeshare's free gift (wrapped / opened), 30-35 the Pharaoh's old traps,
each armed then "passed" (a plaque with a T): 30-31 spikes, 32-33 the boulder's top left
quarter, 34-35 a blade; 36-37 the cork's tell (the champagne wire cage / gone). Same colours
as tiles plus transparent: the overlay is laid over the room cell it sits on (mostly
wallpaper), the transparent pixels letting that show. A tell must read as a trap: the player
has to find them.

## Font (font.png): hires, 8 x 8

448 x 8, 56 glyphs in this order: `" ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?:;-'/ΓΔΘΛΞΠΣΦΨΩ"`
(the first is a space). White on black (or transparent). Pixel ratio 1:1. Greek letters shaped
like Latin ones use the Latin glyph, so only these Greek ones are needed.

## Sprites: 12 x 21 multicolour pixels a frame

Pixel ratio 2:1. A frame shows transparent, **black** (outlines, shared by every sprite),
**light red S** (skin, shared) and **one more colour of its own** (any other).

A person stands in a 2 x 2-cell footprint: columns 2-9 and rows 5-20 of the frame, feet on
row 20. They may stick out of it a little (a hat above, an arm, a tool), within the frame.
A one-cell thing (a tool, a particle) is drawn in columns 2-5, rows 5-12.

- `thanos.png` 48 x 21, 4 frames, facing right (mirrored by the converter for left):
  walk A, walk B, climb A, climb B (from behind, on stairs/ladders). Thanos on holiday: the
  hard hat stays, a Hawaiian shirt (white with pink flowers), black shorts, white socks and
  sandals. His own colour is white.
- `vignettes.png` 480 x 21, 40 frames, Thanos being comically wrecked (the CPC's
  `src/vignette.asm` names each): 0 zap lit up / hat blown off, 1 x-ray skeleton, 2 singed and
  smoking, 3-4 bitten (a foot in a bear trap, two poses), 5 bandaged ankle, 6 drowning
  (bubbles), 7 bobbing with a rubber duck on his hat, 8 dripping, 9 lamp falls on his hat,
  10 squashed like an accordion, 11 stars round his head, 12 doors slam on him, 13 cut in two
  halves, 14 taped back together, 15 sits down (on a spike), 16 leaps up, 17 plaster on his
  behind, 18 walls closing in, 19 pancake, 20 springs back, 21 fireball, 22 charred black
  briquette, 23 smoking briquette, 24 in an ice block, 25 ice cracking, 26 shards, 27 green
  and wobbling left, 28 wobbling right, 29 deflated, 30 lifted by suction, 31 only legs
  showing (sucked into a vent), 32 upside down (spat out / falling back), 33 crouched on a
  catapult, 34 launched upwards, 35 landed with plaster and feathers, 36 reading the owner's
  papers, 37 on the phone, 38-39 riding the flying champagne cork (sitting on it, two frames
  of flight, the foam spraying behind). All with Thanos as the tourist, except 22-25 (burnt to
  a crisp, in the ice: as in the first game).
- `people.png` 336 x 21, 28 frames: 0-3 Don Mustachio, the owner (white boater, big white
  moustache, white suit): idle, talking, cutting the ribbon with big scissors, shrugging; 4-5
  a tourist woman in a sun hat idle/cheering; 6-7 a tourist man with a camera idle/cheering;
  8-9 a kid in a rubber ring idle/cheering; 10-11 Bambis the nephew (influencer, cap and
  phone) walking A/B, 12 Bambis holding his phone up for a selfie; 13 an entertainer of the
  fun team idle (holiday-camp uniform: cap, striped shirt), 14 the entertainer with an arm
  raised to throw, 15 Thanos ducking (front-facing, crouched, the tourist), 16 the
  entertainer walking B; 17 Tasha angry (front, steaming), 18-19 Tasha walking right A/B,
  20-21 walking left A/B (mirrored); 22 Mrs Eternia on skis going right, 23 going left (an old
  lady skiing, a scarf in the wind); 24-25 Don Mustachio without his moustache and boater
  (the wind took them): idle, talking; 26 his moustache flying on its own, 27 flapping.
- `small.png` 252 x 21, 21 one-cell frames: 0-1 beach ball spinning, 2-3 frisbee, 4-5
  flip-flop (what the fun team throws), then particles 6 spark, 7 bubble, 8 flame, 9 smoke
  puff, 10 star, 11 ice shard, 12 skull, 13 feather, and 14 a "?" with a black outline (it
  blinks, the game switches its colour between white and orange); 15-16 a rolling barrel (two
  spin frames), 17-18 a snowball rolling, 19-20 a lump of lava rolling.
- `lakis.png` 32 x 32: two 16 x 32 portraits side by side, Lakis the trainee on the phone
  from the office (a hard hat two sizes too big, wide eyes, freckles, a hopeful smile, the
  handset at his ear), mouth shut and mouth open; they differ only around the mouth. Each is
  cut into four sprites (columns 0-7 and 8-15, rows 0-20 and 21-31): each of those pieces
  keeps the sprite rule (black, light red and one more colour of its own: white in all of
  them). The background is transparent. Tile 73 (the bandage) can be laid in front of it.

There is no `tasha.png` in this game: Tasha is in `people.png`.

Own colours, so that people tell apart: Thanos white (hat, shirt, socks; shorts and
sandals black); Don Mustachio white; the woman in the sun hat yellow, the man with the camera
green, the kid cyan; Bambis light green; the entertainers light blue; Tasha orange (hair and
dress, pink dots); Mrs Eternia purple; Lakis white. The vignettes as fits each gag (fire
yellow, ice cyan, poison green, x-ray white, the rubber duck yellow...); the rolling barrel and
the lava orange, the snowball white.
