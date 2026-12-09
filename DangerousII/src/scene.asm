; ---------------------------------------------------------------- outdoor scenes
; The welcome drink outside every stop: a tile room (assets/rooms/outdoor*.txt) with the
; place's name lit up on the facade, up to ACTOR_COUNT actors (sprites 0-7)
; and a byte-code script per scene. Commands run one after another; SAY, WALK and CHEER
; take several frames. Fire skips the whole scene (handled in main.asm).
;
;   SC_WAIT  frames
;   SC_SAY   actor (or NOBODY), STR_* (or SAY_LINE+n), frames to hold once typed
;            - types a caption; the actor's mouth (frame pair) moves while it types
;   SC_SHOW  actor, x, row, frame
;   SC_HIDE  actor
;   SC_FRAME actor, frame
;   SC_WALK  actor, target x, frames per step - flips the actor's frame pair as it goes
;   SC_TILE  x, row, tile
;   SC_CHEER times (even) - every visible townsperson flips to the other frame of its pair
;   SC_SFX   voice (0/1), .word effect
;   SC_TUNE  TUNE_* (music: the fanfare, the sad trombone)
;   SC_CALL  .word routine

SC_END          = 0
SC_WAIT         = 1
SC_SAY          = 2
SC_SHOW         = 3
SC_HIDE         = 4
SC_FRAME        = 5
SC_WALK         = 6
SC_TILE         = 7
SC_CHEER        = 8
SC_SFX          = 9
SC_TUNE         = 10
SC_CALL         = 11
WALK_GLIDE      = $80               ; with a walk's frames per step: the same frame all the way

SAY_LINE        = $fc               ; to $ff: the building's own lines (bld_lines)
NOBODY          = $ff

SM_NEXT         = 0                 ; scene_mode: ready for the next command
SM_SAY          = 1
SM_WALK         = 2
SM_CHEER        = 3

ACT_THANOS      = 0
ACT_OWNER       = 1
ACT_CROWD       = 2                 ; 2..5
ACT_TASHA       = 6                 ; (cheers with the rest)
ACT_EXTRA       = 7                 ; whatever else
A_VIS           = 0
A_X             = 1
A_Y             = 2
A_FRAME         = 3

; Sprite frames (tools/c64gfx.py: thanos.png, its mirror, vignettes, people, small, lakis)
AF_THANOS_R     = SPF_THANOS
AF_THANOS_L     = SPF_THANOS_L
AF_VIGNETTE     = SPF_VIGNETTES
AF_PEOPLE       = SPF_PEOPLE
AF_SMALL        = SPF_SMALL
AF_LAKIS        = SPF_LAKIS
AF_OWNER_IDLE   = AF_PEOPLE+0       ; pairs: idle/talk, cut/shrug
AF_OWNER_TALK   = AF_PEOPLE+1
AF_OWNER_CUT    = AF_PEOPLE+2
AF_OWNER_SHRUG  = AF_PEOPLE+3
AF_GRANDMA      = AF_PEOPLE+4       ; townsfolk: idle, cheer
AF_MAN          = AF_PEOPLE+6
AF_KID          = AF_PEOPLE+8
AF_NEPHEW       = AF_PEOPLE+10      ; Bambis (nephew.asm): walk A, walk B, selfie
AF_NEPHEW_SELFIE = AF_PEOPLE+12
AF_ETERNIA      = AF_PEOPLE+22      ; Mrs Eternia on skis: right, left
AF_UPSIDE_DOWN  = AF_VIGNETTE+VF_UPSIDE_DOWN
AF_SENSE        = AF_SMALL+14
        .cerror (AF_PEOPLE & 1) != 0 || (AF_THANOS_L & 1) != 0, "frame pairs must start even"

SIGN_ROW        = 5
DOOR_X          = 19
DOOR_ROW        = 21                ; the ribbon is across the bottom of the door
STREET_Y        = 20
TALK_FRAMES     = 6
CHEER_FRAMES    = 8

actors_init                         ; visible, x, row, frame
        .byte 0, 38, STREET_Y, AF_THANOS_L
        .byte 1, 24, STREET_Y-1, AF_OWNER_IDLE      ; on the stage
        .byte 1, 1, STREET_Y, AF_GRANDMA
        .byte 1, 3, STREET_Y, AF_MAN
        .byte 1, 5, STREET_Y, AF_KID
        .byte 1, 7, STREET_Y, AF_MAN
        .byte 0, 38, STREET_Y, AF_TASHA_L
        .byte 0, 38, STREET_Y, AF_MOUSTACHE

