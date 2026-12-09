#!/usr/bin/env python3
"""Asset converter for Relax Dangerous (Commodore 64, multicolour character mode).

  c64gfx.py gfx      OUT.asm         every picture in assets/gfx/ -> one asm file (see below)
  c64gfx.py check                    check the pictures against the C64 rules, convert nothing
  c64gfx.py building IN.txt OUT.asm LABEL   building (rooms + exits) -> asm
  c64gfx.py room     IN.txt OUT.asm LABEL   one standalone room (the outdoor scene)
  c64gfx.py text     IN.txt OUT.asm         "ID | English | Greek" lines -> string tables
  c64gfx.py tilemap  IN.txt OUT.asm LABEL   40-wide grid of room characters -> RLE (title logo)

The pictures (assets/gfx/*.png, painted in Aseprite by tools/art/*.lua; the C64 "pepto"
palette, a transparent pixel is alpha 0). One picture pixel is one C64 multicolour pixel
(two pixels of the screen wide) except in the font, which is hires.

  tiles.png     70 tiles of 4x8, in TILE_* order. Black, light blue (= the building's wall
                colour, $d022), orange ($d023) and at most one more colour of 1-7 (colour RAM).
  hazards.png   26 overlays of 4x8: per hazard type its armed tell, then its disarmed look.
                Like tiles, plus transparent pixels (the tile under it shows).
  font.png      56 hires glyphs of 8x8 (FONT_CHARS order): anything not black/transparent is ink.
  thanos.png, vignettes.png, people.png, small.png, tasha.png
                sprite frames of 12x21: transparent, black ($d025), light red ($d026: skin)
                and at most one more colour per frame (the sprite's own colour). A figure's
                2x2-cell footprint is columns 2-9, rows 5-20 (feet on row 20); a one-cell thing
                (tools, particles) columns 2-5, rows 5-12. thanos.png gets mirrored copies.
                tasha.png: two 16x32 faces (mouth shut, open), cut into 2x2 sprites each.
"""
import collections
import os
import sys
import unicodedata

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import c64palette  # noqa: E402
from c64palette import TRANSPARENT  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
GFX = os.environ.get('GFX_DIR', os.path.join(ROOT, 'assets', 'gfx'))

BLACK, WHITE, ORANGE, LIGHT_RED, LIGHT_BLUE = 0, 1, 8, 10, 14
WALL = LIGHT_BLUE

# Room text legend -> tile id; must match TILE_* in src/tiles.asm.
ROOM_LEGEND = {
    ' ': 0, '.': 1, '=': 2, '#': 3, '[': 4, ']': 5, 'w': 6, 'D': 7, 'd': 8, 'L': 9, 's': 10,
    'X': 15, 'x': 16, '*': 28, 'o': 29, 'r': 30,
    'h': 32, 'p': 33, 'b': 34, 'e': 35, '+': 36, 'k': 37, 'K': 38, 'C': 39,
    'g': 40, 'q': 41, 'v': 42,
    '/': 43, '\\': 44,                         # stairs rising right / left
    'u': 45, 'U': 46, 'n': 47, 'N': 48,         # escalators: up rising right / left, down ...
    'T': 49, 'Z': 50, 'I': 51,                  # title logo: bricks, barrier stripes, girder
    '$': 52, 'G': 53, 'A': 54,                  # Hard Knock: slot machine, guitar, amp
    'y': 55, 'z': 56, 'P': 57, 'c': 58,         # furniture: sofa left/right, picture, clock,
    't': 59, 'F': 60, 'f': 61, 'm': 62,         # TV, fridge top/bottom, bin
    'B': 63, 'E': 64, 'W': 65, 'V': 66,         # bookcase top/bottom, water cooler top/bottom
    'R': 67, 'M': 68, 'J': 69,                  # reception desk left/middle/right
    '>': 70, '<': 71,                           # baggage belts: floor that moves right / left
    'O': 74, '(': 75, ')': 76, '@': 77,         # ship: porthole, painted lifeboat (2), wheel
    '1': 78, '2': 79, '3': 80, '4': 81,         # the captain (top, bottom)
    '~': 82, ':': 83, '!': 84, '%': 85,         # water (surface: I), rail, curtain, dial
    '-': 86, '|': 87,                           # pipes
    '{': 88, '}': 89, '&': 90,                  # hotel: sunbed (2), a dish of something
    '^': 91, ',': 92,                           # parasol (top/bottom)
    'i': 93, 'j': 94, 'a': 95,                  # tomb: hieroglyphs (2), "Inspected. T."
    'H': 96, 'l': 97, '5': 98, '6': 99,         # column (top/shaft), a mummy's case (top/bottom)
    '7': 100, '8': 101, '9': 102, '0': 103,     # torch, souvenirs (2), pot
    'Y': 104, 'Q': 105, 'S': 106, '_': 107,     # spikes, boulder (but for its top left: a hazard)
    '"': 108,                                   # ski resort: floor of ice
    'Λ': 109, 'Π': 110, 'θ': 111, 'φ': 112,     # pine (top/bottom), snowman (top/bottom)
    'ψ': 113, 'σ': 114,                         # skis on the wall, fireplace
    'Γ': 115, 'Δ': 116, 'Ξ': 117, 'Σ': 118,     # cable car (2x2)
    'λ': 119, 'μ': 120, 'Ω': 121,               # volcano: lava (too hot to stand on), lava below, cork
    'ω': 122, 'δ': 123,                         # garland, lava lamp
}
TILE_COUNT = 124

