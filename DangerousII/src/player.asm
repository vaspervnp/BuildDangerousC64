; ---------------------------------------------------------------- player (Thanos)
; Position is the top-left cell of his 2x2-cell footprint; all movement is one whole cell
; per step. Feet are on row y+1, the floor he stands on is row y+2. He is sprite 0.

STEP_DELAY      = 4             ; frames between walk/climb steps
FALL_DELAY      = 1
ESC_DELAY       = 2             ; escalators are quicker than legs
JUMP_STEPS      = 7             ; up 3, hang 1, down 3 - one cell per step, steerable
HIT_STUN        = 30            ; frames he reels after a thrown tool (workers.asm)
BELT_DELAY      = 7             ; baggage belts: standing still,
BELT_WITH       = 2             ; walking along with one,
BELT_AGAINST    = 10            ; and against it
ICE_CELLS       = 4             ; cells he slides on over ice, once he stops walking,
ICE_DELAY       = 3             ; and frames for each

THANOS_WALK_R   = 0             ; frames: 0-3 as drawn, 4-7 mirrored
THANOS_CLIMB    = 2
THANOS_WALK_L   = 4

PS_WALK         = 0
PS_VIGNETTE     = 1             ; a trap is going off: input locked
PS_DONE         = 2             ; left the building: input locked
PS_PHONE        = 3             ; on the phone to Lakis (phone.asm): input is his
PS_SELFIE       = 4             ; caught by the nephew (nephew.asm)
PS_CONGA        = 5             ; caught by the conga line (conga.asm)
AF_DUCK         = AF_PEOPLE+15  ; ducking: a front-facing frame in the people sheet

; Position comes from building_start; he is drawn when his first room is.
player_init
        lda #0
        sta pl_state
        sta pl_dir
        sta pl_anim
        sta pl_climb
        sta pl_wait
        sta pl_jump
        sta pl_duck
        rts

player_update
        lda pl_state
        beq _walking
        cmp #PS_VIGNETTE
        bne +
        jmp vig_update
+       cmp #PS_PHONE
        bne +
        jmp phone_update
+       cmp #PS_SELFIE
        bne +
        jmp selfie_update
+       cmp #PS_CONGA
        bne +
        jmp conga_ride
+       rts

; One-shot actions are checked every frame (keys_new lasts a single frame),
; movement only on step frames.
_walking
        lda keys_new
        and #KEY_FIRE
        beq _no_fire
        lda pl_jump                 ; no traps from mid-air
        bne _no_fire
        jsr try_trigger
        bcc _no_fire
        rts
_no_fire
        lda keys_new
        and #KEY_MARK
        beq +
        jmp try_mark
+       lda keys_new
        and #KEY_UP
        beq _no_exit
        jsr at_exit
        bcc _no_exit
        jmp try_exit
_no_exit
        lda pl_wait
        beq _act
        dec pl_wait
        rts

_act    lda pl_x
        sta old_xy
        sta col
        lda pl_y
        sta old_xy+1
        sta row
        lda #0
        sta pl_stair
        sta pl_stepped
        sta pl_belt
        lda pl_jump
        beq +
        jmp jump_step