; ---------------------------------------------------------------- scripts
scene_intro
        .byte SC_SFX, 1
        .word sfx_crowd
        .byte SC_WAIT, 25
        .byte SC_SAY, ACT_OWNER, SAY_LINE, 40
        .byte SC_SAY, ACT_OWNER, SAY_LINE+1, 40
        .byte SC_SHOW, ACT_THANOS, 38, STREET_Y, AF_THANOS_L
        .byte SC_WALK, ACT_THANOS, 31, 3
        .byte SC_SHOW, ACT_TASHA, 38, STREET_Y, AF_TASHA_L
        .byte SC_WALK, ACT_TASHA, 34, 4
        .byte SC_SAY, ACT_TASHA, SAY_LINE+2, 40
        .byte SC_SAY, NOBODY, SAY_LINE+3, 30
        .byte SC_WALK, ACT_THANOS, DOOR_X, 3
        .byte SC_WAIT, 10
        .byte SC_HIDE, ACT_THANOS
        .byte SC_WAIT, 15
        .byte SC_END

; per OUT_*
outro_lo        .byte <outro_win, <outro_delay, <outro_ribbon, <outro_noenergy
outro_hi        .byte >outro_win, >outro_delay, >outro_ribbon, >outro_noenergy

outro_win
        .byte SC_WAIT, 20
        .byte SC_SHOW, ACT_THANOS, DOOR_X, STREET_Y, AF_THANOS_L
        .byte SC_WALK, ACT_THANOS, DOOR_X-3, 4
        .byte SC_SAY, NOBODY, STR_OUTRO_WIN1, 30
        .byte SC_FRAME, ACT_OWNER, AF_OWNER_CUT
        .byte SC_SFX, 0
        .word sfx_snip
        .byte SC_TILE, DOOR_X, DOOR_ROW, TILE_RIBBON_CUT
        .byte SC_TILE, DOOR_X+1, DOOR_ROW, TILE_RIBBON_CUT
        .byte SC_WAIT, 20
        .byte SC_SAY, NOBODY, STR_OUTRO_WIN2, 0
        .byte SC_TUNE, TUNE_FANFARE
        .byte SC_SFX, 1
        .word sfx_crowd
        .byte SC_CHEER, 10
        .byte SC_WAIT, 20
        .byte SC_END

outro_delay
        .byte SC_WAIT, 20
        .byte SC_SHOW, ACT_THANOS, DOOR_X, STREET_Y, AF_THANOS_L
        .byte SC_WALK, ACT_THANOS, DOOR_X-3, 4
        .byte SC_SAY, NOBODY, STR_OUTRO_DELAY1, 30
        .byte SC_FRAME, ACT_OWNER, AF_OWNER_SHRUG
        .byte SC_TUNE, TUNE_TROMBONE
        .byte SC_SAY, NOBODY, STR_OUTRO_DELAY2, 40
        .byte SC_END

outro_noenergy                      ; thrown out of his own holiday, and Tasha leaves him
        .byte SC_WAIT, 20
        .byte SC_SHOW, ACT_THANOS, DOOR_X, STREET_Y, AF_UPSIDE_DOWN
        .byte SC_SFX, 0
        .word sfx_thud
        .byte SC_WAIT, 5
        .byte SC_SHOW, ACT_THANOS, DOOR_X-2, STREET_Y, AF_UPSIDE_DOWN
        .byte SC_WAIT, 5
        .byte SC_SHOW, ACT_THANOS, DOOR_X-4, STREET_Y, AF_UPSIDE_DOWN
        .byte SC_WAIT, 30
        .byte SC_SHOW, ACT_TASHA, DOOR_X, STREET_Y, AF_TASHA_ANGRY
        .byte SC_SFX, 0
        .word sfx_scold
        .byte SC_SAY, NOBODY, STR_OUTRO_HURT1, 40
        .byte SC_SHOW, ACT_TASHA, DOOR_X, STREET_Y, AF_TASHA_R
        .byte SC_WALK, ACT_TASHA, 38, 3
        .byte SC_HIDE, ACT_TASHA
        .byte SC_TUNE, TUNE_TROMBONE
        .byte SC_WAIT, 60
        .byte SC_END

outro_ribbon                        ; time's up: the owner opens anyway, Thanos still inside
        .byte SC_WAIT, 20
        .byte SC_SAY, ACT_OWNER, STR_OUTRO_LATE1, 20
        .byte SC_FRAME, ACT_OWNER, AF_OWNER_CUT
        .byte SC_SFX, 0
        .word sfx_snip
        .byte SC_TILE, DOOR_X, DOOR_ROW, TILE_RIBBON_CUT
        .byte SC_TILE, DOOR_X+1, DOOR_ROW, TILE_RIBBON_CUT
        .byte SC_SFX, 1
        .word sfx_crowd
        .byte SC_WAIT, 15
        .byte SC_WALK, ACT_CROWD+3, DOOR_X, 2
        .byte SC_HIDE, ACT_CROWD+3
        .byte SC_WALK, ACT_CROWD+2, DOOR_X, 2
        .byte SC_HIDE, ACT_CROWD+2
        .byte SC_WALK, ACT_CROWD+1, DOOR_X, 2
        .byte SC_HIDE, ACT_CROWD+1
        .byte SC_WALK, ACT_CROWD, DOOR_X, 2
        .byte SC_HIDE, ACT_CROWD
        .byte SC_TUNE, TUNE_TROMBONE
        .byte SC_SAY, NOBODY, STR_OUTRO_LATE2, 40
        .byte SC_END