# Building wall colours ($d022) by the CPC palette names the building files use.
PALETTES = {'skyblue': 14, 'green': 13, 'mauve': 10, 'cyan': 3, 'paleblue': 15, 'magenta': 4,
            'sand': 7, 'red': 10}
ROOM_W, ROOM_H = 40, 23
HUD_ROWS = 2

HAZARD_TYPES = ['electric', 'bite', 'drown', 'head', 'cut', 'impale', 'squash', 'fire', 'ice',
                'poison', 'suck', 'catapult', 'evidence', 'alibi', 'share',
                'spikes', 'boulder', 'blade', 'cork']

FONT_CHARS = " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?:;-'/ΓΔΘΛΞΠΣΦΨΩ"
GREEK_AS_LATIN = dict(zip("ΑΒΕΖΗΙΚΜΝΟΡΤΥΧ", "ABEZHIKMNOPTYX"))
TEXT_MAX = 40

SPR_W, SPR_H = 12, 21
# Sprite sheets in the order of the frame numbering (src/sprites.asm AF_*), with how many
# frames each must have.
SPRITE_SHEETS = [('thanos', 4), ('vignettes', 40), ('people', 28), ('small', 21)]
TASHA_W, TASHA_H = 16, 32       # lakis.png: two faces of this size
HAZARD_OVERLAYS = 38


class ArtError(Exception):
    pass


def load(name):
    path = os.path.join(GFX, name + '.png')
    w, h, rows = c64palette.load_indices(path)
    return w, h, rows


def cell_colours(rows, x0, y0, w, h):
    return {rows[y][x] for y in range(y0, y0 + h) for x in range(x0, x0 + w)}


def char_bits(c, own):
    """A tile/overlay pixel's two bits. own: the cell's colour-RAM colour."""
    if c == BLACK:
        return 0
    if c == WALL:
        return 1
    if c == ORANGE:
        return 2
    return 3


def convert_chars(name, count, overlay):
    """tiles.png / hazards.png -> per char: 8 bytes; (overlays) 8 mask bytes (1 = keep the
    tile under it); the colour-RAM value (colour | 8 for multicolour)."""
    w, h, rows = load(name)
    if (w, h) != (count * 4, 8):
        raise ArtError(f"{name}.png: expected {count * 4}x8, got {w}x{h}")
    out = []
    for t in range(count):
        cols = cell_colours(rows, t * 4, 0, 4, 8)
        if TRANSPARENT in cols and not overlay:
            raise ArtError(f"{name}.png #{t}: transparent pixels in a tile")
        own = cols - {BLACK, WALL, ORANGE, TRANSPARENT}
        if len(own) > 1:
            raise ArtError(f"{name}.png #{t}: more than one colour besides black, light blue and "
                           f"orange: {sorted(c64palette.NAMES[c] for c in own)}")
        own = own.pop() if own else (0 if overlay else WHITE)
        if own > 7:
            raise ArtError(f"{name}.png #{t}: {c64palette.NAMES[own]} can't be a cell's own colour "
                           "(colour RAM takes black-yellow)")
        data, mask = bytearray(), bytearray()
        for y in range(8):
            d = m = 0
            for x in range(4):
                c = rows[y][t * 4 + x]
                d <<= 2
                m <<= 2
                if c == TRANSPARENT:
                    m |= 3
                else:
                    d |= char_bits(c, own)
            data.append(d)
            mask.append(m)
        out.append((bytes(data), bytes(mask), own | 8 if own or not overlay else 0))
    return out