+       inc row                     ; feet row: hanging on a ladder?
        jsr flags_pair
        and flags_b
        and #TILEF_CLIMB
        sta pl_onladder
        bne _input
        inc row                     ; row under the feet: solid under either foot,
        jsr flags_pair              ; or the top of a ladder under both
        sta tmp2                    ; (the CPC's C: under the right foot; flags_b the left)
        and flags_b
        and #TILEF_CLIMB
        bne _input
        lda tmp2
        ora flags_b
        and #TILEF_SOLID
        bne _floor
        lda flags_b                 ; mid-flight: a step rising right under the left foot,
        and #TILEF_STAIR_R          ; or rising left under the right foot
        beq +
        lda flags_b
        jmp _stair
+       lda tmp2
        and #TILEF_STAIR_L
        beq _fall
        lda tmp2
_stair  sta pl_stair
        and #TILEF_ESC_UP+TILEF_ESC_DOWN
        beq _input
        and #TILEF_ESC_UP           ; on an escalator: carried, keys ignored
        beq _esc_down
        jsr stair_up
        jmp _carried
_esc_down
        jsr stair_down
_carried
        bcs +
        rts
+       lda #<sfx_hum
        ldx #>sfx_hum
        jsr sfx_play_b
        lda #0
        sta pl_climb
        lda #ESC_DELAY
        jmp _walk_pose
_fall   dec row                     ; nothing: fall one row
        lda row
        sta pl_y
        lda #0
        sta pl_climb
        lda #FALL_DELAY
        jmp _moved

_floor  lda flags_b                 ; lava under either foot (and not the foot of a slide)?
        and #TILEF_SOLID+TILEF_LAVA
        cmp #TILEF_SOLID+TILEF_LAVA
        beq _lava
        lda tmp2
        and #TILEF_SOLID+TILEF_LAVA
        cmp #TILEF_SOLID+TILEF_LAVA
        bne _cool
_lava   lda lava_hot
        beq _cool
        jmp lava_hop
_cool   lda tmp2
        ora flags_b
        and #TILEF_BELT_R+TILEF_BELT_L
        bne +
        lda roll_dir                ; a ship rolling: every floor is a belt (roll.asm)
+       sta pl_belt
_input  lda keys
        and #KEY_UP
        beq _up_off
        jsr try_up
        bcs _up_climb
        lda pl_uphold               ; still held from a climb: no jump at the top
        bne _no_up
        jsr on_floor                ; nothing to climb: jump
        bne _no_up
        sta pl_duck
        lda #<sfx_jump
        ldx #>sfx_jump
        jsr sfx_play_b
        lda #JUMP_STEPS
        jmp jump_step
_up_climb
        lda #1
        sta pl_uphold
        jmp _climbed
_up_off lda #0
        sta pl_uphold
_no_up  lda keys
        and #KEY_DOWN
        beq _no_down
        jsr try_down
        bcs _climbed
        jsr on_floor                ; nothing to climb down: duck, and stay down while held
        bne _no_down
        lda pl_duck
        beq +
        rts
+       lda #1
        jmp _redraw
_no_down
        lda pl_duck                 ; down let go: stand up
        beq _standing
        lda #0
_redraw sta pl_duck
        lda #0
        sta pl_slip                 ; down is also how to stop
        jmp _moved
_standing
        lda keys
        and #KEY_LEFT
        beq _no_left
        jsr try_left
        bcs _walked
_no_left
        lda keys
        and #KEY_RIGHT
        bne +
        jmp belt_ride
+       jsr try_right
        bcs _walked
        rts
_walked lda ice_slide               ; (on ice, he'll go on a bit)
        sta pl_slip
        lda #0
        jmp _pose
_climbed
        lda pl_stepped              ; ladders: the climbing pose; stairs: walking
        eor #1
_pose   sta pl_climb
        lda pl_anim
        bne +
        lda #<sfx_step              ; a footstep every other step
        ldx #>sfx_step
        jsr sfx_play_b
+       jsr belt_pace
_walk_pose
        pha
        lda pl_anim
        eor #1
        sta pl_anim
        pla
_moved  sta pl_wait
        jmp player_draw

player_moved
        sta pl_wait
        jmp player_draw

; Lava: up he goes again, half a hat the poorer. The sandals were a present.
lava_hot        .byte 1             ; (the test harness pokes 0)

lava_hop
        lda #HIT_COST
        jsr energy_lose
        lda #<sfx_lava
        ldx #>sfx_lava
        jsr sfx_play
        lda #RED
        jsr set_border
        lda #HIT_BORDER
        sta border_timer
        lda #STR_LAVA
        jsr caption_show
        lda #0
        sta pl_duck
        sta pl_slip
        lda #JUMP_STEPS
        jmp jump_step

; The test harness pokes this to 0 for scripts that stop dead.
ice_slide       .byte ICE_CELLS

; Standing still: on a belt, it carries him, facing whichever way he was. On ice he slides on
; the way he was going.
belt_ride
        lda pl_belt
        bne +
        rts
+       cmp #TILEF_ICE
        bne _belt
        lda pl_slip
        bne +
        rts
+       dec pl_slip
        lda pl_dir
        bne +
        jsr try_right
        jmp _slid
+       jsr try_left
_slid   lda #ICE_DELAY
        jmp player_moved
_belt   lda pl_dir
        sta belt_dir
        lda pl_belt
        bmi +                       ; TILEF_BELT_L
        jsr try_right
        jmp _went
+       jsr try_left
_went   lda belt_dir
        sta pl_dir
        bcs +
        rts                         ; up against something
+       lda #BELT_DELAY
        jmp player_moved

; Out: A = frames until the next step: quicker along a belt, slower against it.
belt_pace
        lda pl_belt
        cmp #TILEF_ICE
        beq _plain
        asl a
        bcs _left
        asl a
        bcs _right
_plain  lda #STEP_DELAY             ; plain floor (or stairs, or ice)
        rts
_right  lda pl_dir                  ; running right: 0 with it, 1 against
        jmp _pace
_left   lda pl_dir
        eor #1
_pace   bne +
        lda #BELT_WITH
        rts
+       lda #BELT_AGAINST
        rts

; Out: Z if he stands on plain floor - not on a ladder, not mid-flight. A = 0 then.
on_floor
        lda pl_onladder
        ora pl_stair
        rts

; One step of a jump. In: A = steps left before this one (JUMP_STEPS..1). Up 3, hang 1,
; down 3, moving with left/right as he goes; a ceiling cuts the rise short, a floor the
; fall. Below the arc plain gravity takes over (a jump off a ledge falls on).
jump_step
        sec
        sbc #1
        sta pl_jump
        ldx pl_x
        stx col
        ldx pl_y
        stx row
        cmp #3
        bcc _fall
        beq _across                 ; the top of the arc
        dec row                     ; rising: the row over his head must be free
        jsr flags_pair
        ora flags_b
        and #TILEF_SOLID
        bne _bonk
        lda row
        sta pl_y
        jmp _across
_bonk   lda #3                      ; head on the ceiling: come down
        sta pl_jump
        jmp _across
_fall   inc row                     ; anything to land on under either foot?
        inc row
        jsr flags_pair
        ora flags_b
        beq _down
        lda #0                      ; landed
        sta pl_jump
        jmp _across
_down   inc pl_y
_across lda #0
        sta pl_climb
        lda keys
        and #KEY_LEFT
        beq _right
        jsr try_left
        jmp _drawn
_right  lda keys
        and #KEY_RIGHT
        beq _drawn
        jsr try_right
_drawn  lda #STEP_DELAY
        sta pl_wait
        jmp player_draw

; Each try_* moves one cell and returns carry set, or returns carry clear if blocked.
; At the edge of the room they move into the neighbouring room instead, if there is one.
try_up
        jsr stair_up
        bcc +
        rts
+       lda pl_onladder
        bne +
        clc
        rts
+       lda pl_x
        sta col
        lda pl_y
        sta row
        cmp #HUD_ROWS
        bne _inside
        lda cur_exits+EXIT_UP       ; top of the screen: up the ladder into the room above
        cmp #NO_EXIT
        beq _no
        pha
        lda #MAP_H-2
        sta pl_y
        pla
        jmp enter_neighbour
_inside dec row                     ; row above the head must be free
        jsr flags_pair
        ora flags_b
        and #TILEF_SOLID
        bne _no
        lda row
        sta pl_y
        sec
        rts
_no     clc
        rts

try_down
        jsr stair_down
        bcc +
        rts
+       lda pl_x
        sta col
        lda pl_y
        sta row
        cmp #MAP_H-2
        bne _inside
        lda pl_onladder             ; bottom of the screen: down the ladder into the room below
        beq _no
        lda cur_exits+EXIT_DOWN
        cmp #NO_EXIT
        beq _no
        pha
        lda #HUD_ROWS
        sta pl_y
        pla
        jmp enter_neighbour
_inside inc row
        inc row                     ; ladder must continue under both feet
        jsr flags_pair
        and flags_b
        and #TILEF_CLIMB
        beq _no
        dec row
        lda row
        sta pl_y
        sec
        rts
_no     clc
        rts

try_left
        lda pl_stair                ; mid-flight, left and right follow the stairs
        and #TILEF_STAIR_R
        beq +
        jmp stair_down
+       lda pl_stair
        and #TILEF_STAIR_L
        beq +
        jmp stair_up
+       lda #1
        sta pl_dir
        lda pl_y
        sta row
        lda pl_x
        sta col
        bne _inside
        lda cur_exits+EXIT_LEFT
        cmp #NO_EXIT
        beq _no
        pha
        lda #MAP_W-2
        sta pl_x
        pla
        jmp enter_neighbour
_inside dec col
        jsr flags_col
        and #TILEF_SOLID
        bne _no
        lda col
        sta pl_x
        sec
        rts
_no     clc
        rts

try_right
        lda pl_stair
        and #TILEF_STAIR_R
        beq +
        jmp stair_up
+       lda pl_stair
        and #TILEF_STAIR_L
        beq +
        jmp stair_down
+       lda #0
        sta pl_dir
        lda pl_y
        sta row
        lda pl_x
        sta col
        cmp #MAP_W-2
        bne _inside
        lda cur_exits+EXIT_RIGHT
        cmp #NO_EXIT
        beq _no
        pha
        lda #0
        sta pl_x
        pla
        jmp enter_neighbour
_inside inc col
        inc col
        jsr flags_col
        and #TILEF_SOLID
        bne _no
        dec col
        lda col
        sta pl_x
        sec
        rts
_no     clc
        rts

; ---------------------------------------------------------------- stairs and escalators
; A flight rises one cell per step. Going up a flight rising right, the next step is
; beside his right foot (feet row, x+1); the step he stands on is under his left foot.
; Flights through the ceiling carry on in the room above, two steps along: his top row
; 2 here is row 23 there (rows 0 and 24 of the shared column are skipped).
; Up escalators can't be walked down, nor down escalators up.
; Out: carry set if he moved.

stair_up
        ldx pl_y
        inx                         ; feet row
        stx row
        ldx pl_x
        inx
        stx col
        jsr flags_at                ; next step beside the right foot: rising right
        ldx #1
        stx stair_dx
        tax
        and #TILEF_STAIR_R
        bne _found
        dec col
        jsr flags_at                ; or beside the left foot: rising left
        ldx #$ff
        stx stair_dx
        tax
        and #TILEF_STAIR_L
        beq stair_none
_found  txa
        and #TILEF_ESC_DOWN
        bne stair_none              ; a down escalator
        lda pl_y
        cmp #HUD_ROWS
        beq _room
        dec pl_y
        jmp stair_step
_room   lda cur_exits+EXIT_UP
        cmp #NO_EXIT
        beq stair_none
        lda #MAP_H-2
        sta pl_y
        asl stair_dx
        jsr stair_step
        lda cur_exits+EXIT_UP
        jmp enter_neighbour

stair_down
        lda pl_x
        sta col
        lda pl_y
        cmp #MAP_H-2
        beq _edge
        clc
        adc #2                      ; under the feet
        sta row
        jsr flags_at                ; a step rising right under the left foot
        ldx #$ff
        stx stair_dx
        tax
        and #TILEF_STAIR_R
        bne _found
        inc col
        jsr flags_at                ; or rising left under the right foot
        ldx #1
        stx stair_dx
        tax
        and #TILEF_STAIR_L
        beq stair_none
_found  txa
        and #TILEF_ESC_UP
        bne stair_none
        inc pl_y
        jmp stair_step
_edge   ldx pl_y                    ; bottom of the room, the next step up beside a foot:
        inx                         ; the flight carries on in the room below
        stx row
        inc col
        jsr flags_at
        ldx #$fe
        stx stair_dx
        tax
        and #TILEF_STAIR_R
        bne _down
        dec col
        jsr flags_at
        ldx #2
        stx stair_dx
        tax
        and #TILEF_STAIR_L
        beq stair_none
_down   txa
        and #TILEF_ESC_UP
        bne stair_none
        lda cur_exits+EXIT_DOWN
        cmp #NO_EXIT
        beq stair_none
        lda #HUD_ROWS
        sta pl_y
        jsr stair_step
        lda cur_exits+EXIT_DOWN
        jmp enter_neighbour

stair_none
        clc                         ; no flight here
        rts

; Move pl_x by stair_dx, face that way, mark the step as along a flight. Returns carry set.
stair_step
        lda stair_dx
        asl a
        lda #0
        rol a
        sta pl_dir
        lda pl_x
        clc
        adc stair_dx
        sta pl_x
        lda #1
        sta pl_stepped
        sec
        rts

; In: A = room to enter (pl_x/pl_y already set for it). Returns carry set.
enter_neighbour
        jsr room_change
        sec
        rts

player_draw
        lda pl_duck
        beq _up
        lda #AF_DUCK
        bne _draw
_up     lda pl_climb
        beq _walk
        lda pl_anim
        clc
        adc #THANOS_CLIMB
        bne _draw
_walk   lda pl_dir                  ; 0 right, 1 left -> frame base 0 or 4
        asl a
        asl a
        ora pl_anim
_draw   ldx pl_x
        stx col
        ldx pl_y
        stx row
        ldx #SP_THANOS
        jmp spr_place