; ---------------------------------------------------------------- engine
; In: A/X = script. Draws the outdoor scene for the current building and starts the script.
scene_start
        sta scene_ptr
        stx scene_ptr+1
        lda #0
        sta scene_wait
        sta scene_mode
        sta spr_ena                 ; whoever was on screen is gone
        sta str_page
        jsr palette_black
        jsr caption_reset
        lda bld_outdoor
        sta ptr
        lda bld_outdoor+1
        sta ptr+1
        jsr room_load
        jsr room_draw
        jsr hud_draw_numbers
        lda bld_sign
        jsr get_string
        lda #SIGN_ROW
        sta row
        lda #PEN1
        sta pen
        jsr print_centered
        ldx #ACTOR_COUNT*ACT_SIZE-1
-       lda actors_init,x
        sta actors,x
        dex
        bpl -
        jsr finale_touring
        bcc +
        ldx #ACTOR_COUNT*ACT_SIZE-ACT_SIZE  ; (A_VIS) nobody about
        lda #0
-       sta actors+A_VIS,x
        dex
        dex
        dex
        dex
        bpl -
+       jsr actors_draw
        jmp palette_normal

; One frame of the script. Out: carry set once it has ended.
scene_update
        lda scene_wait
        beq _mode
        dec scene_wait
        clc
        rts
_mode   lda scene_mode
        cmp #SM_SAY
        bne +
        jmp say_tick
+       cmp #SM_WALK
        bne +
        jmp walk_tick
+       cmp #SM_CHEER
        bne +
        jmp cheer_tick
+       lda scene_ptr
        sta ptr
        lda scene_ptr+1
        sta ptr+1
        ldy #0
        lda (ptr),y
        bne +
        sec                         ; SC_END
        rts
+       tax
        inc ptr                     ; ptr = its operands
        bne +
        inc ptr+1
+       lda scene_cmd_hi-1,x
        pha
        lda scene_cmd_lo-1,x
        pha
        ldy #0
        rts                         ; to the handler

scene_cmd_lo    .byte <cmd_wait-1, <cmd_say-1, <cmd_show-1, <cmd_hide-1, <cmd_frame-1
                .byte <cmd_walk-1, <cmd_tile-1, <cmd_cheer-1, <cmd_sfx-1, <cmd_tune-1
                .byte <cmd_call-1
scene_cmd_hi    .byte >cmd_wait-1, >cmd_say-1, >cmd_show-1, >cmd_hide-1, >cmd_frame-1
                .byte >cmd_walk-1, >cmd_tile-1, >cmd_cheer-1, >cmd_sfx-1, >cmd_tune-1
                .byte >cmd_call-1

; Handlers get ptr = operands (Y = 0), must leave scene_ptr past them (scene_next: Y
; past them) and return carry clear.
cmd_wait
        lda (ptr),y
        iny
        sta scene_wait
scene_next
        tya
        clc
        adc ptr
        sta scene_ptr
        lda ptr+1
        adc #0
        sta scene_ptr+1
scene_cont
        clc
        rts

cmd_say
        lda (ptr),y
        iny
        sta scene_speaker
        lda (ptr),y
        iny
        cmp #SAY_LINE
        bcc +
        sty tmp
        sbc #SAY_LINE
        tay
        lda bld_lines
        sta ptr3
        lda bld_lines+1
        sta ptr3+1
        lda (ptr3),y
        ldy tmp
+       pha
        lda (ptr),y
        iny
        sta scene_hold
        jsr scene_next
        pla
        jsr caption_show
        lda #0
        sta scene_tick
        lda #SM_SAY
        sta scene_mode
        clc
        rts

say_tick
        lda caption_ptr+1
        beq _said
        inc scene_tick
        lda scene_tick
        cmp #TALK_FRAMES
        bcc scene_cont
        lda #0
        sta scene_tick
        lda scene_speaker
        cmp #NOBODY
        beq scene_cont
        jsr actor_x
        lda actors+A_FRAME,x
        eor #1
        sta actors+A_FRAME,x
        jsr actors_draw
        lda caption_ptr             ; a syllable per mouth movement
        jsr sfx_babble
        clc
        rts