def convert_font():
    w, h, rows = load('font')
    if (w, h) != (len(FONT_CHARS) * 8, 8):
        raise ArtError(f"font.png: expected {len(FONT_CHARS) * 8}x8, got {w}x{h}")
    out = []
    for g in range(len(FONT_CHARS)):
        b = bytearray()
        for y in range(8):
            v = 0
            for x in range(8):
                c = rows[y][g * 8 + x]
                v = (v << 1) | (0 if c in (BLACK, TRANSPARENT) else 1)
            b.append(v)
        out.append(bytes(b))
    return out


def sprite_frame(rows, ox, oy, where, mirror=False, w=SPR_W, h=SPR_H):
    """12x21 fat pixels -> 63 bytes + the sprite's own colour."""
    cols = cell_colours(rows, ox, oy, w, h) - {TRANSPARENT, BLACK, LIGHT_RED}
    if len(cols) > 1:
        raise ArtError(f"{where}: more than one colour besides black and light red: "
                       f"{sorted(c64palette.NAMES[c] for c in cols)}")
    own = cols.pop() if cols else WHITE
    data = bytearray()
    for y in range(SPR_H):
        bits = 0
        for x in range(SPR_W):
            c = TRANSPARENT
            if y < h and x < w:
                c = rows[oy + y][ox + (w - 1 - x if mirror else x)]
            bits = (bits << 2) | {TRANSPARENT: 0, BLACK: 1, LIGHT_RED: 3}.get(c, 2)
        data += bits.to_bytes(3, 'big')
    return bytes(data), own


def convert_sprites():
    """-> list of (63 bytes, colour), in AF_* order, plus the index of each sheet's first frame."""
    frames, first = [], {}
    for name, count in SPRITE_SHEETS:
        w, h, rows = load(name)
        if (w, h) != (count * SPR_W, SPR_H):
            raise ArtError(f"{name}.png: expected {count * SPR_W}x{SPR_H} ({count} frames), got {w}x{h}")
        first[name] = len(frames)
        for f in range(count):
            frames.append(sprite_frame(rows, f * SPR_W, 0, f"{name}.png #{f}"))
        if name == 'thanos':
            first['thanos_l'] = len(frames)
            for f in range(count):
                frames.append(sprite_frame(rows, f * SPR_W, 0, f"{name}.png #{f}", mirror=True))
    w, h, rows = load('lakis')
    if (w, h) != (2 * TASHA_W, TASHA_H):
        raise ArtError(f"lakis.png: expected {2 * TASHA_W}x{TASHA_H}, got {w}x{h}")
    first['lakis'] = len(frames)
    for face in range(2):           # per face: top left, top right, bottom left, bottom right
        for (sx, sy, sh) in ((0, 0, 21), (8, 0, 21), (0, 21, 11), (8, 21, 11)):
            frames.append(sprite_frame(rows, face * TASHA_W + sx, sy, f"lakis.png face {face}",
                                       w=8, h=sh))
    return frames, first


