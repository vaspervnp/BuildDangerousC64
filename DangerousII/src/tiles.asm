; ---------------------------------------------------------------- tile set
; Ids follow assets/gfx/tiles.png and ROOM_LEGEND in tools/c64gfx.py; a tile is the
; character of the same number.

TILE_BLACK      = 0
TILE_WALLPAPER  = 1
TILE_FLOOR      = 2
TILE_BRICK      = 3
TILE_LADDER_L   = 4
TILE_LADDER_R   = 5
TILE_WINDOW     = 6
TILE_DOOR_T     = 7
TILE_DOOR_B     = 8
TILE_LAMP       = 9
TILE_SOCKET     = 10            ; a safe one: the live ones are hazard overlays
TILE_HAT_FULL   = 11            ; HUD energy icons: straw hats
TILE_HAT_EMPTY  = 12
TILE_CHECK_EMPTY = 13           ; HUD: no postcard sent from this room yet
TILE_CHECK_DONE = 14
TILE_EXIT_T     = 15            ; building exit door
TILE_EXIT_B     = 16
TILE_HAT_HALF   = 17
TILE_MISS       = 18
TILE_DIAL_0     = 19            ; HUD: the welcome drink, full ... TILE_DIAL_0+8 empty
TILE_STAR       = 28            ; outdoor scene
TILE_MOON       = 29
TILE_RIBBON     = 30
TILE_RIBBON_CUT = 31
; 32-42: building decor and decoys; never solid
TILE_STAIR_R    = 43            ; one step of a flight rising to the right
TILE_STAIR_L    = 44
TILE_ESC_UP_R   = 45            ; water slides (escalators): carry him up / down by themselves
TILE_ESC_UP_L   = 46
TILE_ESC_DN_R   = 47
TILE_ESC_DN_L   = 48
TILE_TITLE_BRICK = 49
TILE_BARRIER    = 50
TILE_GIRDER     = 51
; 52-54 suitcase, travel poster, loudspeaker
; 55-62 furniture, 63-69 bookcase, water cooler, reception desk
TILE_BELT_R     = 70            ; a baggage belt: floor that carries him along
TILE_BELT_L     = 71
TILE_ALIBI      = 72            ; HUD: an ice cream in hand
TILE_BANDAGE    = 73            ; on Lakis's portrait
; 74-87 aboard ship: porthole, painted lifeboat (2), wheel, the captain (2x2), water, rail,
; curtain, dial, pipes (2)
; 88-92 the hotel: sunbed and towel (2), a dish, parasol (top/bottom)
; 93-107 the tomb: hieroglyphs (2), "Inspected. T.", column (2), mummy's case (2), torch,
; souvenirs (2), pot, spikes, boulder (3)
TILE_ICE        = 108           ; floor he slides along
; 109-118 the ski resort: pine (2), snowman (2), skis, fireplace, cable car (2x2)
TILE_LAVA       = 119           ; floor too hot to stand on
; 120-123 the volcano: lava (below), cork, garland, lava lamp
TILE_COUNT      = 124

TILEF_SOLID     = 1
TILEF_CLIMB     = 2             ; ladder
TILEF_STAIR_R   = 4             ; a step of a flight: holds him up from above, never blocks
TILEF_STAIR_L   = 8
TILEF_ESC_UP    = 16            ; with a STAIR_* bit: an escalator running up
TILEF_ESC_DOWN  = 32            ; ... or down
TILEF_BELT_R    = 64            ; with SOLID: a belt running right
TILEF_BELT_L    = 128           ; ... or left
TILEF_ICE       = TILEF_BELT_R+TILEF_BELT_L ; ... or both: ice
TILEF_LAVA      = TILEF_ESC_UP  ; with SOLID (and no STAIR_*): lava

tile_flags
        .byte 0                 ; BLACK
        .byte 0                 ; WALLPAPER
        .byte TILEF_SOLID       ; FLOOR
        .byte TILEF_SOLID       ; BRICK
        .byte TILEF_CLIMB       ; LADDER_L
        .byte TILEF_CLIMB       ; LADDER_R
        .fill 37, 0             ; WINDOW .. VENT (6-42)
        .byte TILEF_STAIR_R
        .byte TILEF_STAIR_L
        .byte TILEF_STAIR_R+TILEF_ESC_UP
        .byte TILEF_STAIR_L+TILEF_ESC_UP
        .byte TILEF_STAIR_R+TILEF_ESC_DOWN
        .byte TILEF_STAIR_L+TILEF_ESC_DOWN
        .fill 21, 0             ; title materials, suitcase etc., furniture (49-69)
        .byte TILEF_SOLID+TILEF_BELT_R
        .byte TILEF_SOLID+TILEF_BELT_L
        .fill 2, 0              ; ALIBI, BANDAGE
        .fill 14, 0             ; aboard ship
        .fill 5, 0              ; the hotel
        .fill 15, 0             ; the tomb
        .byte TILEF_SOLID+TILEF_ICE
        .fill 10, 0             ; the ski resort
        .byte TILEF_SOLID+TILEF_LAVA
        .fill 2, TILEF_SOLID    ; lava below, cork
        .fill 2, 0              ; garland, lava lamp
tile_flags_end
        .cerror tile_flags_end-tile_flags != TILE_COUNT, "one tile_flags entry per tile"