_said   lda scene_speaker
        cmp #NOBODY
        beq _hold
        jsr actor_x
        lda actors+A_FRAME,x
        and #$fe
        sta actors+A_FRAME,x
        jsr actors_draw
_hold   lda scene_hold
        sta scene_wait
        lda #0
        sta scene_mode
        clc
        rts

cmd_sfx
        lda (ptr),y
        iny
        sta tmp
        lda (ptr),y
        iny
        sta tmp2
        lda (ptr),y
        iny
        sta tmp3
        jsr scene_next
        lda tmp2
        ldx tmp3
        ldy tmp
        bne +
        jsr sfx_play
        clc
        rts
+       jsr sfx_play_b
        clc
        rts

cmd_tune
        lda (ptr),y
        iny
        sta snd_want
        jmp scene_next

cmd_call
        lda (ptr),y
        iny
        sta tmp
        lda (ptr),y
        iny
        sta tmp2
        jsr scene_next
        jsr _go
        clc
        rts
_go     jmp (tmp)

cmd_show
        lda (ptr),y
        jsr actor_x
        ldy #1
        lda (ptr),y
        sta actors+A_X,x
        iny
        lda (ptr),y
        sta actors+A_Y,x
        iny
        lda (ptr),y
        sta actors+A_FRAME,x
        iny
        lda #1
        sta actors+A_VIS,x
        jsr scene_next
        jsr actors_draw
        clc
        rts

cmd_hide
        lda (ptr),y
        iny
        jsr actor_x
        lda #0
        sta actors+A_VIS,x
        jsr scene_next
        jsr actors_draw
        clc
        rts

cmd_frame
        lda (ptr),y
        jsr actor_x
        ldy #1
        lda (ptr),y
        sta actors+A_FRAME,x
        iny
        jsr scene_next
        jsr actors_draw
        clc
        rts

cmd_walk
        lda (ptr),y
        iny
        sta scene_actor
        lda (ptr),y
        iny
        sta scene_target
        lda (ptr),y
        iny
        sta scene_delay
        jsr scene_next
        lda #0
        sta scene_tick
        lda #SM_WALK
        sta scene_mode
        clc
        rts

walk_tick
        inc scene_tick
        lda scene_delay
        and #$ff-WALK_GLIDE
        cmp scene_tick
        beq +
        clc
        rts
+       lda #0
        sta scene_tick
        lda scene_actor
        jsr actor_x
        lda scene_target
        cmp actors+A_X,x
        beq _arrived
        bcs _right
        dec actors+A_X,x
        jmp _step
_right  inc actors+A_X,x
_step   lda scene_delay
        bmi _glide                  ; WALK_GLIDE
        lda actors+A_FRAME,x
        eor #1
        sta actors+A_FRAME,x
_glide  jsr actors_draw
        clc
        rts
_arrived
        lda actors+A_FRAME,x
        and #$fe
        sta actors+A_FRAME,x
        jsr actors_draw
        lda #0
        sta scene_mode
        clc
        rts

cmd_tile
        lda (ptr),y
        iny
        sta col
        lda (ptr),y
        iny
        sta row
        lda (ptr),y
        iny
        pha
        jsr scene_next
        pla
        jsr hud_set_tile            ; (into the map, and drawn)
        clc
        rts

cmd_cheer
        lda (ptr),y
        iny
        sta scene_count
        jsr scene_next
        lda #0
        sta scene_tick
        lda #SM_CHEER
        sta scene_mode
        clc
        rts

cheer_tick
        inc scene_tick
        lda scene_tick
        cmp #CHEER_FRAMES
        bcs +
        clc
        rts
+       lda #0
        sta scene_tick
        ldx #ACT_CROWD*ACT_SIZE
-       lda actors+A_VIS,x
        beq +
        lda actors+A_FRAME,x
        eor #1
        sta actors+A_FRAME,x
+       inx
        inx
        inx
        inx
        cpx #ACTOR_COUNT*ACT_SIZE
        bne -
        jsr actors_draw
        dec scene_count
        bne +
        lda #0
        sta scene_mode
+       clc
        rts

; ---------------------------------------------------------------- actors
; In: A = actor. Out: X = its offset in actors. Preserves Y.
actor_x
        asl a
        asl a
        tax
        rts

; Every actor as a sprite of its own number: the visible ones shown, the others off.
actors_draw
        lda row
        pha
        lda col
        pha
        ldx #0
_one    txa
        asl a
        asl a
        tay
        lda actors+A_VIS,y
        beq _off
        lda actors+A_X,y
        sta col
        lda actors+A_Y,y
        sta row
        lda actors+A_FRAME,y
        jsr spr_place
        jmp _next
_off    jsr spr_hide
_next   inx
        cpx #ACTOR_COUNT
        bne _one
        pla
        sta col
        pla
        sta row
        rts