def gfx_asm(dst):
    tiles = convert_chars('tiles', TILE_COUNT, False)
    hazards = convert_chars('hazards', HAZARD_OVERLAYS, True)
    font = convert_font()
    sprites, first = convert_sprites()
    out = ["; Generated by tools/c64gfx.py from assets/gfx/*.png. Do not edit.", ""]
    out.append(f"NUM_SPRITE_FRAMES = {len(sprites)}")
    for k, v in first.items():
        out.append(f"SPF_{k.upper()} = {v}")
    out.append("\n; the character set: tiles, then the font (hires)")
    out.append("charset_tiles")
    for d, _, _ in tiles:
        out.append("        .byte " + ','.join(f"${b:02x}" for b in d))
    out.append("charset_font")
    for d in font:
        out.append("        .byte " + ','.join(f"${b:02x}" for b in d))
    out.append("charset_end")
    out.append("\n; colour RAM per tile (colour | 8: multicolour)")
    out.append("tile_colours")
    for j in range(0, TILE_COUNT, 16):
        out.append("        .byte " + ','.join(f"${c:02x}" for _, _, c in tiles[j:j + 16]))
    out.append("\n; hazard overlays: 8 data bytes, 8 mask bytes (1 = the tile shows), per overlay")
    out.append("hazard_gfx")
    for d, m, _ in hazards:
        out.append("        .byte " + ','.join(f"${b:02x}" for b in d + m))
    out.append("hazard_colours")
    out.append("        .byte " + ','.join(f"${c:02x}" for _, _, c in hazards))
    spr = ["; Generated by tools/c64gfx.py from assets/gfx/*.png. Do not edit.",
           "; sprite frames, 64 bytes each (unpacked straight into the VIC bank, $d000 on)",
           "sprite_data"]
    for d, _ in sprites:
        spr.append("        .byte " + ','.join(f"${b:02x}" for b in d + b'\0'))
    spr.append("sprite_data_end")
    open(os.path.join(os.path.dirname(dst), 'sprites.asm'), 'w').write('\n'.join(spr) + '\n')
    out.append("sprite_colours")
    for j in range(0, len(sprites), 16):
        out.append("        .byte " + ','.join(f"${c:02x}" for _, c in sprites[j:j + 16]))
    open(dst, 'w').write('\n'.join(out) + '\n')
    print(f"{dst}: {TILE_COUNT} tiles, {len(font)} glyphs, {HAZARD_OVERLAYS} overlays, {len(sprites)} sprite frames")


# ---------------------------------------------------------------- rooms and buildings

def asm_bytes(data, per=24):
    return ["        .byte " + ','.join(map(str, data[j:j + per])) for j in range(0, len(data), per)]


def convert_tilemap(src, dst, label):
    """A 40-wide grid of room characters -> RLE (count, tile)... 0 (draw_tilemap)."""
    rows = [l.rstrip('\n') for l in open(src, encoding='utf-8') if not l.startswith(';')]
    while rows and rows[-1] == '':
        rows.pop()
    cells = []
    for y, row in enumerate(rows):
        if len(row) != ROOM_W:
            sys.exit(f"{src}:{y + 1}: expected {ROOM_W} columns, got {len(row)}")
        for x, ch in enumerate(row):
            if ch not in ROOM_LEGEND:
                sys.exit(f"{src}:{y + 1}:{x + 1}: unknown tile char {ch!r}")
            cells.append(ROOM_LEGEND[ch])
    out, i = bytearray(), 0
    while i < len(cells):
        run = 1
        while i + run < len(cells) and cells[i + run] == cells[i] and run < 255:
            run += 1
        out += bytes((run, cells[i]))
        i += run
    out.append(0)
    lines = [f"; Generated by tools/c64gfx.py from {src}. Do not edit.", label] + asm_bytes(out)
    open(dst, 'w').write('\n'.join(lines) + '\n')
    print(f"{dst}: {len(rows)} rows, {len(out)} bytes")


def encode_cells(cells, width=ROOM_W):
    """Room tiles, row by row, as byte codes (room.asm room_load decodes them):
      1-127, tile        a run of that many of one tile
      %10tttttt          one tile (0-63; tiles 64-127 go as a run of 1)
      %11nnnnnn          copy n+1 cells from the row above
      0                  end"""
    assert max(cells) < 128
    out, i, n = bytearray(), 0, len(cells)
    while i < n:
        run = 1
        while i + run < n and cells[i + run] == cells[i] and run < 127:
            run += 1
        copy = 0
        if i >= width:
            while i + copy < n and cells[i + copy] == cells[i + copy - width] and copy < 64:
                copy += 1
        if copy >= 2 and copy >= run:
            out.append(0xC0 | (copy - 1))
            i += copy
        elif run >= 2 or cells[i] >= 64:
            out += bytes((run, cells[i]))
            i += run
        else:
            out.append(0x80 | cells[i])
            i += 1
    out.append(0)
    return out


def skip_cells(data):
    i = 0
    while data[i]:
        i += 2 if data[i] < 0x80 else 1
    return i + 1


SOLID_CHARS = '=#<>"λμΩ'
LAVA_CHARS = 'λμ'
BUILDING_FLAGS = {'rolls': 1, 'conga': 2, 'curse': 4, 'skis': 8, 'volcano': 16}   # BF_* (building.asm)
LADDER_CHARS = '[]'
STAIR_DX = {'/': 1, '\\': -1}
DIRS = ['left', 'right', 'up', 'down']
OPPOSITE = {'left': 'right', 'right': 'left', 'up': 'down', 'down': 'up'}
NO_EXIT = 255


