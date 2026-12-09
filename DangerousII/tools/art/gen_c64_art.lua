-- Relax Dangerous (C64): every picture, painted from character grids. Run inside Aseprite
-- (via MCP), e.g.:
--   ONLY = { tiles = true }; dofile("\\\\wsl.localhost\\Ubuntu\\home\\vasilhs\\repos\\BuildDangerousC64\\DangerousII\\tools\\art\\gen_c64_art.lua")
-- With ONLY unset every sheet is regenerated. Writes assets/gfx/<name>.aseprite (source) and
-- <name>.png (read by tools/c64gfx.py). See docs/art_spec.md for the rules. What each
-- picture shows is the CPC version's (../BuildDangerousCPC/DangerousII/tools/art.py), redrawn
-- for the C64; what is the first game's is the first game's C64 picture (../tools/art).
--
-- One letter per pixel (pepto palette, tools/c64palette.py):
--   K black  W white  R red  C cyan  P purple  G green  B blue  Y yellow
--   O orange N brown  S light red (skin)  D dark grey  M grey  L light green
--   U light blue (in tiles: the building's wall colour)  E light grey  . transparent
-- In tiles, ',' = "the wallpaper here" (the pixel of tile 1 at the same place), so objects
-- hang on the wall pattern.

local root = "\\\\wsl.localhost\\Ubuntu\\home\\vasilhs\\repos\\BuildDangerousC64\\DangerousII\\assets\\gfx\\"

local function rgba(r, g, b) return app.pixelColor.rgba(r, g, b, 255) end

local PAL = {
  K = { 0x00, 0x00, 0x00 }, W = { 0xFF, 0xFF, 0xFF }, R = { 0x68, 0x37, 0x2B }, C = { 0x70, 0xA4, 0xB2 },
  P = { 0x6F, 0x3D, 0x86 }, G = { 0x58, 0x8D, 0x43 }, B = { 0x35, 0x28, 0x79 }, Y = { 0xB8, 0xC7, 0x6F },
  O = { 0x6F, 0x4F, 0x25 }, N = { 0x43, 0x39, 0x00 }, S = { 0x9A, 0x67, 0x59 }, D = { 0x44, 0x44, 0x44 },
  M = { 0x6C, 0x6C, 0x6C }, L = { 0x9A, 0xD2, 0x84 }, U = { 0x6C, 0x5E, 0xB5 }, E = { 0x95, 0x95, 0x95 },
}
local ORDER = "KWRCPGBYONSDMLUE"
local px = {}
for k, v in pairs(PAL) do px[k] = rgba(v[1], v[2], v[3]) end

local function setPal(spr)
  local p = Palette(17)
  p:setColor(0, Color{ r = 0, g = 0, b = 0, a = 0 })
  for i = 1, 16 do
    local v = PAL[ORDER:sub(i, i)]
    p:setColor(i, Color{ r = v[1], g = v[2], b = v[3] })
  end
  spr:setPalette(p)
end

------------------------------------------------------------------ grid helpers
local function mirror(rows)
  local t = {}
  for i, r in ipairs(rows) do t[i] = r:reverse() end
  return t
end

-- Lay `ov` over `base` ('.' or ' ' in ov keeps the base pixel, '_' erases it). Both lists
-- of strings; ov may be sparse ({[row] = ...}).
local function over(base, ov, dx, dy)
  dx, dy = dx or 0, dy or 0
  local t = {}
  for i, r in ipairs(base) do t[i] = r end
  for y, r in pairs(ov) do
    local yy = y + dy
    if t[yy] then
      local row = t[yy]
      for x = 1, #r do
        local c = r:sub(x, x)
        local xx = x + dx
        if c == "_" then c = "." elseif c == "." or c == " " then c = nil end
        if c and xx >= 1 and xx <= #row then
          row = row:sub(1, xx - 1) .. c .. row:sub(xx + 1)
        end
      end
      t[yy] = row
    end
  end
  return t
end

-- Replace rows by index: rowsAt(base, {[3]="...", ...}).
local function rowsAt(base, map)
  local t = {}
  for i, r in ipairs(base) do t[i] = map[i] or r end
  return t
end

-- Shift a frame by n rows down (negative = up), filling with '.'.
local function shift(rows, n)
  local t, h, w = {}, #rows, #rows[1]
  for y = 1, h do
    local s = y - n
    t[y] = (s >= 1 and s <= h) and rows[s] or string.rep(".", w)
  end
  return t
end

-- Shift a frame right by n columns (negative = left).
local function hshift(rows, n)
  local t = {}
  for y, r in ipairs(rows) do
    local w = #r
    if n >= 0 then t[y] = (string.rep(".", n) .. r):sub(1, w)
    else t[y] = (r .. string.rep(".", -n)):sub(1 - n, w - n) end
  end
  return t
end

-- Recolour: map letters (e.g. {Y="G"}).
local function recolour(rows, map)
  local t = {}
  for i, r in ipairs(rows) do t[i] = (r:gsub(".", function(c) return map[c] or c end)) end
  return t
end

local function paint(img, ox, oy, rows, w, h, name, wall)
  assert(#rows == h, name .. ": expected " .. h .. " rows, got " .. #rows)
  for y, row in ipairs(rows) do
    assert(#row == w, name .. " row " .. y .. ": expected " .. w .. " columns, got " .. #row .. " '" .. row .. "'")
    for x = 1, w do
      local c = row:sub(x, x)
      if c == "," then
        assert(wall, name .. ": ',' outside a tile")
        c = wall[y]:sub(x, x)
      end
      if c ~= "." then
        assert(px[c], name .. ": unknown colour letter '" .. c .. "'")
        img:drawPixel(ox + x - 1, oy + y - 1, px[c])
      end
    end
  end
end

-- One strip: all frames side by side, saved as <name>.aseprite and <name>.png.
local function saveStrip(name, frames, w, h, ratio, wall)
  local spr = Sprite(w * #frames, h, ColorMode.RGB)
  setPal(spr)
  spr.pixelRatio = ratio or Size(2, 1)
  local img = Image(w * #frames, h, ColorMode.RGB)
  img:clear(app.pixelColor.rgba(0, 0, 0, 0))
  for i, f in ipairs(frames) do paint(img, (i - 1) * w, 0, f, w, h, name .. " #" .. (i - 1), wall) end
  spr:newCel(spr.layers[1], 1, img, Point(0, 0))
  spr.layers[1].name = name
  spr:saveAs(root .. name .. ".aseprite")
  spr:saveCopyAs(root .. name .. ".png")
  spr:close()
  print(name .. ": " .. #frames .. " frames")
end

local gen = {}

------------------------------------------------------------------ tiles (4x8 multicolour)
-- Order = TILE_* (src/tiles.asm; tools/c64gfx.py ROOM_LEGEND). K black, U wall colour, O
-- orange (shared), plus ONE own colour per cell from W R C P G B Y. The first game's tiles
-- (0-69) are kept but for those the holiday redraws (the CPC's DangerousII/tools/art.py).
local WALLPAPER = { "KKKK", "KUKK", "UKUK", "KUKK", "KKKK", "KKKU", "UKUK", "KKKU" }

-- The welcome drink (HUD, in place of the clock): `gone` eighths drunk, from the top.
local function glass(gone)
  local rows = { "KKWK", "WOOW", "WOOW", "WOOW", "WOOW", "WOOW", "WOOW", "KWWK" }
  local n = math.floor(gone * 1.5 + 0.5)          -- 12 pixels of drink, 0..12 gone
  for i = 0, n - 1 do
    local y, x = 2 + i // 2, 2 + i % 2
    rows[y] = rows[y]:sub(1, x - 1) .. "K" .. rows[y]:sub(x + 1)
  end
  return rows
end

-- A water slide, one 45-degree step of it, rising to the right: a band of `water` between
-- two `edge` lines, the wallpaper above it, black below.
local function slide(edge, water)
  local rows = {}
  for y = 0, 7 do
    local e, r = 3 - (y + 1) // 2, ""
    for x = 0, 3 do
      if x < e then r = r .. ","
      elseif x == e or x == e + 3 then r = r .. edge
      elseif x < e + 3 then r = r .. water
      else r = r .. "K" end
    end
    rows[#rows + 1] = r
  end
  return rows
end

-- A 4x8 piece of a bigger picture (x0, y0: its top left, 0-based).
local function cut(rows, x0, y0)
  local t = {}
  for y = 1, 8 do t[y] = rows[y0 + y]:sub(x0 + 1, x0 + 4) end
  return t
end

-- The boulder of the tomb, 8x16 (16x16 on screen): orange, lit from the top left, a few
-- cracks. `out` is what is around it (',' in tiles, '.' in the hazard overlay).
local function boulder(out)
  local cracks = { [4] = "......K.", [5] = ".....K..", [9] = ".K......", [10] = "..K.....",
                   [11] = "..K....." }
  local rows = {}
  for y = 0, 15 do
    local r = ""
    for x = 0, 7 do
      local dx, dy = (x + 0.5 - 4) / 4, (y + 0.5 - 8) / 8
      local d = dx * dx + dy * dy
      local c = out
      if d <= 1.02 then
        c = "O"
        if dx + dy > 0.75 and d > 0.45 then c = ((x + y) % 2 == 0) and "K" or "O" end
        if dx + dy > 1.0 and d > 0.6 then c = "K" end
        if dx + dy < -0.55 and d > 0.2 and d < 0.7 then c = "W" end
        local k = cracks[y + 1]
        if k and k:sub(x + 1, x + 1) == "K" then c = "K" end
      end
      r = r .. c
    end
    rows[#rows + 1] = r
  end
  return rows
end

-- The Pharaoh's spikes (tile 104 on the wall, hazard 30 armed).
local SPIKES = { ",W,,", ",W,,", ",W,W", "WW,W", "WW,W", "WWWW", "OOOO", "OKOK" }

gen.tiles = function()
  local STAIR_R = { "OOOO", "KUUU", "OUUK", "OUUK", "OUK,", "OUK,", "OK,,", "OK,," }
  local DOOR_B = { "OOYO", "OOOO", "OKKO", "OOOO", "OKKO", "OOOO", "OKKO", "OOOO" }
  local list = {
    { "KKKK", "KKKK", "KKKK", "KKKK", "KKKK", "KKKK", "KKKK", "KKKK" }, -- 0 black
    WALLPAPER,                                                        -- 1 wallpaper
    { "WWWW", "OOOO", "OOKO", "KKKK", "UUUK", "KKKK", "UKUU", "KKKK" }, -- 2 floor
    { "WWWK", "UUUK", "UUUK", "KKKK", "WKWW", "UKUU", "UKUU", "KKKK" }, -- 3 brick
    { ",O,,", ",OKK", ",OOO", ",O,,", ",O,,", ",OKK", ",OOO", ",O,," }, -- 4 ladder left
    { ",,O,", "KKO,", "OOO,", ",,O,", ",,O,", "KKO,", "OOO,", ",,O," }, -- 5 ladder right
    { "OOOO", "OWUO", "OUWO", "OUUO", "OUUO", "OUUO", "OUUO", "OOOO" }, -- 6 window
    { "OOOO", "OOOO", "OUUO", "OUUO", "OUUO", "OUUO", "OOOO", "OOOO" }, -- 7 door top
    DOOR_B,                                                           -- 8 door bottom
    { ",O,,", ",O,,", ",O,,", ",OO,", "OOOO", "OKKO", ",YY,", ",,,," }, -- 9 lamp
    { ",,,,", "WWW,", "WKW,", "WWW,", "WKW,", "WWW,", ",,,,", ",,,," }, -- 10 socket (safe)
    { "KKKK", "KKKK", "KYYK", "KYYK", "KOOK", "YYYY", "KKKK", "KKKK" }, -- 11 HUD straw hat full
    { "KKKK", "KKKK", "KBBK", "KBBK", "KKKK", "BBBB", "KKKK", "KKKK" }, -- 12 hat lost (blue)
    { "KKKK", "WWWW", "WKKW", "WKKW", "WKKW", "WKKW", "WWWW", "KKKK" }, -- 13 HUD postcard, blank
    { "KKKK", "WWWW", "WWWO", "KKWO", "WWWW", "KKKW", "WWWW", "KKKK" }, -- 14 postcard sent (stamp)
    { "OOOO", "OGGG", "OGKG", "OKKK", "OGKG", "OGGG", "OGGG", "OGGG" }, -- 15 exit door top
    { "OGGG", "OGGG", "OGGG", "OGKG", "OGGG", "OGGG", "OGGG", "OGGG" }, -- 16 exit door bottom
    { "KKKK", "KKKK", "KYKK", "KYKK", "KOKK", "YYKK", "KKKK", "KKKK" }, -- 17 hat half
    { "KKKK", "WKKW", "WKKW", "KWWK", "KWWK", "WKKW", "WKKW", "KKKK" }, -- 18 Miss icon
  }
  for s = 0, 8 do list[#list + 1] = glass(s) end                      -- 19-27 the drink
  local more = {
    { "KKKK", "KKKK", "KWKK", "WWWK", "KWKK", "KKKK", "KKKK", "KKKK" }, -- 28 star
    { "KYYK", "YYKK", "YKKK", "YKKK", "YKKK", "YYKK", "KYYK", "KKKK" }, -- 29 moon
    over(DOOR_B, { [1] = "OOOO", [3] = "RRRR", [4] = "RRRR", [5] = ".RR." }),      -- 30 ribbon across the door
    over(DOOR_B, { [1] = "OOOO", [3] = "R..R", [4] = "R..R", [5] = "R...", [6] = "...R" }), -- 31 ribbon cut
    { ",,,,", "YUKY", "YUKY", "OOOO", "UYKU", "UYKY", "OOOO", "O,,O" }, -- 32 shelf
    { ",G,,", "GG,G", ",GGG", "GKG,", ",,G,", "OOOO", "KOOK", ",OO," }, -- 33 plant
    { ",,,,", "O,,,", "O,,,", "OWWK", "OWWU", "OUUU", "OOOO", "O,,," }, -- 34 bed left
    { ",,,,", ",,,,", ",,,,", "KKKO", "UUUO", "UUUO", "OOOO", ",,,O" }, -- 35 bed right
    { ",WW,", "O,,O", "O,,O", "W,,W", "W,,W", "O,,O", "O,,O", ",WW," }, -- 36 lifebelt
    { ",,,,", ",WWW", ",WUW", ",WWW", ",,W,", "OOOO", "O,,,", "O,,," }, -- 37 desk left
    { ",,,,", ",,,,", ",,,,", ",WW,", "KWWK", "OOOO", ",,KO", ",,,O" }, -- 38 desk right
    { "WWWW", "KKKK", "OKOO", "KKKK", "OOKO", "KKKK", "OKOK", "WWWW" }, -- 39 departures board
    { ",,,,", "WWWW", "WKWK", "WKWK", "WKWK", "WWWW", ",,,,", ",,,," }, -- 40 grille (decoy)
    { ",,,,", "OOOO", "OWOO", "KKKK", "OWOO", "OWOO", "KKKK", ",,,," }, -- 41 drum (decoy)
    { "WWWW", "WKKW", "WWWW", "WKKW", "WWWW", "WKKW", "WWWW", ",,,," }, -- 42 vent (decoy)
    STAIR_R,                                                          -- 43 stair rising right
    mirror(STAIR_R),                                                  -- 44 stair rising left
    slide("O", "C"),                                                  -- 45 water slide up, rising right
    mirror(slide("O", "C")),                                          -- 46 ... rising left
    slide("O", "W"),                                                  -- 47 water slide down (white water), rising right
    mirror(slide("O", "W")),                                          -- 48 ... rising left
    { "OOWW", "OOWW", "OOWW", "OOWW", "OOWW", "OOWW", "OOWW", "OOWW" }, -- 49 deckchair canvas (title T)
    { "YYKK", "YYKK", "KYYK", "KYYK", "KKYY", "KKYY", "YKKY", "YKKY" }, -- 50 barrier stripes (title Z)
    { "KKKK", "UUKK", "CCUK", "CCCU", "CCCC", "CUCC", "CCCC", "CCCC" }, -- 51 the sea (title I, water surface)
    { ",WW,", "OOOO", "WOOW", "OOOO", "OOOO", "WOOW", "OOOO", "W,,W" }, -- 52 suitcase
    { "WWWW", "WUOW", "WUUW", "WUUW", "WOOW", "WOOW", "WWWW", ",,,," }, -- 53 travel poster
    { ",,,,", ",,W,", ",WW,", "WWW,", "WWW,", ",WW,", ",,W,", ",,,," }, -- 54 loudspeaker
    { "CCKC", "CCKC", "CCKC", "CCKC", "CCCC", "OOOO", ",O,,", "OOO," }, -- 55 airport seats left
    { "CKCC", "CKCC", "CKCC", "CKCC", "CCCC", "OOOO", ",,O,", ",OOO" }, -- 56 airport seats right
    { "OOOO", "OUUO", "OUUO", "OUGO", "OGGO", "OOOO", ",,,,", ",,,," }, -- 57 framed picture
    { ",WW,", "WWKW", "WWKW", "WWKK", "WWWW", ",WW,", ",,,,", ",,,," }, -- 58 wall clock
    { "O,,O", ",OO,", "OOOO", "OCCO", "OCCO", "OCCO", "OOOO", "O,,O" }, -- 59 TV
    { "RRRR", "ROOR", "RKKR", "ROOR", "RKKR", "ROOR", "RKKR", "RRRR" }, -- 60 vending machine top
    { "RRRR", "RKOR", "RRRR", "RKKR", "RKKR", "RRRR", "RRRR", "R,,R" }, -- 61 vending machine bottom
    { ",,,,", ",GG,", "GGGG", "KKKK", "GKGG", "GKGG", "GKGG", "GGGG" }, -- 62 bin
    { "OOOO", "YUKY", "YUKY", "YUKY", "OOOO", "UYKU", "UYKY", "UYKY" }, -- 63 bookcase top
    { "OOOO", "KYUY", "KYUY", "KYUY", "OOOO", "OKKO", "OYKO", "OOOO" }, -- 64 bookcase bottom
    { ",CC,", "CCCC", "CKCC", "CCCC", "CCCC", ",CC,", "OOOO", "OOOO" }, -- 65 water cooler top
    { "OKOO", "OCOO", "OOOO", "OKKO", "OOOO", "OOOO", "OOOO", "O,,O" }, -- 66 water cooler bottom
    { ",,,,", ",,,,", "WWWW", "OOOO", "OUUU", "OOOO", "OOOO", "KOOO" }, -- 67 reception desk left
    { ",,,,", ",WW,", "WWWW", "OOOO", "UUUU", "OOOO", "OOOO", "OOOO" }, -- 68 reception desk middle
    { ",,,,", ",,,,", "WWWW", "OOOO", "UUUO", "OOOO", "OOOO", "OOOK" }, -- 69 reception desk right
    -- the holiday's own
    { "WWWW", "OOKK", "KOOK", "OOKK", "WWWW", "UKUU", "UUUK", "KKKK" }, -- 70 baggage belt, moving right (floor)
    { "WWWW", "KOOK", "OOKK", "KOOK", "WWWW", "UKUU", "UUUK", "KKKK" }, -- 71 baggage belt, moving left (floor)
    { "KKKK", "KWWK", "WWWW", "WWWW", "OOOO", "KOOK", "KKOK", "KKKK" }, -- 72 alibi: an ice cream (HUD)
    { "KKKK", "KKKW", "KKWW", "KWOW", "WOWK", "WWKK", "WKKK", "KKKK" }, -- 73 bandage (in front of Lakis)
    { ",OO,", "OUUO", "OWUO", "OUUO", "OUUO", "OUUO", "OUUO", ",OO," }, -- 74 porthole
  }
  for _, t in ipairs(more) do list[#list + 1] = t end
  local BOAT = {                                                      -- 75-76 the painted lifeboat
    "WWWWWWWW",
    "WKKKOKKW",
    "WKKKOKKW",
    "WOOOOOOW",
    "WKWWWWKW",
    "WKKWWKKW",
    "WUUUUUUW",
    "WWWWWWWW",
  }
  list[#list + 1] = cut(BOAT, 0, 0)
  list[#list + 1] = cut(BOAT, 4, 0)
  list[#list + 1] = { ",OO,", "OOOO", "OKKO", "OWWO", "OWWO", "OKKO", "OOOO", ",OO," } -- 77 ship's wheel
  local CAPTAIN = {                                                   -- 78-81 the captain, at the bar
    ",,,WW,,,",
    ",WWWWWW,",
    "WWWOOWWW",
    ",KKKKKK,",
    ",OOOOOO,",
    ",OKOOKO,",
    ",OOOOOO,",
    ",WWOOWW,",
    ",WWWWWW,",
    ",KWWWWK,",
    "OWWKKWWO",
    "WWWKKWWW",
    "WWOKKOWW",
    "WWWKKWOU",
    "WWOKKOOU",
    "WWWKKWWU",
  }
  for _, p in ipairs({ { 0, 0 }, { 4, 0 }, { 0, 8 }, { 4, 8 } }) do list[#list + 1] = cut(CAPTAIN, p[1], p[2]) end
  local more2 = {
    { "CCCC", "CCCC", "CKKC", "CCCC", "CCCC", "CCKK", "CCCC", "CCCC" }, -- 82 water
    { "WWWW", ",W,,", ",W,,", "WWWW", ",W,,", ",W,,", ",W,,", ",W,," }, -- 83 rail
    { "ORRK", "ORRK", "ORRK", "ORRK", "ORRK", "ORRK", "ORRK", "ORRK" }, -- 84 curtain
    { ",WW,", "WKKW", "WKOW", "WKOW", "WOKW", "WKKW", "WKKW", ",WW," }, -- 85 dial
    { ",,,,", "WWWW", "OOOO", "OOOO", "OOOO", "OOOO", "WWWW", ",,,," }, -- 86 pipe, horizontal
    { ",WOW", ",WOW", ",WOW", ",WOW", ",WOW", ",WOW", ",WOW", ",WOW" }, -- 87 pipe, vertical
  }
  for _, t in ipairs(more2) do list[#list + 1] = t end
  local BED = {                                                       -- 88-89 a sunbed, taken
    ",,,,,,,,",
    "W,,,,,,,",
    "WW,,,,,,",
    ",WOWOWOW",
    ",WOWOWOW",
    ",WWWWWWW",
    ",W,,,,W,",
    ",W,,,,W,",
  }
  list[#list + 1] = cut(BED, 0, 0)
  list[#list + 1] = cut(BED, 4, 0)
  local more3 = {
    { ",,,,", ",WW,", "WWWW", "WUWW", "WWWW", "OOOO", ",,,,", ",,,," }, -- 90 a dish (under a cloche)
    { ",,,,", ",OW,", "OOWW", "OOWW", "O,,W", ",,W,", ",,W,", ",,W," }, -- 91 parasol top
    { ",,W,", ",,W,", ",,W,", ",,W,", ",,W,", ",,W,", ",,W,", ",OWO" }, -- 92 its pole
    { ",,,,", "WWW,", "W,W,", "WW,W", "W,W,", ",WWW", ",W,W", ",W,," }, -- 93 hieroglyphs (an eye, a bird)
    { ",O,,", "O,O,", "O,O,", ",O,,", "OOO,", ",O,W", ",O,W", ",OWW" }, -- 94 hieroglyphs (an ankh)
    { ",OO,", "OOOO", "WWWW", "OWWO", "OWWO", "OWWO", "OOOO", ",OO," }, -- 95 a round seal: "Inspected. T."
    { "OWWO", "WOOW", ",WW,", ",OO,", ",WW,", ",OO,", ",OO,", ",OO," }, -- 96 column top
    { ",OO,", ",OO,", ",OO,", ",OO,", ",OO,", ",OO,", ",OO,", ",OO," }, -- 97 column shaft
    { ",OO,", "OCCO", "COOC", "OKKO", "OOOO", "COOC", "OCCO", "COOC" }, -- 98 a mummy's case, top
    { "OCCO", "COOC", "OCCO", "COOC", ",OO,", ",CC,", ",OO,", ",OO," }, -- 99 ... bottom
    { ",O,,", ",OO,", ",YO,", "OYYO", ",YY,", "OOOO", ",OO,", ",OO," }, -- 100 torch
    { ",,,,", ",O,,", ",OK,", "OOK,", "OOOK", "WWWW", ",,,,", ",,,," }, -- 101 souvenir pyramids
    { ",,,,", "OO,,", "OK,,", "OOO,", "OOOO", "WWWW", ",,,," , ",,,," }, -- 102 souvenir sphinxes
    { "OOOO", ",OO,", "OOOO", "OWOW", "OOOO", "OWWO", ",OO,", ",OO," }, -- 103 pot
    SPIKES,                                                            -- 104 spikes
  }
  for _, t in ipairs(more3) do list[#list + 1] = t end
  local B = boulder(",")
  list[#list + 1] = cut(B, 4, 0)                                      -- 105 boulder, top right
  list[#list + 1] = cut(B, 0, 8)                                      -- 106 bottom left
  list[#list + 1] = cut(B, 4, 8)                                      -- 107 bottom right
  local more4 = {
    { "UUUU", "CCCC", "CUCC", "CCCC", "CCCU", "CCCC", "CCCC", "KKKK" }, -- 108 ice (floor)
    { ",UU,", ",GG,", ",GG,", "UGGU", "GGGG", ",GG,", "UGGU", "GGGG" }, -- 109 pine top
    { ",GG,", "UGGU", "GGGG", "GGGG", ",OO,", ",OO,", ",OO,", ",,,," }, -- 110 pine bottom
    { ",,,,", ",OO,", ",OO,", "OOOO", "WKKW", "WWOO", "WWWW", "OOOO" }, -- 111 snowman top (shades)
    { "WWWW", "WWKW", "WWWW", "WWKW", "WWWW", "WWWW", "UWWU", "UUUU" }, -- 112 snowman bottom
    { "W,,W", "O,,O", "O,,O", ",OO,", ",OO,", "O,,O", "O,,O", "W,,W" }, -- 113 skis on the wall
    { "WWWW", "UKKU", "UKKU", "UKOU", "UOKU", "UOOU", "UOWU", "UWWU" }, -- 114 fireplace
  }
  for _, t in ipairs(more4) do list[#list + 1] = t end
  local CAR = {                                                       -- 115-118 the cable car
    ",,,WW,,,",
    ",,,WW,,,",
    ",,WWWW,,",
    ",WWWWWW,",
    ",OOOOOO,",
    "OOOOOOOO",
    "OWUOOWUO",
    "OUUOOUUO",
    "OUUOOUUO",
    "OUUOOUUO",
    "OOOOOOOO",
    "OWWWWWWO",
    "OOOOOOOO",
    ",OOOOOO,",
    ",,,,,,,,",
    ",,,,,,,,",
  }
  for _, p in ipairs({ { 0, 0 }, { 4, 0 }, { 0, 8 }, { 4, 8 } }) do list[#list + 1] = cut(CAR, p[1], p[2]) end
  local more5 = {
    { ",,Y,", "Y,OY", "OYYO", "YOOY", "OOYO", "OOOO", "OYOO", "OOOO" }, -- 119 lava, the surface
    { "OOOO", "OROO", "OOOR", "OOOO", "ROOO", "OORO", "OOOO", "OOOR" }, -- 120 lava below
    { "YYYY", "OOYO", "OKOO", "OOOO", "YOOO", "OOKO", "OOOY", "KOOO" }, -- 121 the champagne cork (solid)
    { "WWWW", "OOWW", "O,W,", ",,,,", ",,,,", ",,,,", ",,,,", ",,,," }, -- 122 garland (bunting)
    { ",WW,", "WKOW", "WOKW", "WKKW", "WOOW", "WOKW", "WWWW", "WWWW" }, -- 123 lava lamp
  }
  for _, t in ipairs(more5) do list[#list + 1] = t end
  assert(#list == 124, "tiles: " .. #list)
  saveStrip("tiles", list, 4, 8, Size(2, 1), WALLPAPER)
end

------------------------------------------------------------------ hazard overlays (4x8)
-- Order = HAZARD_TYPES (tools/c64gfx.py): per type its armed tell, then its dealt-with look;
-- the Pharaoh's own traps are "passed" (a plaque). Same colours as tiles, '.' = transparent
-- (the room cell under it shows).
gen.hazards = function()
  local PASSED = { "OOOO", "WWWW", "OWWO", "OWWO", "OWWO", "OWWO", "OOOO", "...." }
  local NONE = { "....", "....", "....", "....", "....", "....", "....", "...." }
  local list = {
    { "..W.", "WWW.", "WKWW", "WWW.", "WKW.", "WWWO", "..O.", ".O.." }, -- electric: live socket, sparks, loose wire
    { "....", "WWW.", "OOO.", "WWW.", "OOO.", "WWW.", "....", "...." }, --   taped over
    { "....", "....", "W..W", "W..W", "WK.W", "WOOW", "WWWW", "...." }, -- bite: open bear trap
    { "....", "....", "....", "....", ".WW.", "WKWK", "WWWW", "...." }, --   sprung shut
    { ".OO.", "OUUO", "OWUO", "OUWW", "OUWW", "OUUO", "OUUO", ".OO." }, -- drown: a porthole with a handle
    { ".OO.", "OUUO", "OWUO", "WWWW", "WWWW", "OUUO", "OUUO", ".OO." }, --   bolted
    { "G.GG", "GGG.", ".GGG", ".OO.", "OKOO", "OOKO", "OOOO", ".OO." }, -- head: a coconut
    { "G.GG", "GGG.", ".GGG", "....", "....", "....", "....", "...." }, --   gone
    { "O...", "WO.W", ".WOW", "..W.", ".W.W", ".W.W", "W..W", "W..W" }, -- cut: a deckchair, half folded
    { "....", "....", "....", "....", "O...", "WOOO", "WWWW", ".W.W" }, --   flat
    { "....", "....", "....", "W.W.", "W.W.", "WWWW", "OOOO", "OOOO" }, -- impale: a massage mat, spines up
    { "....", "....", "....", "....", "....", "....", "OOOO", "OOOO" }, --   spines down
    { "....", "WWWW", "WKKW", "WWWW", "WKKW", "WWWW", ".O..", ".O.." }, -- squash: warning sign
    { "....", "WWWW", "WKKW", "OOOO", "WKKW", "WWWW", ".O..", ".O.." }, --   struck out
    { ".W..", "..W.", ".W..", "OOOO", "O.O.", "....", "WWWW", "W..W" }, -- fire: a sunbed, smoking
    { "....", "....", "....", "UUUU", "U.U.", "....", "WWWW", "W..W" }, --   cold
    { "WWWW", "WKOW", "WKKW", "WWWW", "W.WW", "W..W", "...W", "...." }, -- ice: air conditioning, icicles
    { "WWWW", "WKKW", "WKKW", "WWWW", "....", "....", "....", "...." }, --   off
    { ".W.W", "W.W.", "WWWW", "WOOW", ".WW.", ".WW.", ".WW.", "WWWW" }, -- poison: a cocktail, boiling
    { "....", "....", "WWWW", "WKKW", ".WW.", ".WW.", ".WW.", "WWWW" }, --   drunk
    { "WW..", "WW.U", "WWU.", "WWWW", "WWWW", ".WW.", ".WW.", ".WWW" }, -- suck: an aeroplane toilet, whistling
    { "WW..", "WW..", "WW..", "WWOO", "WWWW", ".WW.", ".WW.", ".WWW" }, --   lid down
    { "...W", "..WW", ".WW.", "WW..", "W.O.", "..O.", "..O.", "..O." }, -- catapult: a slide that goes up
    { "....", "....", "....", "....", "WWWW", ".O.O", ".O.O", ".O.O" }, --   flat
    { "....", "....", "OOOO", "OWWO", "OKWO", "OWKO", "OOOO", "...." }, -- evidence: the owner's folder
    NONE,                                                             --   taken
    { "....", ".WW.", "WWWW", "WWWW", "OOOO", ".OO.", "..O.", "...." }, -- alibi: an ice cream
    NONE,                                                             --   eaten
    { "W..W", ".WW.", "OWWO", "OWWO", "WWWW", "OWWO", "OWWO", "OWWO" }, -- the timeshare's free gift
    { "....", "O..O", ".OW.", "..W.", "WWWW", "OWWO", "OWWO", "OWWO" }, --   opened
  }
  local sp = {}
  for i, r in ipairs(SPIKES) do sp[i] = r:gsub(",", ".") end
  list[#list + 1] = sp                                                -- the Pharaoh's spikes
  list[#list + 1] = PASSED
  list[#list + 1] = cut(boulder("."), 0, 0)                           -- the boulder, top left
  list[#list + 1] = PASSED
  list[#list + 1] = { ".OO.", ".OO.", "WOOW", "WOOW", "WWWW", ".WW.", "....", "...." } -- a blade
  list[#list + 1] = PASSED
  list[#list + 1] = { "....", ".OO.", "WOOW", "W..W", "WWWW", "W..W", "WWWW", "...." } -- the cork's wire cage
  list[#list + 1] = NONE                                              --   gone
  assert(#list == 38, "hazards: " .. #list)
  saveStrip("hazards", list, 4, 8, Size(2, 1))
end

------------------------------------------------------------------ font (8x8 hires, 1:1)
-- Order = FONT_CHARS (tools/c64gfx.py). Bold, 2-pixel stems. Rows are 6 wide (centred,
-- a blank column each side), 7 wide (left) or 8 wide (as is); a missing row 8 is blank.
-- '#' = ink (white), anything else transparent.
gen.font = function()
  local G = {
    [" "] = {},
    A = { ".####.", "##..##", "##..##", "######", "##..##", "##..##", "##..##" },
    B = { "#####.", "##..##", "##..##", "#####.", "##..##", "##..##", "#####." },
    C = { ".####.", "##..##", "##....", "##....", "##....", "##..##", ".####." },
    D = { "####..", "##.##.", "##..##", "##..##", "##..##", "##.##.", "####.." },
    E = { "######", "##....", "##....", "#####.", "##....", "##....", "######" },
    F = { "######", "##....", "##....", "#####.", "##....", "##....", "##...." },
    G = { ".####.", "##..##", "##....", "##.###", "##..##", "##..##", ".#####" },
    H = { "##..##", "##..##", "##..##", "######", "##..##", "##..##", "##..##" },
    I = { ".####.", "..##..", "..##..", "..##..", "..##..", "..##..", ".####." },
    J = { "...###", "....##", "....##", "....##", "....##", "##..##", ".####." },
    K = { "##..##", "##.##.", "####..", "###...", "####..", "##.##.", "##..##" },
    L = { "##....", "##....", "##....", "##....", "##....", "##....", "######" },
    M = { "##...##", "###.###", "#######", "##.#.##", "##...##", "##...##", "##...##" },
    N = { "##..##", "###.##", "######", "######", "##.###", "##..##", "##..##" },
    O = { ".####.", "##..##", "##..##", "##..##", "##..##", "##..##", ".####." },
    P = { "#####.", "##..##", "##..##", "#####.", "##....", "##....", "##...." },
    Q = { ".####.", "##..##", "##..##", "##..##", "##.###", ".####.", "....##" },
    R = { "#####.", "##..##", "##..##", "#####.", "####..", "##.##.", "##..##" },
    S = { ".####.", "##..##", "##....", ".####.", "....##", "##..##", ".####." },
    T = { "######", "..##..", "..##..", "..##..", "..##..", "..##..", "..##.." },
    U = { "##..##", "##..##", "##..##", "##..##", "##..##", "##..##", ".####." },
    V = { "##..##", "##..##", "##..##", "##..##", "##..##", ".####.", "..##.." },
    W = { "##...##", "##...##", "##...##", "##.#.##", "#######", "###.###", "##...##" },
    X = { "##..##", "##..##", ".####.", "..##..", ".####.", "##..##", "##..##" },
    Y = { "##..##", "##..##", "##..##", ".####.", "..##..", "..##..", "..##.." },
    Z = { "######", "....##", "...##.", "..##..", ".##...", "##....", "######" },
    ["0"] = { ".####.", "##..##", "##.###", "######", "###.##", "##..##", ".####." },
    ["1"] = { "..##..", ".###..", "..##..", "..##..", "..##..", "..##..", "######" },
    ["2"] = { ".####.", "##..##", "....##", "...##.", "..##..", ".##...", "######" },
    ["3"] = { ".####.", "##..##", "....##", "..###.", "....##", "##..##", ".####." },
    ["4"] = { "...##.", "..###.", ".####.", "##.##.", "######", "...##.", "...##." },
    ["5"] = { "######", "##....", "#####.", "....##", "....##", "##..##", ".####." },
    ["6"] = { ".####.", "##....", "##....", "#####.", "##..##", "##..##", ".####." },
    ["7"] = { "######", "....##", "...##.", "..##..", "..##..", "..##..", "..##.." },
    ["8"] = { ".####.", "##..##", "##..##", ".####.", "##..##", "##..##", ".####." },
    ["9"] = { ".####.", "##..##", "##..##", ".#####", "....##", "...##.", ".###.." },
    ["."] = { "......", "......", "......", "......", "......", "..##..", "..##.." },
    [","] = { "......", "......", "......", "......", "......", "..##..", "..##..", ".##....." },
    ["!"] = { "..##..", "..##..", "..##..", "..##..", "..##..", "......", "..##.." },
    ["?"] = { ".####.", "##..##", "....##", "...##.", "..##..", "......", "..##.." },
    [":"] = { "......", "..##..", "..##..", "......", "..##..", "..##..", "......" },
    [";"] = { "......", "..##..", "..##..", "......", "..##..", "..##..", ".##..." },
    ["-"] = { "......", "......", "......", ".####.", "......", "......", "......" },
    ["'"] = { "..##..", "..##..", ".##...", "......", "......", "......", "......" },
    ["/"] = { "....##", "....##", "...##.", "..##..", ".##...", "##....", "##...." },
    ["Γ"] = { "######", "##....", "##....", "##....", "##....", "##....", "##...." },
    ["Δ"] = { "..##..", "..##..", ".####.", ".#..#.", "##..##", "##..##", "######" },
    ["Θ"] = { ".####.", "##..##", "##..##", "######", "##..##", "##..##", ".####." },
    ["Λ"] = { "..##..", "..##..", ".####.", ".#..#.", "##..##", "##..##", "##..##" },
    ["Ξ"] = { "######", "......", "......", ".####.", "......", "......", "######" },
    ["Π"] = { "######", "##..##", "##..##", "##..##", "##..##", "##..##", "##..##" },
    ["Σ"] = { "######", "##....", ".##...", "..##..", ".##...", "##....", "######" },
    ["Φ"] = { "...##...", ".######.", "##.##.##", "##.##.##", ".######.", "...##...", "...##..." },
    ["Ψ"] = { "##.##.##", "##.##.##", "##.##.##", ".######.", "...##...", "...##...", "...##..." },
    ["Ω"] = { ".#####.", "##...##", "##...##", "##...##", ".##.##.", "..#.#..", "###.###" },
  }
  local chars = { " ", "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P",
    "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9",
    ".", ",", "!", "?", ":", ";", "-", "'", "/", "Γ", "Δ", "Θ", "Λ", "Ξ", "Π", "Σ", "Φ", "Ψ", "Ω" }
  assert(#chars == 56)
  local frames = {}
  for i, ch in ipairs(chars) do
    local g = assert(G[ch], "font: no glyph for " .. ch)
    local rows = {}
    for y = 1, 8 do
      local r = g[y] or "......"
      if #r == 6 then r = "." .. r .. "." elseif #r == 7 then r = r .. "." end
      assert(#r == 8, "font " .. ch .. " row " .. y)
      rows[y] = r:gsub("#", "W")
    end
    frames[i] = rows
  end
  saveStrip("font", frames, 8, 8, Size(1, 1))
end

------------------------------------------------------------------ sprites (12x21 multicolour)
-- Each frame: transparent '.', black K (outlines), skin S, and ONE more colour of its own.
-- A person stands in columns 3-10 / rows 6-21 here (1-based: the spec's columns 2-9, rows
-- 5-20), feet on the last row. A one-cell thing: columns 3-6, rows 6-13.
local BLANK = {}
for i = 1, 21 do BLANK[i] = "............" end

local function vflip(rows)
  local t = {}
  for i = 1, #rows do t[i] = rows[#rows + 1 - i] end
  return t
end

-- Keep the given source rows (a list of row numbers), bottom-aligned on row 21.
local function pick(rows, list)
  local t = {}
  for i = 1, 21 - #list do t[#t + 1] = "............" end
  for _, n in ipairs(list) do t[#t + 1] = rows[n] end
  return t
end

local function range(a, b, t)
  t = t or {}
  for i = a, b do t[#t + 1] = i end
  return t
end

local function rowsOf(...)
  local t = {}
  for _, part in ipairs({ ... }) do for _, r in ipairs(part) do t[#t + 1] = r end end
  return t
end

-- Thanos, facing right. In the grids Y is his own colour (white on screen: the hard hat,
-- the Hawaiian shirt with its pink flowers, the socks), S his skin, K the rest (moustache,
-- shorts, sandals). Every frame's Y becomes white at the end unless it says otherwise.
local TH_HEAD = {
  "............",
  ".....KKK....",
  "....KYYYK...",
  "...KYYYYYK..",
  "...KYYYYYK..",
  "..KYYYYYYYKK",
  "...KKKKKKKK.",
  "...KSSSKKSK.",
  "...KKSSSSSSK",
  "...KSSSKKKK.",
  "...KSSSSKK..",
  "....KSSSK...",
}
-- the Hawaiian shirt, an arm swinging forward
local TH_BODY = {
  "...KYSYYYK..",
  "..KYYYSYSYK.",
  "..KSYSYYKSK.",
  "..KKYYYSYK..",
}
local TH_LEGS_A = { "..KKKKKKKK..", "..KKKKKKKK..", ".KSSK..KSSK.", ".KYYK...KYYK", ".KKKK...KKKK" }
local TH_LEGS_B = { "...KKKKKKK..", "...KKKKKKK..", "...KSSKSSK..", "...KYYKYYK..", "...KKKKKKKK." }
local TH_WALK_A = rowsOf(TH_HEAD, TH_BODY, TH_LEGS_A)
local TH_STD = rowsOf(TH_HEAD, TH_BODY, TH_LEGS_B)
-- arms flung up (leaping, lifted, launched)
local TH_ARMS_UP = {
  "KSKYSYYYYKSK",
  "KYKYYSYYSKYK",
  ".KKSYYYSYKK.",
  "..KYYSYYYK..",
}
local TH_CLIMB_A = {
  "............",
  ".KK..KKK....",
  "KSSKKYYYK...",
  "KSSKYYYYYK..",
  ".KSKYYYYYK..",
  ".KSKYYYYYYK.",
  ".KSKKKKKKKK.",
  ".KSKKKKKKKK.",
  ".KYKKKKKKK..",
  ".KYYKKSSK.KK",
  ".KYSYKKKKSSK",
  ".KYYYSKYSKSK",
  ".KSYYYKYYKK.",
  ".KYYSYKSYYK.",
  ".KKKKKKKKKK.",
  "..KKKKKKKK..",
  "..KSSK.KYYK.",
  "..KSSK.KKKK.",
  "..KYYK......",
  "..KKKK......",
  "............",
}

-- The first game's Thanos (hi-vis vest, clipboard): burnt to a crisp and in the ice he is
-- the same man, so those frames are left as they were.
local OLD_STD = rowsOf(TH_HEAD, {
  "...KYKKKKKK.",
  "..KYYKYKYYK.",
  "..KYYKSSKYK.",
  "..KYYYKKKKK.",
}, { "...KKKKKKK..", "...KYYYYK...", "...KYYKYK...", "...KYKKYK...", "...KKKKKKK.." })

-- Y -> white (Thanos's own colour), for the frames that keep Y as it is.
local function whiteY(rows) return recolour(rows, { Y = "W" }) end

gen.thanos = function()
  saveStrip("thanos", { whiteY(TH_WALK_A), whiteY(TH_STD), whiteY(TH_CLIMB_A), whiteY(mirror(TH_CLIMB_A)) }, 12, 21)
end

------------------------------------------------------------------ trap vignettes
-- Order = VF_* (the CPC's src/vignette.asm).
gen.vignettes = function()
  local S = TH_STD
  local V = {}
  local keepY = {}
  local function add(f, keep) V[#V + 1] = f; if keep then keepY[#V] = true end end

  -- 0 zapped: lit up white, hat blown off, hair on end, sparks
  add(over(recolour(S, { Y = "W" }), {
    "..KKKK...W..",
    ".KWWWWK.....",
    "KKKKKKKK.W..",
    "...W.W.W....",
    "...WWWWWW...",
    "..KWWWWWWK..",
    "...KKKKKKK..",
    "...KSSSSKSK.",
    [12] = "W...........",
    [14] = "...........W",
    [17] = "W...........",
  }))
  -- 1 x-ray: the skeleton shows
  add({
    "............",
    "....W.W.W...",
    "............",
    "....KWWWK...",
    "...KWWWWWK..",
    "...KWKWKWK..",
    "...KWWWWWK..",
    "....KWKWK...",
    ".....WWW....",
    "......W.....",
    "...WWWWWWW..",
    "......W.....",
    "..W.WWWWW.W.",
    "..W...W...W.",
    "..W.WWWWW.W.",
    "......W.....",
    "....WWWWW...",
    "....W...W...",
    "....W...W...",
    "....W...W...",
    "...WW...WW..",
  })
  -- 2 singed and smoking, still unimpressed
  add(over(recolour(S, { Y = "E", S = "K" }), {
    "........E.E.",
    ".........E..",
    "..........E.",
    "............",
    "............",
    "............",
    "............",
    "........E...",
  }))
  -- 3-4 bitten: a bear trap clamps his front foot; he hops
  local trap = { [18] = ".......KYKYK", [19] = ".......YKYKY", [20] = ".......KYYYK", [21] = "......KKKKKK" }
  add(over(TH_WALK_A, trap))
  add(over(shift(over(TH_WALK_A, trap), -2), {
    "..........Y.",
    "..........Y.",
    "..........Y.",
    "............",
    "..........Y.",
    [6] = "...KSSSSKSK.",
  }))
  -- 5 bandaged ankle
  add(over(S, { [19] = "......KYYYK.", [20] = "......KYYYK." }))
  -- 6 drowning: up to the chin, blowing bubbles
  add(over(shift(recolour(S, { Y = "C" }), 6), {
    "........C...",
    ".......C.C..",
    "........C...",
    "..........C.",
    ".........C.C",
    "..........C.",
    "............",
    "............",
    "............",
    "............",
    "............",
    "............",
    "............",
    "............",
    "............",
    ".........KKK",
    "..........KS",
  }))
  -- 7 bobbing, a rubber duck he did not bring on his hat (a yellow frame)
  add(over(shift(S, 6), {
    "............",
    "....KKK.....",
    "...KYYYK....",
    "...KYKYSS...",
    "...KYYYKK...",
    ".KKKYYYK....",
    "KYYYYYYYK...",
    ".KKYYYYK....",
  }), true)
  -- 8 dripping wet
  add(over(recolour(S, { Y = "C" }), {
    [7] = "..C.......C.",
    [9] = "..C........C",
    [11] = "............",
    [13] = ".C.........C",
    [15] = "...........C",
    [17] = ".C..........",
    [19] = "C...........",
  }))
  -- 9 the lamp lands on his hat
  add(over(S, {
    ".....K......",
    ".....K......",
    "....KYK.....",
    "...KYYYK....",
    "..KYYYYYK...",
    "..KKKKKKKK..",
    "....KYYK....",
  }))
  -- 10 squashed like an accordion
  add(pick(rowsOf(TH_HEAD, {
    "..KYKYKYKYK.",
    "..KKYKYKYKK.",
    "..KYKYKYKYK.",
    "...KKKKKKKK.",
  }), range(1, 16)))
  -- 11 stars round his head
  add(over(S, {
    "..Y.......Y.",
    ".YYY.....YYY",
    "..Y...Y...Y.",
    ".....YYY....",
    "......Y.....",
    "............",
    "............",
    "...KSSKKKSK.",
  }))
  -- 12 the doors slam on him
  local function doors(base, knob)
    local t = {}
    for i, r in ipairs(base) do
      if i >= 2 then
        local l = knob and i == 13 and "KYKY" or "KYYK"
        local rr = knob and i == 13 and "YKYK" or "KYYK"
        t[i] = l .. r:sub(5, 8) .. rr
      else t[i] = r end
    end
    return t
  end
  add(doors(S, true))
  -- 13 cut in two halves: the top slides off
  do
    local top = hshift(shift(S, -1), 2)
    local t = {}
    for i = 1, 21 do t[i] = (i <= 13) and top[i] or S[i] end
    t[14] = "..KKKKKKKK.."
    add(t)
  end
  -- 14 taped back together
  add(over(S, { [13] = ".SSSSSSSSSS.", [14] = ".SKSKSKSKSK." }))
  -- 15 sits down (on a spike)
  local SIT = {
    ".....KKK....",
    "....KYYYK...",
    "...KYYYYYK..",
    "...KYYYYYK..",
    "..KYYYYYYYKK",
    "...KKKKKKKK.",
    "...KSSSSKSK.",
    "...KKSSSSSSK",
    "...KSSSKKKK.",
    "...KSSSKSK..",
    "....KSSSK...",
    "...KYSYYYK..",
    "..KYYSYYSYK.",
    "..KSYYYSYKSK",
    "..KKKKKKKKKK",
    "..KKKKKKKKSK",
  }
  add(rowsOf({ "............", "............", "............" }, SIT, {
    "..Y......KYK",
    ".YYY.....KKK",
  }))
  -- 16 leaps up: arms flung up, legs dangling
  add(over(shift(rowsOf(TH_HEAD, TH_ARMS_UP, TH_LEGS_A), -1), {
    [7] = "...KSSSSKSK.",
    [10] = "...KSSSKSK..",
    [19] = "..Y......Y..",
    [21] = "...Y....Y...",
  }))
  -- 17 a plaster on his behind
  add(over(S, { [16] = "..SKS.......", [17] = "...S........", [18] = "..SKS......." }))
  -- 18 the walls close in
  local function walls(base)
    local t = {}
    for i, r in ipairs(base) do
      local m = (i % 4 == 0) and "KKK" or ((i % 4 == 2) and "YKY" or "YYY")
      t[i] = m .. "K" .. r:sub(5, 8) .. "K" .. m
    end
    return t
  end
  add(walls(S))
  -- 19 pancake
  add(pick({
    "...KKKKKK...",
    "..KYYYYYYK..",
    ".KYYYYYYYYKK",
    "KKSSKKSSKKSK",
    "KSSSSSSSSSSK",
    "KYSYYSYYSYYK",
    "KKKKKKKKKKKK",
  }, range(1, 7)))
  -- 20 springs back up
  add(rowsOf({
    "....KKK.....",
    "...KYYYK....",
    "..KYYYYYK...",
    "..KYYYYYK...",
    ".KYYYYYYYKK.",
    "..KKKKKKKK..",
    "..KSSSSKSK..",
    "..KKSSSSSSK.",
    "..KSSSKKKK..",
    "..KSSSSKK...",
    "...KSSSK....",
    "..KYSYYSYK..",
    "..KYYSYYYK..",
    "...KKKKKK...",
    "....KYYK....",
    "...KYKKYK...",
    "....KYYK....",
    "...KYKKYK...",
    "....KYYK....",
    "...KYKKYK...",
    "...KKKKKK...",
  }))
  -- 21 fireball (with his eyes in it): a yellow frame
  add(shift(pick({
    "...S....S...",
    "...SS..SS.S.",
    ".S.SSKSSSKS.",
    ".SKSSSSSSSK.",
    ".KSSYYYYSSSK",
    "KSSYYYYYYSSK",
    "KSYYYYYYYYSK",
    "KSYYKYYKYYSK",
    "KSYYYYYYYYSK",
    "KSYYYYYYYYSK",
    "KSSYYYYYYSSK",
    ".KSSYYYYSSK.",
    "..KSSSSSSK..",
    "...KKKKKK...",
  }, range(1, 14)), -1), true)
  -- 22-23 a charred briquette with one unimpressed eye, then smoking (the first game's)
  local bri = over(recolour(OLD_STD, { Y = "D", S = "D" }), { [8] = "...KDDDKSDK." })
  add(bri)
  add(over(bri, { "..........D.", ".........D.D", "..........D." , ".........D.." }))
  -- 24-26 frozen: in an ice block, cracking (the first game's), then shards
  local ice = {}
  for i = 1, 21 do
    local r = recolour(OLD_STD, { Y = "C" })[i]
    if i >= 2 then
      local t = ""
      for x = 1, 12 do
        local c = r:sub(x, x)
        if x == 1 or x == 12 or i == 2 or i == 21 then c = "K"
        elseif c == "." then c = "C" end
        t = t .. c
      end
      r = t
    end
    ice[i] = r
  end
  ice = over(ice, { [4] = ".........KC.", [5] = "..........K." })
  add(ice)
  add(over(ice, {
    [3] = "....K.......",
    [4] = ".....K......",
    [5] = "....K.......",
    [12] = "..........K.",
    [13] = ".........K..",
    [14] = "..........K.",
    [17] = ".K..........",
    [18] = "..K.........",
  }))
  add(over(recolour(S, { Y = "C" }), {
    "C..........C",
    ".C........C.",
    "............",
    "C..........C",
    [16] = "C..........C",
    [17] = ".C........C.",
    [19] = "C..........C",
  }))
  -- 27-28 poisoned: green, wobbling left and right; 29 deflated
  local green = recolour(S, { Y = "G", S = "G" })
  local function lean(rows, dir)
    local t = {}
    for i, r in ipairs(rows) do
      local n = (i <= 8) and 2 * dir or ((i <= 15) and dir or 0)
      t[i] = hshift({ r }, n)[1]
    end
    return t
  end
  add(lean(green, -1))
  add(lean(green, 1))
  add(pick({
    "...KKKKK....",
    "..KGGGGGK...",
    ".KGGGGGGGKK.",
    "..KKKKKKKKK.",
    "..KGGKGKGK..",
    "..KGGGGGGGK.",
    "..KGGKKKKK..",
    ".KGGGGGGGGK.",
    "KGGKGGGGKGGK",
    "KKKKKKKKKKKK",
  }, range(1, 10)))
  -- 30 lifted by suction; 31 only his legs show; 32 upside down
  add(over(shift(rowsOf(TH_HEAD, TH_ARMS_UP, TH_LEGS_A), -2), {
    [7] = "...KSSSSKSK.",
    [10] = "...KSSSKSK..",
    [18] = "Y..........Y",
    [19] = ".Y........Y.",
    [20] = "Y..........Y",
    [21] = ".Y........Y.",
  }))
  add(rowsOf({
    "..KKKKKKKK..",
    "..KKKKKKKK..",
    "..KSSKKSSK..",
    "..KSSK.KSSK.",
    ".KSSK..KSSK.",
    ".KYYK...KYYK",
    ".KKKK...KKKK",
    "............",
    "...Y.....Y..",
    "............",
    "..Y.......Y.",
  }, { "............", "............", "............", "............", "............",
       "............", "............", "............", "............", "............" }))
  add(vflip(over(S, { [8] = "...KSSSSKSK." })))
  -- 33 crouched on the catapult; 34 launched; 35 landed with plaster and feathers
  add(pick(rowsOf(TH_HEAD, {
    "...KYSYYYK..",
    "..KYYSYYSYK.",
    "..KSYYYYSKKK",
    "..KKKKKKKSSK",
    "..KKKKKKKKKK",
    "KKKKKKKKKKKK",
    "KYYYYYYYYYYK",
    "KKKKKKYKKKKK",
    ".....KYK....",
  }), range(1, 21)))
  add(over(shift(rowsOf(TH_HEAD, TH_ARMS_UP, TH_LEGS_B), -1), {
    [17] = "Y..........Y",
    [18] = "............",
    [19] = "Y...........",
    [20] = "...........Y",
    [21] = "............",
  }))
  add(over(S, {
    ".Y.......Y..",
    "YY.SKS..YY..",
    "....S.......",
    "...SKS......",
    [7] = "..........Y.",
    [8] = ".........YY.",
    [14] = "Y...........",
    [15] = "YY..........",
  }))
  -- 36 reading the owner's papers; 37 on the phone
  add(over(S, {
    [7] = "......KKKKKK",
    [8] = "......KYYYYK",
    [9] = "......KYKKYK",
    [10] = "......KYYYYK",
    [11] = "......KYKKYK",
    [12] = "......KYYYYK",
    [13] = "......KSKKSK",
    [14] = "......KSKKSK",
  }))
  add(over(S, {
    [7] = "...KSSSSKSK.",
    [8] = "..KKKSSSSSSK",
    [9] = "..KSKSSKKKK.",
    [10] = "..KSKSSSKK..",
    [11] = "..KKKSSSK...",
    [12] = "..KSSK......",
  }))
  -- 38-39 riding the champagne cork out of the volcano: sitting on it, in flight, the foam
  -- spraying behind. The cork is skin-coloured (the nearest the sprite has to cork).
  local ride = rowsOf({ "............", "............" }, { table.unpack(SIT, 1, 14) })
  add(rowsOf(ride, {
    "Y.Y.KKKKKKK.",
    ".YYKSSKSSSSK",
    "Y.YKSSSSKSSK",
    ".Y.KSKSSSSSK",
    "Y...KKKKKKK.",
  }))
  add(rowsOf(ride, {
    ".Y.YKKKKKKK.",
    "Y.YKSSSKSSSK",
    ".YYKSKSSSSSK",
    "Y.YKSSSSKSSK",
    ".Y..KKKKKKK.",
  }))
  assert(#V == 40, "vignettes: " .. #V)
  for i, f in ipairs(V) do if not keepY[i] then V[i] = whiteY(f) end end
  saveStrip("vignettes", V, 12, 21)
end

------------------------------------------------------------------ outdoor-scene people
-- Order = AF_* people frames. Front-facing; 'X' in the templates = the frame's own colour.
local BODY_DOWN = {
  [13] = "..KXXXXXK...",
  [14] = ".KXXXXXXXK..",
  [15] = "KXKXXXXXKXK.",
  [16] = "KXKXXXXXKXK.",
  [17] = "KXKXXXXXKXK.",
  [18] = "KSKXXXXXKSK.",
  [19] = "..KXXKXXK...",
  [20] = "..KXXKXXK...",
  [21] = "..KKK.KKK...",
}
local BODY_UP = {
  [5] = "KKK.....KKK.",
  [6] = "KSK.....KSK.",
  [7] = "KXK.....KXK.",
  [8] = "KXK.....KXK.",
  [9] = "KXK.....KXK.",
  [10] = "KXK.....KXK.",
  [11] = "KXK.....KXK.",
  [12] = "KXK.....KXK.",
  [13] = "KXKXXXXXKXK.",
  [14] = ".KXXXXXXXK..",
  [15] = "..KXXXXXK...",
  [16] = "..KXXXXXK...",
  [17] = "..KXXXXXK...",
  [18] = "..KXXXXXK...",
  [19] = "..KXXKXXK...",
  [20] = "..KXXKXXK...",
  [21] = "..KKK.KKK...",
}
-- person(own colour letter, body template, head, extra overlays...)
local function person(col, body, head, ...)
  local f = over(BLANK, head)
  f = over(f, body)
  for _, o in ipairs({ ... }) do f = over(f, o) end
  return recolour(f, { X = col })
end

gen.people = function()
  local P = {}
  local function add(f) P[#P + 1] = f end
  -- Don Mustachio, the owner: white boater, a moustache to match, a white suit, black tie
  local DON = {
    [2] = "...KKKKK....",
    [3] = "..KXXXXXK...",
    [4] = "..KKKKKKK...",
    [5] = "KKXXXXXXXKK.",
    [6] = ".KKSSSSSKK..",
    [7] = ".KSKSSSKSK..",
    [8] = "XKSSSKSSSKX.",
    [9] = ".XXXXXXXXX..",
    [10] = "..KSKKKSK...",
    [11] = "...KKKKK....",
    [12] = "...KXKXK....",
  }
  -- ... and after the wind has been: bald, and a lip nobody has seen since 1974
  local BARE = {
    [4] = "...KKKKK....",
    [5] = "..KSSSSSK...",
    [6] = ".KSSSSSSSK..",
    [7] = ".KSKSSSKSK..",
    [8] = ".KSSSKSSSK..",
    [9] = ".KSSSSSSSK..",
    [10] = "..KSKKKSK...",
    [11] = "...KKKKK....",
    [12] = "...KXKXK....",
  }
  local TIE = { [13] = ".....K......", [14] = ".....K......", [15] = "....KKK.....", [16] = ".....K......" }
  local TALK = {
    [6] = ".........KK.",
    [7] = "........KSSK",
    [8] = "........KSK.",
    [9] = "........KXK.",
    [10] = "........KXK.",
    [11] = "........KXK.",
    [12] = "........KXK.",
    [13] = "........KXK.",
    [14] = "........KXK.",
    [15] = "........K__.",
    [16] = "........K__.",
    [17] = "........K__.",
    [18] = "........K__.",
  }
  add(person("W", BODY_DOWN, DON, TIE))                                -- 0 idle
  add(person("W", BODY_DOWN, DON, TIE, TALK))                          -- 1 talking
  add(person("W", BODY_DOWN, DON, TIE, {                               -- 2 the big scissors
    [8] = "..........XK",
    [9] = ".........XK.",
    [10] = "..........XK",
    [11] = ".........KKK",
    [12] = ".........XKX",
    [13] = ".........KXK",
    [14] = "........KSK.",
    [15] = "........K__.", [16] = "........K__.", [17] = "........K__.", [18] = "........K__.",
  }))
  add(person("W", BODY_DOWN, DON, TIE, {                               -- 3 shrugging
    [12] = "S.........S.",
    [13] = "KK.KXXXXKKK.",
    [14] = "KXKXXKXXXKXK",
    [15] = ".KXXXKXXXXK.",
    [16] = "..KXXKXXK...",
    [17] = "..KXXXXXK...",
    [18] = "..KXXXXXK...",
  }))
  -- 4-5 a tourist with a sun hat and a sundress: idle, cheering
  local SUNHAT = {
    [3] = "....KKK.....",
    [4] = "...KXXXK....",
    [5] = ".KKXXXXXKK..",
    [6] = "KXXXXXXXXXK.",
    [7] = ".KKSSSSSKK..",
    [8] = "..KSKSKSK...",
    [9] = "..KSSSSSK...",
    [10] = "..KSKKKSK...",
    [11] = "...KSSSK....",
    [12] = "....KSK.....",
  }
  local DRESS = { [19] = "..KXXXXXK...", [20] = ".KXXXXXXXK..", [21] = "..KKK.KKK..." }
  add(person("Y", BODY_DOWN, SUNHAT, DRESS))
  add(person("Y", BODY_UP, SUNHAT, DRESS, { [10] = "..KSKSKSK...", [11] = "...KSKSK...." }))
  -- 6-7 a tourist in a cap with a camera round his neck
  local MAN = {
    [3] = "...KKKKK....",
    [4] = "..KXXXXXK...",
    [5] = ".KXXXXXXXK..",
    [6] = ".KKKKKKKKK..",
    [7] = "..KSSSSSK...",
    [8] = "..KSKSKSK...",
    [9] = "..KSSSSSK...",
    [10] = "..KSKKKSK...",
    [11] = "...KSSSK....",
    [12] = "....KSK.....",
  }
  local CAMERA = { [13] = "...KXKXK....", [14] = "..KKKKKKK...", [15] = "..KKSSKKK...", [16] = "..KKKKKKK..." }
  add(person("G", BODY_DOWN, MAN, CAMERA))
  add(person("G", BODY_UP, MAN, CAMERA, { [10] = "..KSSKSSK...", [11] = "...KSKSK...." }))
  -- 8-9 a kid in a rubber ring
  local KID = {
    [7] = "...XXKXX....",
    [8] = ".....K......",
    [9] = "...KKKKK....",
    [10] = "..KXXXXXK...",
    [11] = "..KSSSSSK...",
    [12] = "..KSKSKSK...",
    [13] = "..KSKKKSK...",
    [14] = "...KSSSK....",
    [15] = "..KXXXXXK...",
    [16] = ".KSKKKKKSK..",
    [17] = ".KSXXXXXSK..",
    [18] = "..KKKKKKK...",
    [19] = "...KSKSK....",
    [20] = "...KSKSK....",
    [21] = "..KKK.KKK...",
  }
  local RING = { [16] = "KXSXSXSXSXK.", [17] = "KSXSXSXSXSK.", [18] = ".KKKKKKKKK.." }
  add(person("C", {}, KID, RING))
  add(person("C", {}, KID, {
    [11] = "KKKSSSSSKKK.",
    [12] = "KSKSKSKSKSK.",
    [13] = "KSKSKKKSKSK.",
    [14] = ".KSKSSSKSK..",
    [15] = "..KXXXXXK...",
    [7] = "....XKX.....",
  }, RING))
  -- 10-12 Bambis the nephew: cap on backwards, shades, phone always out
  local BAMBIS = {
    [4] = "...KKKKK....",
    [5] = "..KXXXXXK...",
    [6] = "..KXXXXXKXK.",
    [7] = "..KSSSSSKK..",
    [8] = "..KKKKKKK...",
    [9] = "..KSSSSSK...",
    [10] = "..KSSKKSK...",
    [11] = "...KSSSK....",
    [12] = "....KSK.....",
  }
  local PHONE = { [16] = "........KKK.", [17] = "........K__.", [18] = "........KSK." }
  add(person("L", BODY_DOWN, BAMBIS, PHONE, { [19] = "..KXXKXXK...", [20] = "..KXXK.KK...", [21] = "..KKK......." }))
  add(person("L", BODY_DOWN, BAMBIS, PHONE, { [19] = "..KXXKXXK...", [20] = "...KK.KXXK..", [21] = "......KKK..." }))
  add(person("L", BODY_DOWN, BAMBIS, {
    [2] = ".........KKK",
    [3] = ".........KXK",
    [4] = ".........KKK",
    [5] = ".........KSK",
    [6] = ".........KXK",
    [7] = ".........KXK",
    [8] = "........KXK.",
    [9] = "........KXK.",
    [10] = "..KSSKKKKXK.",
    [11] = "........KXK.",
    [12] = "........KXK.",
    [13] = "........KXK.",
    [14] = "........KXK.",
    [15] = "........K__.",
    [16] = "........K__.",
    [17] = "........K__.",
    [18] = "........K__.",
  }))
  -- 13, 14, 16: an entertainer of the fun team (the first game's workers, now in the
  -- holiday camp's light blue): cap, striped shirt, shorts, a big smile. Idle, about to throw,
  -- walking.
  local ENT = {
    [3] = "...KKKKK....",
    [4] = "..KXXXXXK...",
    [5] = "..KXXXXXKK..",
    [6] = ".KKKKKKKKKK.",
    [7] = "..KSSSSSK...",
    [8] = "..KSKSKSK...",
    [9] = "..KSSSSSK...",
    [10] = "..KSKKKSK...",
    [11] = "...KSSSK....",
    [12] = "....KSK.....",
  }
  local ENT_BODY = {
    [13] = "..KXXXXXK...",
    [14] = ".KXKKKKKXK..",
    [15] = "KSKXXXXXKSK.",
    [16] = "KSKKKKKKKSK.",
    [17] = "KSKXXXXXKSK.",
    [18] = "..KKKKKKK...",
    [19] = "..KSSKSSK...",
    [20] = "..KXXKXXK...",
    [21] = "..KKK.KKK...",
  }
  add(person("U", ENT_BODY, ENT))
  add(person("U", ENT_BODY, ENT, {
    [3] = "...KKKKK.KK.",
    [4] = "..KXXXXXKSSK",
    [5] = "..KXXXXXKKSK",
    [6] = ".KKKKKKKKKSK",
    [7] = "..KSSSSSK.KS",
    [8] = "..KSKSKSK.KS",
    [9] = "..KSSSSSK.KS",
    [10] = "..KSKKKSK.KS",
    [11] = "...KSSSK..KS",
    [12] = "....KSK...KS",
    [13] = "..KXXXXXKKX.",
    [15] = "KSKXXXXXKX..",
    [16] = "KSKKKKKKKK..",
    [17] = "KSKXXXXXK...",
  }))
  -- 15 Thanos ducking, front-facing, hands on his hat, in the lower row of cells
  add(whiteY({
    "............", "............", "............", "............", "............",
    "............", "............", "............", "............", "............",
    "............",
    "....KKKK....",
    "...KYYYYK...",
    ".KSKYYYYKSK.",
    ".KSYYYYYYSK.",
    "KYYYYYYYYYYK",
    ".KKKKKKKKKK.",
    "..KSKSSKSK..",
    ".KYSKKKKSYK.",
    "KYSYYKKYSYYK",
    "KKKKK..KKKKK",
  }))
  add(person("U", ENT_BODY, ENT, { [19] = "..KSSKSSK...", [20] = "...KK.KXXK..", [21] = "......KKK..." }))
  -- 17-21 Tasha: orange bouffant, sunglasses, a sundress with pink dots. 17 angry (front,
  -- steaming), 18-19 walking right, 20-21 walking left.
  local TASHA = {
    "............",
    "...KKKKK....",
    "..KXXXXXKK..",
    ".KXXXXXXXXK.",
    "KXXXXXXXXXXK",
    "KXXXKKKKKKK.",
    "KXXKSSSSSSK.",
    "KXXKKKKSKKKK",
    "KXXKKKKSKKK.",
    ".KXKSSSSSSSK",
    ".KXKSSSKKKK.",
    "..KKKSSSSK..",
    "...KXXXXK...",
    "..KXSXXSXK..",
    "..KXXSXXXK..",
    "..KSKXXSKSK.",
    "..KXXXSXXK..",
    ".KXSXXXXSXK.",
    ".KKKKKKKKKK.",
    "...KSK.KSK..",
    "...KKK.KKKK.",
  }
  local TASHA_B = over(TASHA, { [20] = "....KSSK....", [21] = "....KKKKK..." })
  add(recolour(over(BLANK, {
    "X.........X.",
    ".X.KKKKK.X..",
    "X.KXXXXXK..X",
    ".KXXXXXXXK..",
    "KXXXXXXXXXK.",
    "KXXKSSSKXXK.",
    "KXKKSSSKKXK.",
    "KXKSKSKSKXK.",
    "KXKSSSSSKXK.",
    ".KKSKKKSKK..",
    "...KSSSK....",
    "....KSK.....",
    "...KXXXK....",
    "..KXSXSXK...",
    ".KSKXXXKSK..",
    ".KSKXSXKSK..",
    "..KXXSXXK...",
    ".KXSXXXSXK..",
    ".KKKKKKKKK..",
    "...KSKSK....",
    "..KKK.KKK...",
  }), { X = "O" }))
  add(recolour(TASHA, { X = "O" }))
  add(recolour(TASHA_B, { X = "O" }))
  add(recolour(mirror(TASHA), { X = "O" }))
  add(recolour(mirror(TASHA_B), { X = "O" }))
  -- 22-23 Mrs Eternia on skis, to the right and to the left: a purple rinse, a scarf in the
  -- wind, poles; nobody has ever seen her stop
  local ETERNIA = {
    "............",
    ".....KKK....",
    "....KXXXK...",
    "...KXXXXXK..",
    "...KXSSSSK..",
    "...KSKSSKSK.",
    "....KSSSSK..",
    ".XXKKXXXK...",
    "XX.KXXXXXK..",
    "..KXXKXXSK..",
    "..KXXXXXKSK.",
    "..KXXXXXK.K.",
    "...KKKKK..K.",
    "...KXXK...K.",
    "....KXXK..K.",
    "...KXXK...K.",
    "...KSSK...K.",
    "...KKKK...K.",
    "..........KX",
    "XXXXXXXXXXX.",
    ".KKKKKKKKK..",
  }
  add(recolour(ETERNIA, { X = "P" }))
  add(recolour(mirror(ETERNIA), { X = "P" }))
  -- 24-25 Don Mustachio without his moustache and boater: idle, talking
  add(person("W", BODY_DOWN, BARE, TIE))
  add(person("W", BODY_DOWN, BARE, TIE, TALK))
  -- 26-27 the moustache, flying on its own, flapping
  add(person("W", {}, {
    [9] = "W..........W",
    [10] = "WW........WW",
    [11] = ".WWW....WWW.",
    [12] = "..WWWWWWWW..",
    [13] = "....WKKW....",
  }))
  add(mirror(person("W", {}, {
    [9] = "....WKKW....",
    [10] = "..WWWWWWWW..",
    [11] = ".WWW....WWW.",
    [12] = "WW........WW",
    [13] = "W..........W",
  })))
  assert(#P == 28, "people: " .. #P)
  saveStrip("people", P, 12, 21)
end

------------------------------------------------------------------ one-cell things
-- What the fun team throws, trap particles, and what comes rolling: columns 3-6, rows 6-13
-- (1-based).
gen.small = function()
  local function cell(rows, at)
    local t = {}
    for i = 1, 21 do t[i] = "............" end
    at = at or 6
    for i, r in ipairs(rows) do t[at + i - 1] = ".." .. r .. string.rep(".", 10 - #r) end
    return t
  end
  local L = {
    cell({ ".KK.", "KWSK", "WWSS", "WWWS", "SSWW", "SSSW", "KSWK", ".KK." }),     -- 0 beach ball
    cell({ ".KK.", "KSWK", "SSWW", "SSSW", "WWSS", "WWWS", "KWSK", ".KK." }),     -- 1 ... a quarter turn on
    cell({ "....", "....", ".YY.", "YKKY", "YYYY", ".YY.", "....", "...." }),     -- 2 frisbee
    cell({ "....", "....", "....", "YYYY", "YKKY", "YYYY", "....", "...." }),     -- 3 frisbee, edge on
    cell({ "....", "....", "WWWW", "WKWW", "KWKW", "WWWW", "....", "...." }),     -- 4 flip-flop
    cell({ ".WW.", "WKWW", "WWKW", "WKWW", "WWWW", "WWWW", "WWWW", ".WW." }),     -- 5 flip-flop, turned
    cell({ "..Y.", ".Y..", "YYYY", "..Y.", ".Y..", "Y...", "....", "...." }),     -- 6 spark
    cell({ ".WW.", "W..W", "W.WW", "W..W", ".WW.", "....", "....", "...." }),     -- 7 bubble
    cell({ "..O.", ".OO.", ".OOO", "OOSO", "OSSO", "OSSO", ".OO.", "...." }),     -- 8 flame
    cell({ "....", ".EE.", "EEEE", "EEKE", "EEEE", ".EE.", "....", "...." }),     -- 9 smoke puff
    cell({ "....", ".YY.", "YYYY", ".YY.", "Y..Y", "....", "....", "...." }),     -- 10 star
    cell({ "...C", "..CC", ".CC.", ".CC.", "CC..", "C...", "....", "...." }),     -- 11 ice shard
    cell({ ".WWW.", "WWWWW", "WKWKW", "WKWKW", "WWWWW", ".WKW.", ".W.W.", "....." }), -- 12 skull
    cell({ "...W", "..WW", ".WWW", ".WW.", "WW..", "W...", "W...", "...." }),     -- 13 feather
    cell({ ".KKKK.", "KWWWWK", "KWKKWK", "KK.KWK", "..KWWK", "..KWK.", "..KKK.", "..KWK.", "..KKK." }, 5), -- 14 "?"
    cell({ ".KK.", "KOKO", "OKOK", "OKOK", "OKOK", "OKOK", "KOKO", ".KK." }),     -- 15 barrel, rolling
    cell({ ".KK.", "KOOK", "KKKK", "OOOO", "OOOO", "KKKK", "KOOK", ".KK." }),     -- 16 ... the hoops round
    cell({ ".WW.", "WWWW", "WWKW", "WWWW", "WKWW", "WWWW", "WWWW", ".WW." }),     -- 17 snowball, rolling
    cell({ ".WW.", "WWWW", "WWWW", "WKWW", "WWWW", "WWKW", "WWWW", ".WW." }),     -- 18
    cell({ ".KK.", "KOOK", "OSSO", "OSOK", "OOOK", "OKOO", "KOOK", ".KK." }),     -- 19 a lump of lava, rolling
    cell({ ".KK.", "KOOK", "OOKO", "KOOO", "KOSO", "OSSO", "KOOK", ".KK." }),     -- 20
  }
  assert(#L == 21)
  saveStrip("small", L, 12, 21)
end

------------------------------------------------------------------ Lakis (2 x 16x32)
-- The trainee, phoning from the office: a hard hat two sizes too big, wide eyes, freckles,
-- a hopeful smile, a white shirt and a black tie, the handset at his ear. Face 0 mouth shut,
-- face 1 open; they differ only around the mouth. Each face is cut into four sprites
-- (columns 0-7 / 8-15, rows 0-20 / 21-31), all in white besides black and skin. Tile 73,
-- the bandage, is laid in front of them by the game.
gen.lakis = function()
  local function face(open)
    local rows = {}
    for y = 0, 31 do
      local r = ""
      for x = 0, 15 do
        local sx = 2 * x + 1                 -- in square-pixel units, 0-32
        local function ell(cx, cy, rx, ry) return ((sx - cx) / rx) ^ 2 + ((y + 0.5 - cy) / ry) ^ 2 end
        local ch = "."
        local sh = ell(16, 39, 15, 9)        -- shoulders: shirt and tie
        if sh <= 1 then ch = (sh > 0.85) and "K" or ((x == 7 or x == 8) and "K" or "W") end
        for _, ex in ipairs({ 4.5, 27.5 }) do                     -- ears
          local e = ell(ex, 18.5, 3, 3.2)
          if e <= 1 then ch = (e > 0.6) and "K" or "S" end
        end
        local fc = ell(16, 19.5, 10.5, 12)
        if fc <= 1 then
          ch = (fc > 0.82) and "K" or "S"
          for _, ex in ipairs({ 11, 21 }) do                      -- eyes, wide open
            local e = ell(ex, 16, 3.6, 3.2)
            if e <= 1 then ch = (e > 0.75) and "K" or "W" end
            if ell(ex + 0.5, 16.5, 1.8, 1.4) <= 1 then ch = "K" end
          end
          if y == 12 and (x == 4 or x == 5 or x == 10 or x == 11) then ch = "K" end -- brows, raised
          if (y == 21 and (x == 4 or x == 11)) or (y == 22 and (x == 5 or x == 10)) then ch = "K" end -- freckles
          if y == 20 and (x == 7 or x == 8) then ch = "K" end     -- nose
          if open then
            local m = ell(16, 25.5, 5, 3.2)
            if m <= 1 then ch = (y <= 24) and "W" or "K" end
          else
            if (y == 25 and x >= 6 and x <= 9) or (y == 24 and (x == 5 or x == 10)) then ch = "K" end
          end
        end
        local hat = ell(16, 11.5, 14.5, 11)                       -- the hat, two sizes too big
        if y <= 10 and hat <= 1 then
          ch = (hat > 0.84) and "K" or "W"
          if (x == 7 or x == 8) and y >= 2 then ch = "S" end      -- its ridge
        end
        if y >= 10 and y <= 12 and x <= 15 then                    -- the brim, the full width
          ch = (y == 12 or x == 0 or x == 15) and "K" or "W"
        end
        if x >= 13 and x <= 14 and y >= 15 and y <= 28 then        -- the handset
          ch = (x == 13 and y > 16 and y < 27) and "W" or "K"
        end
        r = r .. ch
      end
      rows[#rows + 1] = r
    end
    return rows
  end
  local a, b = face(false), face(true)
  local both = {}
  for i = 1, 32 do both[i] = a[i] .. b[i] end
  saveStrip("lakis", { both }, 32, 32)
end

------------------------------------------------------------------ run
for name, fn in pairs(gen) do
  if not ONLY or ONLY[name] then fn() end
end
