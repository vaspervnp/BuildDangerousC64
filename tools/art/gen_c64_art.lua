-- Build Dangerous (C64): every picture, painted from character grids. Run inside Aseprite
-- (via MCP), e.g.:
--   ONLY = { tiles = true }; dofile("\\\\wsl.localhost\\Ubuntu\\home\\vasilhs\\repos\\BuildDangerousC64\\tools\\art\\gen_c64_art.lua")
-- With ONLY unset every sheet is regenerated. Writes assets/gfx/<name>.aseprite (source) and
-- <name>.png (read by tools/c64gfx.py). See docs/art_spec.md for the rules.
--
-- One letter per pixel (pepto palette, tools/c64palette.py):
--   K black  W white  R red  C cyan  P purple  G green  B blue  Y yellow
--   O orange N brown  S light red (skin)  D dark grey  M grey  L light green
--   U light blue (in tiles: the building's wall colour)  E light grey  . transparent
-- In tiles, ',' = "the wallpaper here" (the pixel of tile 1 at the same place), so objects
-- hang on the wall pattern.

local root = "\\\\wsl.localhost\\Ubuntu\\home\\vasilhs\\repos\\BuildDangerousC64\\assets\\gfx\\"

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
-- Order = TILE_* (src/tiles.asm). K black, U wall colour, O orange (shared), plus ONE own
-- colour per cell from W R C P G B Y.
local WALLPAPER = { "KKKK", "KUKK", "UKUK", "KUKK", "KKKK", "KKKU", "UKUK", "KKKU" }

-- Clock dial: white rim, the time left as a yellow pie, emptying clockwise from 12.
local function dial(gone)
  local rows = {}
  for y = 0, 7 do
    local r = ""
    for x = 0, 3 do
      local dx, dy = (2 * x + 1) - 4, (y + 0.5) - 4
      local d = math.sqrt(dx * dx + dy * dy)
      local ch = "K"
      if d <= 4.2 then
        if d > 2.9 then ch = "Y"
        else
          local a = math.atan(dx, -dy)
          if a < 0 then a = a + 2 * math.pi end
          ch = (a / (2 * math.pi) < gone / 8) and "K" or "O"
        end
      end
      r = r .. ch
    end
    rows[#rows + 1] = r
  end
  return rows
end

gen.tiles = function()
  local STAIR_R = { "OOOO", "KUUU", "OUUK", "OUUK", "OUK,", "OUK,", "OK,,", "OK,," }
  local ESC_UP_R = { "WKWK", "OOOO", "OWOK", "WOWK", "OOK,", "OOK,", "OK,,", "OK,," }
  local ESC_DN_R = { "WKWK", "OOOO", "WOWK", "OWOK", "OOK,", "OOK,", "OK,,", "OK,," }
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
    { "KKKK", "KKKK", "KYYK", "YYOY", "YYYY", "YYYY", "KKKK", "KKKK" }, -- 11 HUD hat full
    { "KKKK", "KKKK", "KYYK", "YKKY", "YKKY", "YYYY", "KKKK", "KKKK" }, -- 12 hat empty
    { "KKKK", "WWWW", "WKKW", "WKKW", "WKKW", "WKKW", "WWWW", "KKKK" }, -- 13 checkbox empty
    { "KKKG", "OOOG", "OKGO", "GKGO", "OGKO", "OGKO", "OOOO", "KKKK" }, -- 14 checkbox ticked
    { "OOOO", "OGGG", "OGKG", "OKKK", "OGKG", "OGGG", "OGGG", "OGGG" }, -- 15 exit door top
    { "OGGG", "OGGG", "OGGG", "OGKG", "OGGG", "OGGG", "OGGG", "OGGG" }, -- 16 exit door bottom
    { "KKKK", "KKKK", "KYYK", "YYKY", "YYKY", "YYYY", "KKKK", "KKKK" }, -- 17 hat half
    { "KKKK", "WKKW", "WKKW", "KWWK", "KWWK", "WKKW", "WKKW", "KKKK" }, -- 18 Miss icon
  }
  for s = 0, 8 do list[#list + 1] = dial(s) end                       -- 19-27 clock dial
  local more = {
    { "KKKK", "KKKK", "KWKK", "WWWK", "KWKK", "KKKK", "KKKK", "KKKK" }, -- 28 star
    { "KYYK", "YYKK", "YKKK", "YKKK", "YKKK", "YYKK", "KYYK", "KKKK" }, -- 29 moon
    over(DOOR_B, { [1] = "OOOO", [3] = "RRRR", [4] = "RRRR", [5] = ".RR." }),      -- 30 ribbon across the door
    over(DOOR_B, { [1] = "OOOO", [3] = "R..R", [4] = "R..R", [5] = "R...", [6] = "...R" }), -- 31 ribbon cut
    { ",,,,", "YUKY", "YUKY", "OOOO", "UYKU", "UYKY", "OOOO", "O,,O" }, -- 32 shelf
    { ",G,,", "GG,G", ",GGG", "GKG,", ",,G,", "OOOO", "KOOK", ",OO," }, -- 33 plant
    { ",,,,", "O,,,", "O,,,", "OWWK", "OWWU", "OUUU", "OOOO", "O,,," }, -- 34 bed left
    { ",,,,", ",,,,", ",,,,", "KKKO", "UUUO", "UUUO", "OOOO", ",,,O" }, -- 35 bed right
    { "WWWW", "WOOW", "WOOW", "OOOO", "OOOO", "WOOW", "WOOW", "WWWW" }, -- 36 red cross
    { ",,,,", ",WWW", ",WUW", ",WWW", ",,W,", "OOOO", "O,,,", "O,,," }, -- 37 desk left
    { ",,,,", ",,,,", ",,,,", ",WW,", "KWWK", "OOOO", ",,KO", ",,,O" }, -- 38 desk right
    { ",O,,", ",O,,", "OOOO", "YKKY", "OOOO", "YKYK", ",,,,", ",,,," }, -- 39 chandelier
    { ",,,,", "WWWW", "WKWK", "WKWK", "WKWK", "WWWW", ",,,,", ",,,," }, -- 40 grille (decoy)
    { ",,,,", "OOOO", "OWOO", "KKKK", "OWOO", "OWOO", "KKKK", ",,,," }, -- 41 drum (decoy)
    { "WWWW", "WKKW", "WWWW", "WKKW", "WWWW", "WKKW", "WWWW", ",,,," }, -- 42 vent (decoy)
    STAIR_R,                                                          -- 43 stair rising right
    mirror(STAIR_R),                                                  -- 44 stair rising left
    ESC_UP_R,                                                         -- 45 escalator up, rising right
    mirror(ESC_UP_R),                                                 -- 46 ... rising left
    ESC_DN_R,                                                         -- 47 escalator down, rising right
    mirror(ESC_DN_R),                                                 -- 48 ... rising left
    { "YYYK", "OOOK", "OOOK", "KKKK", "YKYY", "OKOO", "OKOO", "KKKK" }, -- 49 title brick
    { "YYKK", "YYKK", "KYYK", "KYYK", "KKYY", "KKYY", "YKKY", "YKKY" }, -- 50 title barrier stripes
    { "CCCC", "CKCK", "CCCC", "CKKC", "KCCK", "CCCC", "KCKC", "CCCC" }, -- 51 title girder
    { ",,,W", "OOOK", "WKWK", "OOOK", "OKOO", "OOO,", "OKO,", "OOO," }, -- 52 slot machine
    { ",,,W", ",,,W", ",,W,", ",OW,", "OOOK", "OKO,", "OOO,", ",O,," }, -- 53 guitar
    { "OOOO", "OWOW", "KKKK", "KUUK", "UKKU", "UKKU", "KUUK", "OOOO" }, -- 54 amp
    { ",,,,", ",,,,", ",PPP", "PPPP", "PKKK", "PPPP", "OOOO", "O,,," }, -- 55 sofa left
    { ",,,,", ",,,,", "PPP,", "PPPP", "KKKP", "PPPP", "OOOO", ",,,O" }, -- 56 sofa right
    { "OOOO", "OUUO", "OUUO", "OUGO", "OGGO", "OOOO", ",,,,", ",,,," }, -- 57 framed picture
    { ",WW,", "WWKW", "WWKW", "WWKK", "WWWW", ",WW,", ",,,,", ",,,," }, -- 58 wall clock
    { "O,,O", ",OO,", "OOOO", "OCCO", "OCCO", "OCCO", "OOOO", "O,,O" }, -- 59 TV
    { "WWWW", "WWWW", "WWKW", "WWKW", "WWWW", "KKKK", "WWWW", "WWKW" }, -- 60 fridge top
    { "WWKW", "WWKW", "WWWW", "WWWW", "WWWW", "WWWW", "WWWW", "W,,W" }, -- 61 fridge bottom
    { ",,,,", ",GG,", "GGGG", "KKKK", "GKGG", "GKGG", "GKGG", "GGGG" }, -- 62 bin
    { "OOOO", "YUKY", "YUKY", "YUKY", "OOOO", "UYKU", "UYKY", "UYKY" }, -- 63 bookcase top
    { "OOOO", "KYUY", "KYUY", "KYUY", "OOOO", "OKKO", "OYKO", "OOOO" }, -- 64 bookcase bottom
    { ",CC,", "CCCC", "CKCC", "CCCC", "CCCC", ",CC,", "OOOO", "OOOO" }, -- 65 water cooler top
    { "OKOO", "OCOO", "OOOO", "OKKO", "OOOO", "OOOO", "OOOO", "O,,O" }, -- 66 water cooler bottom
    { ",,,,", ",,,,", "WWWW", "OOOO", "OUUU", "OOOO", "OOOO", "KOOO" }, -- 67 reception desk left
    { ",,,,", ",WW,", "WWWW", "OOOO", "UUUU", "OOOO", "OOOO", "OOOO" }, -- 68 reception desk middle
    { ",,,,", ",,,,", "WWWW", "OOOO", "UUUO", "OOOO", "OOOO", "OOOK" }, -- 69 reception desk right
  }
  for _, t in ipairs(more) do list[#list + 1] = t end
  assert(#list == 70, "tiles: " .. #list)
  saveStrip("tiles", list, 4, 8, Size(2, 1), WALLPAPER)
end

------------------------------------------------------------------ hazard overlays (4x8)
-- Order = HAZARD_TYPES (tools/c64gfx.py): per type its armed tell, then its disarmed look.
-- Same colours as tiles, '.' = transparent (the room cell under it shows).
gen.hazards = function()
  local list = {
    { "..W.", "WWW.", "WKWW", "WWW.", "WKW.", "WWWO", "..O.", ".O.." }, -- electric: live socket, sparks, loose wire
    { "....", "WWW.", "OOO.", "WWW.", "OOO.", "WWW.", "....", "...." }, --   taped over
    { "....", "....", "W..W", "W..W", "WK.W", "WOOW", "WWWW", "...." }, -- bite: open bear trap
    { "....", "....", "....", "....", ".WW.", "WKWK", "WWWW", "...." }, --   sprung shut
    { "OOOO", "OOOO", ".OC.", "..C.", "....", "..C.", "....", ".CC." }, -- drown: leaking pipe
    { "OWWO", "OWWO", "....", "....", "....", "....", "....", "...." }, --   taped
    { ".O..", "..Y.", ".O..", "..OO", ".OOO", "OOKK", ".YY.", "...." }, -- head: lamp on a frayed cord
    { ".O..", ".O..", ".O..", ".OO.", "OOOO", "OKKO", ".YY.", "...." }, --   cord fixed
    { "....", "OOOO", "ORRO", "OKKO", "OOOO", ".R..", "..R.", "...." }, -- cut: door sensor, red, sparking
    { "....", "OOOO", "OGGO", "OKKO", "OOOO", "....", "....", "...." }, --   green
    { "....", "....", "....", "..W.", "..W.", "OOWO", "OOOO", "O..O" }, -- impale: spike in the cushion
    { "....", "....", "....", "....", "....", "OOOO", "OOOO", "O..O" }, --   just a cushion
    { "....", "WWWW", "WKKW", "WWWW", "WKKW", "WWWW", ".O..", ".O.." }, -- squash: warning sign
    { "....", "WWWW", "WKKW", "OOOO", "WKKW", "WWWW", ".O..", ".O.." }, --   struck out
    { ".Y..", "..Y.", ".Y..", "....", "..Y.", ".YY.", ".OO.", "OOOO" }, -- fire: gas wisp, pilot light
    { "....", "....", "....", "....", "....", "....", ".OO.", "OOOO" }, --   off
    { "OOOO", "OKKO", "OOOO", "C.CC", "C..C", "...C", "....", "...." }, -- ice: frosting vent, icicles
    { "OOOO", "OKKO", "OOOO", "....", "....", "....", "....", "...." }, --   thawed
    { "....", "OOOO", "OGOO", "KKKK", "OOOO", "OOGO", "..G.", ".GGG" }, -- poison: leaking drum
    { "....", "OOOO", "OOOO", "KKKK", "OOOO", "OOOO", "....", "...." }, --   sealed
    { "WWWW", "WKKW", "WKKW", "WKKW", "WKKW", "WWWW", "W.W.", ".W.W" }, -- suck: vent, no grille
    { "WWWW", "WKKW", "WWWW", "WKKW", "WWWW", "WKKW", "WWWW", "...." }, --   grille back on
    { "....", "....", "....", "....", "OOOO", ".W..", "..W.", ".W.." }, -- catapult: loaded spring
    { "....", "....", "....", "....", "OOOO", ".OO.", ".OO.", ".OO." }, --   blocked
    { "....", "....", "OOOO", "OWWO", "OKWO", "OWKO", "OOOO", "...." }, -- evidence: the owner's folder
    { "....", "....", "....", "....", "....", "....", "....", "...." }, --   taken
  }
  assert(#list == 26, "hazards: " .. #list)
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

-- Inspector Thanos, facing right: hard hat, moustache, hi-vis jacket and trousers, clipboard.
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
local TH_BODY = {
  "...KYKKKKKK.",
  "..KYYKYKYYK.",
  "..KYYKSSKYK.",
  "..KYYYKKKKK.",
}
local function rowsOf(...)
  local t = {}
  for _, part in ipairs({ ... }) do for _, r in ipairs(part) do t[#t + 1] = r end end
  return t
end
local TH_LEGS_A = { "..KKKKKKKK..", "..KYYKKYYK..", ".KYYK..KYYK.", ".KYK....KYK.", ".KKK....KKKK" }
local TH_LEGS_B = { "...KKKKKKK..", "...KYYYYK...", "...KYYKYK...", "...KYKKYK...", "...KKKKKKK.." }
local TH_WALK_A = rowsOf(TH_HEAD, TH_BODY, TH_LEGS_A)
local TH_STD = rowsOf(TH_HEAD, TH_BODY, TH_LEGS_B)
local TH_CLIMB_A = {
  "............",
  ".KK..KKK....",
  "KSSKKYYYK...",
  "KSSKYYYYYK..",
  ".KYKYYYYYK..",
  ".KYKYYYYYYK.",
  ".KYKKKKKKKK.",
  ".KYKKKKKKKK.",
  ".KYKKKKKKK..",
  ".KYYKKSSK.KK",
  ".KYYYKKKKSSK",
  ".KYYYYKYYKSK",
  ".KYKKYKKYKK.",
  ".KYYYYKYYYK.",
  ".KKKKKKKKKK.",
  "..KYYKKYYK..",
  "..KYYK.KYYK.",
  "..KYYK.KKKK.",
  "..KYYK......",
  "..KKKK......",
  "............",
}

gen.thanos = function()
  saveStrip("thanos", { TH_WALK_A, TH_STD, TH_CLIMB_A, mirror(TH_CLIMB_A) }, 12, 21)
end

------------------------------------------------------------------ trap vignettes
-- Order = VF_* (the CPC's src/vignette.asm).
gen.vignettes = function()
  local S = TH_STD
  local V = {}
  local function add(f) V[#V + 1] = f end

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
  add(over(S, { [19] = "......SSS...", [20] = "......KSK..." }))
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
  -- 7 bobbing, a rubber duck he did not bring on his hat
  add(over(shift(S, 6), {
    "............",
    "....KKK.....",
    "...KYYYK....",
    "...KYKYSS...",
    "...KYYYKK...",
    ".KKKYYYK....",
    "KYYYYYYYK...",
    ".KKYYYYK....",
  }))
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
  add(rowsOf({ "............", "............", "............" }, {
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
    "...KYKKKKKK.",
    "..KYYKYKYYK.",
    "..KYYKSSKYK.",
    "..KYYYYYYYYK",
    "..KKKKKKKKYK",
    "..Y......KKK",
    ".YYY........",
  }))
  -- 16 leaps up: arms flung up, legs dangling
  add(over(shift(rowsOf(TH_HEAD, {
    "KSKYKKKKKKSK",
    "KYKYYKYKYKYK",
    ".KKYYYYYYKK.",
    "..KYYYKKKK..",
  }, TH_LEGS_A), -1), {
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
    "KYYYYYYYYYYK",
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
    "..KYKKKKKK..",
    "..KYYYYYYK..",
    "...KKKKKK...",
    "....KYYK....",
    "...KYKKYK...",
    "....KYYK....",
    "...KYKKYK...",
    "....KYYK....",
    "...KYKKYK...",
    "...KKKKKK...",
  }))
  -- 21 fireball (with his eyes in it)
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
  }, range(1, 14)), -1))
  -- 22-23 a charred briquette with one unimpressed eye, then smoking
  local bri = over(recolour(S, { Y = "D", S = "D" }), { [8] = "...KDDDKSDK." })
  add(bri)
  add(over(bri, { "..........D.", ".........D.D", "..........D." , ".........D.." }))
  -- 24-26 frozen: in an ice block, cracking, shards
  local ice = {}
  for i = 1, 21 do
    local r = recolour(S, { Y = "C" })[i]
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
  add(over(shift(rowsOf(TH_HEAD, {
    "KSKYKKKKKKSK",
    "KYKYYKYKYKYK",
    ".KKYYYYYYKK.",
    "..KYYYKKKK..",
  }, TH_LEGS_A), -2), {
    [7] = "...KSSSSKSK.",
    [10] = "...KSSSKSK..",
    [18] = "Y..........Y",
    [19] = ".Y........Y.",
    [20] = "Y..........Y",
    [21] = ".Y........Y.",
  }))
  add(rowsOf({
    "..KYYYYYYK..",
    "..KYYKKYYK..",
    "..KYYKKYYK..",
    "..KYYK.KYYK.",
    ".KYYK..KYYK.",
    ".KYK....KYK.",
    ".KKK....KKKK",
    "............",
    "...Y.....Y..",
    "............",
    "..Y.......Y.",
  }, { "............", "............", "............", "............", "............",
       "............", "............", "............", "............", "............" }))
  add(vflip(over(S, { [8] = "...KSSSSKSK." })))
  -- 33 crouched on the catapult; 34 launched; 35 landed with plaster and feathers
  add(pick(rowsOf(TH_HEAD, {
    "...KYKKKKKK.",
    "..KYYKYKYYK.",
    "..KYYKSSKYKK",
    "..KYYYYYYYYK",
    "..KKKKKKKKKK",
    "KKKKKKKKKKKK",
    "KYYYYYYYYYYK",
    "KKKKKKYKKKKK",
    ".....KYK....",
  }), range(1, 21)))
  add(over(shift(rowsOf(TH_HEAD, {
    "KSKYKKKKKKSK",
    "KYKYYKYKYKYK",
    ".KKYYYYYYKK.",
    "..KYYYKKKK..",
  }, TH_LEGS_B), -1), {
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
  -- 36 reading the owner's papers; 37 on the phone to Tasha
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
  assert(#V == 38, "vignettes: " .. #V)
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
local HEAD = {
  [5] = "...KKKKK....",
  [6] = "..KSSSSSK...",
  [7] = "..KSSSSSK...",
  [8] = "..KSKSKSK...",
  [9] = "..KSSSSSK...",
  [10] = "..KSKKKSK...",
  [11] = "...KSSSK....",
  [12] = "....KSK.....",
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
  -- the owner: bald, round, smug, light grey suit and a black tie
  local OWNER = {
    [4] = "...KKKKK....",
    [5] = "..KSSSSSK...",
    [6] = ".KSSSSSSSK..",
    [7] = ".KSKSSSKSK..",
    [8] = ".KSSSKSSSK..",
    [9] = ".KSKKKKKSK..",
    [10] = "..KSSSSSK...",
    [11] = "...KKKKK....",
    [12] = "...KXKXK....",
  }
  local TIE = { [13] = ".....K......", [14] = ".....K......", [15] = "....KKK.....", [16] = ".....K......" }
  add(person("E", BODY_DOWN, OWNER, TIE))
  add(person("E", BODY_DOWN, OWNER, TIE, {
    [6] = ".........KK.",
    [7] = "........KSSK",
    [8] = "........KSK.",
    [9] = ".KSSKKKSKXK.",
    [10] = "..KSKKKSKXK.",
    [11] = "........KXK.",
    [12] = "........KXK.",
    [13] = "........KXK.",
    [14] = "........KXK.",
    [15] = "........K__.",
    [16] = "........K__.",
    [17] = "........K__.",
    [18] = "........K__.",
  }))
  add(person("E", BODY_DOWN, OWNER, TIE, {
    [8] = "..........XK",
    [9] = ".........XK.",
    [10] = "..........XK",
    [11] = ".........KKK",
    [12] = ".........XKX",
    [13] = ".........KXK",
    [14] = "........KSK.",
    [15] = "........K__.", [16] = "........K__.", [17] = "........K__.", [18] = "........K__.",
  }))
  add(person("E", BODY_DOWN, OWNER, TIE, {
    [7] = ".KKKSSSKKK..",
    [8] = ".KSKSKSKSK..",
    [9] = ".KSSKKKSSK..",
    [12] = "S.........S.",
    [13] = "KK.KXXXXKKK.",
    [14] = "KXKXXXXXXKXK",
    [15] = ".KXXXXXXXXK.",
    [16] = "..KXXXXXK...",
    [17] = "..KXXXXXK...",
    [18] = "..KXXXXXK...",
  }))
  -- grandma: purple rinse in a bun, glasses, long dress
  local GRAN = {
    [2] = "....KKK.....",
    [3] = "...KXXXK....",
    [4] = "..KKXXXKK...",
    [5] = "..KXXXXXK...",
    [6] = ".KXXSSSXXK..",
    [7] = ".KXSSSSSXK..",
    [8] = "..KKKSKKK...",
    [9] = "..KSSSSSK...",
    [10] = "..KSKKKSK...",
    [11] = "...KSSSK....",
    [12] = "....KSK.....",
  }
  local DRESS = { [19] = "..KXXXXXK...", [20] = ".KXXXXXXXK..", [21] = "..KKK.KKK..." }
  add(person("P", BODY_DOWN, GRAN, DRESS))
  add(person("P", BODY_UP, GRAN, DRESS, { [10] = "..KSKSKSK...", [11] = "...KSKSK...." }))
  -- a man in a cap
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
  add(person("G", BODY_DOWN, MAN))
  add(person("G", BODY_UP, MAN, { [10] = "..KSSKSSK...", [11] = "...KSKSK...." }))
  -- a kid: propeller cap, striped shirt, shorts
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
  add(person("C", {}, KID))
  add(person("C", {}, KID, {
    [11] = "KKKSSSSSKKK.",
    [12] = "KSKSKSKSKSK.",
    [13] = "KSKSKKKSKSK.",
    [14] = ".KSKSSSKSK..",
    [15] = "..KXXXXXK...",
    [16] = "..KKKKKKK...",
    [17] = "..KXXXXXK...",
    [7] = "....XKX.....",
  }))
  -- Bambis the nephew: cap on backwards, shades, phone always out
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
  -- a last-minute worker: hard hat, beard, overalls; idle, tool up, walking
  local WORKER = {
    [3] = "....KKKK....",
    [4] = "...KXXXXK...",
    [5] = "..KXXXXXXK..",
    [6] = ".KKKKKKKKKK.",
    [7] = "..KSSSSSK...",
    [8] = "..KSKSKSK...",
    [9] = "..KKSSSKK...",
    [10] = "..KKKKKKK...",
    [11] = "...KKKKK....",
    [12] = "....KSK.....",
  }
  local BIB = { [13] = "..KSXXXSK...", [14] = ".KXKXXXKXK..", [15] = "KSKXXXXXKSK.", [16] = "KSKXXXXXKSK." }
  add(person("O", BODY_DOWN, WORKER, BIB))
  add(person("O", BODY_DOWN, WORKER, BIB, {
    [1] = "........KKKK",
    [2] = "........KXXK",
    [3] = "........KKKK",
    [4] = ".........KK.",
    [5] = ".........KK.",
    [6] = "........KSSK",
    [7] = "........KSK.",
    [8] = "........KSK.",
    [9] = "........KSK.",
    [10] = "........KSK.",
    [11] = "........KSK.",
    [12] = "........KSK.",
    [13] = "........KSK.",
    [14] = "........KXK.",
    [15] = "........K__.",
    [16] = "........K__.",
    [17] = "........K__.",
    [18] = "........K__.",
  }))
  -- Thanos ducking, front-facing, hands on his helmet, all in the lower row of cells
  add({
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
    ".KYYKKKKYYK.",
    "KYYYYKKYYYYK",
    "KKKKK..KKKKK",
  })
  add(person("O", BODY_DOWN, WORKER, BIB, { [19] = "..KXXKXXK...", [20] = "...KK.KXXK..", [21] = "......KKK..." }))
  assert(#P == 17, "people: " .. #P)
  saveStrip("people", P, 12, 21)
end

------------------------------------------------------------------ one-cell things
-- Thrown tools and trap particles: columns 3-6, rows 6-13 (1-based).
gen.small = function()
  local function cell(rows, at)
    local t = {}
    for i = 1, 21 do t[i] = "............" end
    at = at or 6
    for i, r in ipairs(rows) do t[at + i - 1] = ".." .. r .. string.rep(".", 10 - #r) end
    return t
  end
  local L = {
    cell({ "KKKK", "KEEK", "KEEK", "KKKK", ".KSK", ".KSK", ".KSK", ".KKK" }),     -- 0 hammer
    cell({ "....", "KK..", "EKKK", "EKSS", "EKKK", "KK..", "....", "...." }),     -- 1 hammer, turned
    cell({ "E.E.", "EKE.", "EEE.", ".E..", ".E..", "EEE.", "EKE.", "E.E." }),     -- 2 wrench
    cell({ "....", "....", "E..E", "EEEE", "E..E", "....", "....", "...." }),     -- 3 wrench, turned
    cell({ "KEEE", "....", ".KEE", "....", "KEEE", "....", "..KE", "...." }),     -- 4 nails
    cell({ "....", "EEK.", "....", "EEEK", "....", "EEK.", "....", "EEEK" }),     -- 5 nails
    cell({ "..Y.", ".Y..", "YYYY", "..Y.", ".Y..", "Y...", "....", "...." }),     -- 6 spark
    cell({ ".WW.", "W..W", "W.WW", "W..W", ".WW.", "....", "....", "...." }),     -- 7 bubble
    cell({ "..O.", ".OO.", ".OOO", "OOSO", "OSSO", "OSSO", ".OO.", "...." }),     -- 8 flame
    cell({ "....", ".EE.", "EEEE", "EEKE", "EEEE", ".EE.", "....", "...." }),     -- 9 smoke puff
    cell({ "....", ".YY.", "YYYY", ".YY.", "Y..Y", "....", "....", "...." }),     -- 10 star
    cell({ "...C", "..CC", ".CC.", ".CC.", "CC..", "C...", "....", "...." }),     -- 11 ice shard
    cell({ ".WWW.", "WWWWW", "WKWKW", "WKWKW", "WWWWW", ".WKW.", ".W.W.", "....." }), -- 12 skull
    cell({ "...W", "..WW", ".WWW", ".WW.", "WW..", "W...", "W...", "...." }),     -- 13 feather
    cell({ ".KKKK.", "KWWWWK", "KWKKWK", "KK.KWK", "..KWWK", "..KWK.", "..KKK.", "..KWK.", "..KKK." }, 5), -- 14 "?"
  }
  assert(#L == 15)
  saveStrip("small", L, 12, 21)
end

------------------------------------------------------------------ Tasha (2 x 16x32)
-- Thanos's wife on the phone: orange bouffant in curlers, raised eyebrows, handset.
-- Face 0 mouth shut, face 1 open. Each is cut into sprites (cols 0-7 / 8-15, rows 0-20 /
-- 21-31): the top ones show orange (hair, earring), the bottom ones red (lips, dress).
gen.tasha = function()
  local function face(open)
    local rows = {}
    for y = 0, 31 do
      local r = ""
      for x = 0, 15 do
        local sx, sy = 2 * x + 1, y + 0.5
        local function ell(cx, cy, rx, ry) return ((sx - cx) / rx) ^ 2 + ((sy - cy) / ry) ^ 2 end
        local ch = "."
        local top = y <= 20
        if not top and ell(16, 40, 15, 10) <= 1 then ch = (ell(16, 40, 15, 10) > 0.8) and "K" or "R" end -- shoulders
        if top then
          local hair = ell(16, 11, 15.5, 11)
          if hair <= 1 then ch = (hair > 0.8) and "K" or "O" end
          for _, c in ipairs({ { 6, 4 }, { 16, 2 }, { 26, 4 }, { 3, 13 }, { 29, 13 } }) do
            local d = ell(c[1], c[2], 4.5, 2.6)
            if d <= 1 then ch = (d > 0.45) and "K" or "S" end
          end
        end
        if y >= 26 and y <= 28 and sx >= 12 and sx <= 20 then ch = (sx <= 13 or sx >= 19) and "K" or "S" end -- neck
        local fc = ell(16, 18.5, 10.5, 10.5)
        if fc <= 1 then
          ch = (fc > 0.8) and "K" or "S"
          if top and sy < 11.5 then ch = "O" end                                -- fringe
          if top and sy >= 11.5 and sy < 12.5 then ch = "K" end
        end
        if y == 13 and ((x >= 4 and x <= 6) or (x >= 9 and x <= 11)) then ch = "K" end -- brows, up high
        if (y == 16 or y == 17) and (x == 5 or x == 10) then ch = "K" end            -- eyes
        if y == 15 and (x == 4 or x == 11) then ch = "K" end                         -- lashes
        if y == 20 and (x == 7) then ch = "K" end                                    -- nose
        if y == 19 and (x == 8) then ch = "K" end
        if top and ell(4, 20, 1.6, 1.2) <= 1 then ch = "O" end                       -- earring
        -- mouth (rows 22-25 only differ)
        if not open then
          if y == 23 and x >= 6 and x <= 9 then ch = "R" end
          if y == 24 and x >= 6 and x <= 9 then ch = (x == 6 or x == 9) and "R" or "K" end
          if y == 25 and x >= 7 and x <= 8 then ch = "R" end
        else
          if y == 22 and x >= 6 and x <= 9 then ch = "R" end
          if y >= 23 and y <= 25 and x >= 6 and x <= 9 then ch = (x == 6 or x == 9) and "R" or "K" end
          if y == 26 and x >= 7 and x <= 8 then ch = "R" end
        end
        -- handset at her right ear (screen right), held by her hand
        if x >= 13 and x <= 14 and y >= 14 and y <= 27 then ch = "K" end
        if x == 15 and (y >= 13 and y <= 16 or y >= 25 and y <= 28) then ch = "K" end
        if x >= 12 and x <= 13 and y >= 22 and y <= 25 then ch = (y == 22 or x == 12) and "K" or "S" end
        r = r .. ch
      end
      rows[#rows + 1] = r
    end
    return rows
  end
  local a, b = face(false), face(true)
  local both = {}
  for i = 1, 32 do both[i] = a[i] .. b[i] end
  saveStrip("tasha", { both }, 32, 32)
end

------------------------------------------------------------------ run
for name, fn in pairs(gen) do
  if not ONLY or ONLY[name] then fn() end
end