def load_room(src):
    """Room text -> (grid of chars, tiles, the rest of its data); the format of the CPC
    version: hazard count + (x, row, type, state) each, the nephew (0, or 1 and x, top row,
    xmin, xmax), the worker or owner (0, or 1/2 and the same), Tasha (0, or 1 and the same).
      tasha <xmin> <xmax> <feet row>   (without one she never comes into the room)"""
    lines = open(src, encoding='utf-8').read().split('\n')
    lines = [l for l in lines if not l.startswith(';')]
    hazard_lines = [l for l in lines if l.startswith('hazard ')]
    nephew_lines = [l for l in lines if l.startswith('nephew ')]
    worker_lines = [l for l in lines if l.startswith(('worker ', 'owner '))]
    tasha_lines = [l for l in lines if l.startswith('tasha ')]
    lines = [l for l in lines if not l.startswith(('hazard ', 'nephew ', 'worker ', 'owner ', 'tasha '))]
    while lines and lines[-1] == '':
        lines.pop()
    if len(lines) != ROOM_H:
        sys.exit(f"{src}: expected {ROOM_H} rows, got {len(lines)}")
    cells = []
    for y, line in enumerate(lines):
        if len(line) != ROOM_W:
            sys.exit(f"{src}:{y + 1}: expected {ROOM_W} columns, got {len(line)}")
        for x, ch in enumerate(line):
            if ch not in ROOM_LEGEND:
                sys.exit(f"{src}:{y + 1}:{x + 1}: unknown tile char {ch!r}")
            cells.append(ROOM_LEGEND[ch])
    out = bytearray()
    out.append(len(hazard_lines))
    if len(hazard_lines) > 16:
        sys.exit(f"{src}: at most 16 hazards a room (HZ_SLOTS)")
    seen = set()
    for l in hazard_lines:
        parts = l.split()
        if len(parts) != 4 or parts[1] not in HAZARD_TYPES:
            sys.exit(f"{src}: bad hazard line {l!r} (types: {', '.join(HAZARD_TYPES)})")
        x, y = int(parts[2]), int(parts[3])
        if not (0 <= x < ROOM_W and 0 <= y < ROOM_H) or (x, y) in seen:
            sys.exit(f"{src}: hazard position out of range or duplicated: {l!r}")
        seen.add((x, y))
        out += bytes((x, y + HUD_ROWS, HAZARD_TYPES.index(parts[1]), 0))
    if len(nephew_lines) > 1 or len(worker_lines) > 1 or len(tasha_lines) > 1:
        sys.exit(f"{src}: one nephew, one worker or owner, and one Tasha, per room")
    if not nephew_lines:
        out.append(0)
    else:
        out += pacer(src, lines, nephew_lines[0], 'nephew', SOLID_CHARS + '/\\uUnN')
    if not worker_lines:
        out.append(0)
    else:
        who = worker_lines[0].split()[0]
        out += pacer(src, lines, worker_lines[0], who, SOLID_CHARS, 2 if who == 'owner' else 1)
    if not tasha_lines:
        out.append(0)
    else:
        out += pacer(src, lines, tasha_lines[0], 'tasha', SOLID_CHARS + '/\\')
    return lines, cells, out


def room_bytes(data, cells):
    """A room as the game has it: the length of what comes before the tiles, that, and the
    tiles (encode_cells)."""
    return bytes((len(data),)) + bytes(data) + encode_cells(cells)


def pacer(src, lines, line, who, floor, kind=1):
    try:
        xmin, xmax, feet = (int(v) for v in line.split()[1:])
    except ValueError:
        sys.exit(f"{src}: bad {who} line {line!r} ({who} <xmin> <xmax> <feet row>)")
    if not (0 <= xmin <= xmax <= ROOM_W - 2 and 1 <= feet < ROOM_H - 1):
        sys.exit(f"{src}: {who} out of range: {line!r}")
    for x in range(xmin, xmax + 2):
        if lines[feet + 1][x] not in floor or lines[feet + 1][x] in LAVA_CHARS:
            sys.exit(f"{src}: {who}: no floor under column {x}")
        if lines[feet][x] in SOLID_CHARS or lines[feet - 1][x] in SOLID_CHARS:
            sys.exit(f"{src}: {who}: column {x} is blocked")
    return bytes((kind, xmin, feet - 1 + HUD_ROWS, xmin, xmax))


