# C64 art: what the pictures must be

Every picture of the C64 version is painted in Aseprite by `tools/art/gen_c64_art.lua`
(run through the Aseprite MCP) and saved as `assets/gfx/<name>.aseprite` (the source) and
`assets/gfx/<name>.png` (what the build reads, through `tools/c64gfx.py`). `python3
tools/c64gfx.py check` tells whether a picture breaks a rule.

The game is the Amstrad CPC's *Build Dangerous* (`../BuildDangerousCPC`): the same things are
shown, redrawn for the C64. The CPC's pictures are a reference for *what* each one shows, not
how: the C64's pixels and colours are different.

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

`tiles.png`: 280 x 8, the 70 tiles in this order (the CPC's `src/tiles.asm`; its
`tools/art/gen_placeholder_art.lua` describes each):
0 black (all black), 1 wallpaper, 2 floor (solid, walked on), 3 brick (solid wall), 4-5 ladder
left/right, 6 window, 7-8 door top/bottom, 9 lamp, 10 socket (a safe one), 11 HUD hat full,
12 hat empty, 13 HUD checkbox empty, 14 checkbox ticked, 15-16 exit door top/bottom, 17 hat
half, 18 Miss icon (an X), 19-27 the clock dial full .. empty in eighths (clockwise from 12),
28 star, 29 moon, 30 ribbon across the door, 31 ribbon cut, 32 shelf, 33 plant, 34-35 bed
left/right, 36 red cross, 37-38 desk left/right, 39 chandelier, 40 grille, 41 drum, 42 vent
(40-42: decoys, they look a bit like traps but aren't), 43 stair rising right, 44 stair
rising left (one step of a 45-degree flight per cell), 45-46 escalator up (rising right/left),
47-48 escalator down, 49 title brick, 50 title barrier stripes, 51 title girder, 52 slot
machine, 53 guitar on the wall, 54 amp, 55-56 sofa left/right, 57 framed picture, 58 wall
clock, 59 TV, 60-61 fridge top/bottom, 62 bin, 63-64 bookcase top/bottom, 65-66 water cooler
top/bottom, 67-69 reception desk front left/middle/right.

Rooms are 40 x 23 cells of these (`assets/rooms/*.txt`), the HUD and caption rows are black.

`hazards.png`: 104 x 8, 26 overlays: for each hazard type, its armed "tell", then its
disarmed look (types: electric, bite, drown, head, cut, impale, squash, fire, ice, poison,
suck, catapult, evidence = the owner's papers). Same colours as tiles plus transparent: the
overlay is laid over the room cell it sits on (mostly wallpaper), the transparent pixels
letting that show. A tell must read as a trap (a live socket, a bear trap, a loose ceiling
lamp...): the player has to find them.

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
  walk A, walk B, climb A, climb B (from behind, on stairs/ladders). Inspector Thanos:
  deadpan, hard hat, hi-vis vest, clipboard.
- `vignettes.png` 456 x 21, 38 frames, Thanos being comically wrecked (the CPC's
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
  papers, 37 on the phone.
- `people.png` 204 x 21, 17 frames: 0 the owner idle, 1 talking, 2 cutting the ribbon with
  big scissors, 3 shrugging; 4-5 grandma idle/cheering; 6-7 a man idle/cheering; 8-9 a kid
  idle/cheering; 10-11 Bambis the nephew (influencer, cap and phone) walking A/B, 12 Bambis
  holding his phone up for a selfie; 13 a worker idle (overalls, hard hat), 14 the worker
  with a tool raised to throw, 15 Thanos ducking (front-facing, crouched), 16 the worker
  walking B.
- `small.png` 180 x 21, 15 one-cell frames: 0-1 hammer spinning, 2-3 wrench spinning, 4-5
  nails flying, then particles 6 spark, 7 bubble, 8 flame, 9 smoke puff, 10 star, 11 ice
  shard, 12 skull, 13 feather, and 14 a "?" with a black outline (it blinks, the game
  switches its colour between white and orange).
- `tasha.png` 32 x 32: two 16 x 32 portraits side by side, Tasha (Thanos's wife, on the
  phone), mouth shut and mouth open; they differ only around the mouth. Each is cut into
  four sprites (left and right halves, rows 0-20 and 21-31): each of those pieces keeps the
  sprite rule (black, light red and one more colour of its own).

Suggested own colours: Thanos yellow (hat and vest; his suit black); the owner light grey or
grey suit; grandma purple, the man green, the kid cyan; Bambis light green; the worker
orange; the vignettes as fits each gag (fire orange, ice cyan/white, poison green, x-ray
white...).
