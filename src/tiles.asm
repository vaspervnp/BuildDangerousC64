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
TILE_HAT_FULL   = 11            ; HUD energy icons
TILE_HAT_EMPTY  = 12
TILE_CHECK_EMPTY = 13           ; HUD: current room not signed off yet
TILE_CHECK_DONE = 14
TILE_EXIT_T     = 15            ; building exit door
TILE_EXIT_B     = 16
TILE_HAT_HALF   = 17
TILE_MISS       = 18
TILE_DIAL_0     = 19            ; HUD: clock dial, full ... TILE_DIAL_0+8 empty
TILE_STAR       = 28            ; outdoor scene
TILE_MOON       = 29
TILE_RIBBON     = 30
TILE_RIBBON_CUT = 31
; 32-42: building decor and decoys; never solid
TILE_STAIR_R    = 43            ; one step of a flight rising to the right
TILE_STAIR_L    = 44
TILE_ESC_UP_R   = 45            ; escalator steps: carry him up / down by themselves
TILE_ESC_UP_L   = 46
TILE_ESC_DN_R   = 47
TILE_ESC_DN_L   = 48
TILE_TITLE_BRICK = 49
TILE_BARRIER    = 50
TILE_GIRDER     = 51
TILE_SLOT       = 52
TILE_GUITAR     = 53
TILE_AMP        = 54
; 55-62 furniture, 63-69 bookcase, water cooler, reception desk
TILE_COUNT      = 70

TILEF_SOLID     = 1
TILEF_CLIMB     = 2             ; ladder
TILEF_STAIR_R   = 4             ; a step of a flight: holds him up from above, never blocks
TILEF_STAIR_L   = 8
TILEF_ESC_UP    = 16            ; with a STAIR_* bit: an escalator running up
TILEF_ESC_DOWN  = 32            ; ... or down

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
        .fill 21, 0             ; title materials, Hard Knock decor, furniture (49-69)
tile_flags_end
        .cerror tile_flags_end-tile_flags != TILE_COUNT, "one tile_flags entry per tile"