def parse_building(src):
    """See the CPC version's tools/cpcgfx.py: the same building files."""
    rooms, links, start = [], {}, None
    clock, misses_ok, sign, intro, palette = 300, 2, None, None, 'skyblue'
    calls, music, outdoor, flags, captions = 2, 'airport', 'outdoor', 0, []
    for n, line in enumerate(open(src, encoding='utf-8'), 1):
        parts = line.split(';', 1)[0].split()
        if not parts:
            continue
        if parts[0] == 'room':
            name = parts[1]
            rooms.append(name)
            links[name] = {}
            for kv in parts[2:]:
                k, _, v = kv.partition('=')
                if k not in DIRS or not v:
                    sys.exit(f"{src}:{n}: bad exit {kv!r}")
                links[name][k] = v
        elif parts[0] == 'start' and len(parts) == 4:
            start = (parts[1], int(parts[2]), int(parts[3]))
        elif parts[0] == 'clock' and len(parts) == 2 and 8 <= int(parts[1]) <= 999:
            clock = int(parts[1])
        elif parts[0] == 'misses_ok' and len(parts) == 2:
            misses_ok = int(parts[1])
        elif parts[0] == 'palette' and len(parts) == 2 and parts[1] in PALETTES:
            palette = parts[1]
        elif parts[0] == 'calls' and len(parts) == 2 and parts[1] in '123':
            calls = int(parts[1])
        elif parts[0] == 'music' and len(parts) == 2 and parts[1].isidentifier():
            music = parts[1]                # music/<name>.txt: the theme played inside
        elif parts[0] == 'sign' and len(parts) == 2:
            sign = parts[1]
        elif parts[0] == 'intro' and len(parts) == 5:
            intro = parts[1:]
        elif parts[0] == 'outdoor' and len(parts) == 2:
            outdoor = parts[1]
        elif parts[0] == 'caption' and len(parts) == 3 and parts[1] in HAZARD_TYPES:
            captions.append((HAZARD_TYPES.index(parts[1]), parts[2]))
        elif len(parts) == 1 and parts[0] in BUILDING_FLAGS:
            flags |= BUILDING_FLAGS[parts[0]]
        else:
            sys.exit(f"{src}:{n}: expected room / start / clock / misses_ok")
    if not rooms or start is None or start[0] not in rooms or not sign or not intro:
        sys.exit(f"{src}: needs rooms, a start line naming one of them, sign and intro")
    if len(rooms) > 32:
        sys.exit(f"{src}: at most 32 rooms (bld_marked is 4 bytes)")
    rdir = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(src))), 'rooms')
    loaded = {r: load_room(os.path.join(rdir, f"{r}.txt")) for r in rooms}
    for a in rooms:
        for d, b in links[a].items():
            if b not in links:
                sys.exit(f"{src}: {a} {d}={b}: no such room")
            if links[b].get(OPPOSITE[d]) != a:
                sys.exit(f"{src}: {a} {d}={b} but {b} has no {OPPOSITE[d]}={a}")
            ga, gb = loaded[a][0], loaded[b][0]
            if d == 'right':
                for y in range(ROOM_H):
                    if (ga[y][-1] in SOLID_CHARS) != (gb[y][0] in SOLID_CHARS):
                        sys.exit(f"{src}: {a} right edge and {b} left edge differ at row {y}")
            if d == 'up':
                below = {x for x, c in enumerate(ga[0]) if c in LADDER_CHARS}
                above = {x for x, c in enumerate(gb[-1]) if c in LADDER_CHARS}
                if below != above:
                    sys.exit(f"{src}: ladders through {a}'s ceiling and {b}'s floor must line up")
                flights = 0
                for x, c in enumerate(ga[0]):
                    if c in STAIR_DX:
                        dx = STAIR_DX[c]
                        if not (0 <= x + 2 * dx < ROOM_W and gb[-1][x + dx] == c and gb[-2][x + 2 * dx] == c):
                            sys.exit(f"{src}: the flight through {a}'s ceiling at column {x} "
                                     f"must carry on in {b}")
                        flights += 1
                for x, c in enumerate(gb[-1]):
                    if c in STAIR_DX and not (0 <= x - STAIR_DX[c] < ROOM_W and ga[0][x - STAIR_DX[c]] == c):
                        sys.exit(f"{src}: the flight in {b}'s floor at column {x} doesn't come "
                                 f"from {a}'s ceiling")
                if not below and not flights:
                    sys.exit(f"{src}: {a} up={b} needs a ladder or a flight of stairs between them")
    return dict(rooms=rooms, links=links, start=start, clock=clock, misses_ok=misses_ok,
                sign=sign, intro=intro, palette=palette, calls=calls, music=music,
                outdoor=outdoor, flags=flags, captions=captions, loaded=loaded)


