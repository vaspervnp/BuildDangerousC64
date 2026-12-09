; ---------------------------------------------------------------- constants
; Those the variables need; the rest live with the code that uses them.

SCREEN          = $c000
CHARSET         = $c800
SPRITES         = $d000
SPR_PTRS        = SCREEN+$3f8
SPR_BLOCK0      = (SPRITES-$c000)/64    ; the first frame's sprite pointer

MAP_W           = 40
MAP_H           = 25
HUD_ROWS        = 2
MAX_ROOMS       = 32
ACTOR_COUNT     = 8
ACT_SIZE        = 4
V_SIZE          = 10

; the character set
CH_FONT         = 124                   ; glyph g is character CH_FONT+g
CH_HAZARD       = 180                   ; HZ_SLOTS characters: the hazards of the room, composed
HZ_SLOTS        = 16
CH_BIG          = CH_HAZARD+HZ_SLOTS    ; double-size text, made as it is printed
CH_BIG_END      = 256

; sprites (src/video.asm): which figure has which
SP_THANOS       = 0
SP_NPC          = 1
SP_WORKER       = 2
SP_TOOL         = 3
SP_PART1        = 4
SP_PART2        = 5
SP_SENSE        = 6
SP_TASHA        = 7                     ; Tasha, in the rooms (tasha.asm)
SP_FACE         = 4                     ; 4-7, during a call (the particles and the "?" are off)

; text pens: the CPC's pens 1-3 as hires character colours
PEN1            = YELLOW                ; the CPC's orange
PEN2            = CYAN                  ; the CPC's wall colour
PEN3            = WHITE

LANG_EN         = 0
LANG_GR         = 1