def convert_building(src, dst, label):
    b = parse_building(src)
    rooms, links, start, loaded = b['rooms'], b['links'], b['start'], b['loaded']
    clock = b['clock']
    out = [f"; Generated by tools/c64gfx.py from {src}. Do not edit.", "",
           label,
           f"        .byte {len(rooms)}, {rooms.index(start[0])}, {start[1]}, {start[2]}"
           "   ; rooms, start room, x, row",
           f"        .byte ${clock // 100:02x}, ${clock % 100 // 10}{clock % 10}, {-(-clock // 8)}, {b['misses_ok']}"
           "   ; clock (BCD hi, lo), seconds per dial step, misses graded good",
           f"        .byte STR_{b['sign']}, {', '.join('STR_' + i for i in b['intro'])}, {PALETTES[b['palette']]}"
           "   ; facade sign, what's said outside; wall colour",
           f"        .word room_{b['outdoor']}   ; the outdoor scene",
           f"        .byte {b['flags']}   ; BF_* flags",
           f"        .byte {b['calls']}, TUNE_{b['music'].upper()}   ; Lakis phones this many times; its theme",
           f"        .byte {len(b['captions'])}" + ''.join(f", {t}, STR_{c}" for t, c in b['captions']) +
           "   ; its own captions: count, (type, string)..."]
    for i, r in enumerate(rooms):
        ex = [rooms.index(links[r][d]) if d in links[r] else NO_EXIT for d in DIRS]
        out.append(f"        .word {label}_{i}")
        out.append(f"        .byte {', '.join(map(str, ex))}   ; {r}: left right up down")
    for i, r in enumerate(rooms):
        out.append(f"{label}_{i}   ; {r}")
        _, cells, data = loaded[r]
        out += asm_bytes(room_bytes(data, cells))
    open(dst, 'w').write('\n'.join(out) + '\n')
    print(f"{dst}: {len(rooms)} rooms")


def convert_room(src, dst, label):
    _, cells, data = load_room(src)
    data = room_bytes(data, cells)
    out = [f"; Generated by tools/c64gfx.py from {src}. Do not edit.", label] + asm_bytes(data)
    open(dst, 'w').write('\n'.join(out) + '\n')
    print(f"{dst}: {len(data)} bytes")


def encode_text(s, where):
    s = ''.join(c for c in unicodedata.normalize('NFD', s.upper())
                if unicodedata.category(c) != 'Mn')
    codes = []
    for c in s:
        c = GREEK_AS_LATIN.get(c, c)
        if c not in FONT_CHARS:
            sys.exit(f"{where}: no glyph for {c!r}")
        codes.append(FONT_CHARS.index(c))
    if len(codes) > TEXT_MAX:
        sys.exit(f"{where}: {len(codes)} characters, max {TEXT_MAX}")
    return codes


def convert_text(src, dst):
    """The strings, packed (pack_text); after a line of --- they are STR2_*, the second page
    (str_page = TEXT_PAGE2). An address per language and per sixteen strings; the rest are
    found by counting $ffs (text.asm get_string)."""
    rows, page2 = [], 0
    for n, line in enumerate(open(src, encoding='utf-8'), 1):
        line = line.rstrip('\n')
        if not line.strip() or line.lstrip().startswith(';'):
            continue
        if line == '---':
            rows += [('-', [], [])] * (-len(rows) % 16)
            page2 = len(rows)
            continue
        parts = [p.strip() for p in line.split('|')]
        if len(parts) != 3:
            sys.exit(f"{src}:{n}: expected 'ID | English | Greek'")
        rows.append((parts[0], encode_text(parts[1], f"{src}:{n} EN"),
                     encode_text(parts[2], f"{src}:{n} GR")))
    if not 0 < page2 <= 256 or len(rows) - page2 > 256:
        sys.exit(f"{src}: {page2} and {len(rows) - page2} strings, max 256 a page (ids are bytes)")
    out = [f"; Generated by tools/c64gfx.py from {src}. Do not edit.", "",
           f"GLYPH_0 = {FONT_CHARS.index('0')}", f"GLYPH_SLASH = {FONT_CHARS.index('/')}",
           f"GLYPH_DASH = {FONT_CHARS.index('-')}", f"FONT_GLYPHS = {len(FONT_CHARS)}", ""]
    for i, (sid, _, _) in enumerate(rows):
        if sid != '-':
            out.append(f"STR_{sid} = {i}" if i < page2 else f"STR2_{sid} = {i - page2}")
    out.append(f"TEXT_PAGE2 = {page2 // 16}   ; str_page: into strings_*, an address per sixteen")
    texts = [r[col] for col in (1, 2) for r in rows]
    raw = sum(len(t) + 1 for t in texts)
    packed, pairs = pack_text(texts)
    out += ["", f"TEXT_MAX = {TEXT_MAX}", f"TEXT_GLYPHS = {len(FONT_CHARS)}   ; codes from here up are pairs",
            "text_pair_a"] + asm_bytes([a for a, _ in pairs]) + ["text_pair_b"] + asm_bytes([b for _, b in pairs])
    n = len(rows)
    for lang, half in (('en', packed[:n]), ('gr', packed[n:])):
        out.append(f"strings_{lang}_lo")
        out.append("        .byte " + ', '.join(f"<str_{lang}_{i}" for i in range(0, n, 16)))
        out.append(f"strings_{lang}_hi")
        out.append("        .byte " + ', '.join(f">str_{lang}_{i}" for i in range(0, n, 16)))
        for i, t in enumerate(half):
            if i % 16 == 0:
                out.append(f"str_{lang}_{i}")
            out.append(f"        .byte {','.join(map(str, t + [255]))}   ; {rows[i][0]}")
    open(dst, 'w').write('\n'.join(out) + '\n')
    size = sum(len(t) + 1 for t in packed) + 2 * len(pairs) + 4 * ((n + 15) // 16)
    print(f"{dst}: {n} strings, {raw} bytes packed into {size}")


def pack_text(texts):
    """Byte pair encoding: the commonest pair of neighbouring codes becomes a new code, over
    and over, until the codes run out (255 ends a string) or it stops paying (the CPC
    version's). Returns (texts in the new codes, [(a, b) for each new code])."""
    texts, pairs = [list(t) for t in texts], []
    while len(FONT_CHARS) + len(pairs) < 255:
        seen = collections.Counter(p for t in texts for p in zip(t, t[1:]))
        pair, n = max(seen.items(), key=lambda kv: (kv[1], kv[0]))
        if n < 4:
            break
        code = len(FONT_CHARS) + len(pairs)
        pairs.append(pair)
        for t in texts:
            i = 0
            while i < len(t) - 1:
                if (t[i], t[i + 1]) == pair:
                    t[i:i + 2] = [code]
                i += 1
    return texts, pairs


def check():
    ok = True
    for fn in (lambda: convert_chars('tiles', TILE_COUNT, False),
               lambda: convert_chars('hazards', HAZARD_OVERLAYS, True), convert_font, convert_sprites):
        try:
            fn()
        except (ArtError, FileNotFoundError) as e:
            print("ERROR:", e)
            ok = False
    print("all pictures follow the C64 rules" if ok else "some pictures need fixing")
    return ok


def main(argv):
    if len(argv) >= 2 and argv[1] == 'check':
        sys.exit(0 if check() else 1)
    if len(argv) < 3:
        sys.exit(__doc__)
    cmd = argv[1]
    try:
        if cmd == 'gfx':
            gfx_asm(argv[2])
        elif cmd == 'room' and len(argv) > 4:
            convert_room(argv[2], argv[3], argv[4])
        elif cmd == 'building' and len(argv) > 4:
            convert_building(argv[2], argv[3], argv[4])
        elif cmd == 'tilemap' and len(argv) > 4:
            convert_tilemap(argv[2], argv[3], argv[4])
        elif cmd == 'text' and len(argv) > 3:
            convert_text(argv[2], argv[3])
        else:
            sys.exit(__doc__)
    except ArtError as e:
        sys.exit(f"ERROR: {e}")


if __name__ == '__main__':
    main(sys.argv)
