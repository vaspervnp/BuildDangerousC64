; ---------------------------------------------------------------- the conga line
; Where there's a conga (building file: conga), every 12-17 s drums start up, and a second
; and a half later three dancers come along Thanos's floor, from the side he's furthest
; from, and out at the other. If they catch him he goes where they go: to the end of the
; floor, and into the next room if there is one (PS_CONGA). A jump takes him over them, and
; on the stairs he's out of their way. They only dance where the floor goes all the way.
;
; At the ski resort (building file: skis) it's Mrs Eternia instead, on her own and a good deal
; faster. She trips him up with her stick as she goes by: half a hat. She doesn't stop.
;
; The dancers are sprites 4-6 (the last one 4): while they dance, the "?" (6) is not shown
; and a trap's particles (4, 5) are left out.

CONGA_GAP       = 600               ; frames between congas, plus up to 255
CONGA_WARN      = 75                ; drums before they appear
CONGA_DRUM      = 8                 ; frames between drumbeats then
CONGA_PACE      = 6                 ; frames per step
SKIS_PACE       = 2                 ; Mrs Eternia's
CONGA_LEN       = 3
SP_CONGA        = SP_PART1-1        ; + which: 1 the last .. CONGA_LEN the leader

CG_COMING       = 1                 ; cg_on
CG_DANCING      = 2

; The test harness pokes this to 0 for scripts written without it.
conga_enabled   .byte BF_CONGA+BF_SKIS

; The last dancer first: pairs of frames
conga_frames
        .byte AF_GRANDMA, AF_MAN, AF_WORKER

; A building starts: none scheduled.
conga_reset
        lda #0
        sta cg_timer
        sta cg_timer+1
        sta cg_on
        rts

; After a room is drawn: whatever was dancing in the last one isn't here.
conga_init
        lda cg_on
        bne conga_schedule
        rts

conga_schedule
        lda #0
        sta cg_on
        jsr rand
        clc
        adc #<CONGA_GAP
        sta cg_timer
        lda #>CONGA_GAP
        adc #0
        sta cg_timer+1
        rts

; Every play frame. Waits for traps and calls; in the siesta they doze off mid-step.
conga_update
        lda conga_enabled
        and bld_flags
        beq _rts
        lda pl_state
        ora siesta
        bne _rts
        lda cg_on
        cmp #CG_DANCING
        bne +
        jmp conga_dance
+       cmp #0
        bne _coming
        lda cg_timer
        ora cg_timer+1
        beq conga_schedule          ; just arrived
        lda cg_timer
        bne +
        dec cg_timer+1
+       dec cg_timer
        lda cg_timer
        ora cg_timer+1
        bne _rts
        jsr conga_floor
        bcc conga_schedule
        lda #CG_COMING
        sta cg_on
        lda #CONGA_WARN
        sta cg_step
        jsr skis_here
        lda #STR_CONGA
        bcc +
        lda #STR_SKIS
+       jmp caption_show
_rts    rts
_coming dec cg_step
        beq _start
        lda cg_step
        and #CONGA_DRUM-1
        bne _rts
        jmp conga_beat
_start  inc cg_step                 ; the first step next frame
        lda #CG_DANCING
        sta cg_on
        lda #0
        sta cg_tripped
        jsr sense_hide              ; (its sprite is a dancer's now)
        lda pl_x
        cmp #MAP_W/2
        bcc +
        ldx cg_min                  ; he's on the right: from the left
        dex
        lda #1
        bne ++
+       ldx cg_max
        inx
        lda #$ff
+       stx cg_x
        sta cg_dx
        rts

conga_dance
        lda #0                      ; got him?
        sta cg_hit
        lda pl_y
        sec
        sbc cg_y
        ora pl_jump
        bne _missed
        lda #<conga_touch
        ldx #>conga_touch
        jsr conga_each
        lda cg_hit
        beq _missed
        jsr skis_here
        bcs +
        jmp conga_caught
+       lda cg_tripped              ; once a run
        bne _missed
        lda #1
        sta cg_tripped
        jsr skis_trip
_missed dec cg_step
        bne _rts
        jsr skis_here
        lda #CONGA_PACE
        bcc +
        lda #SKIS_PACE
+       sta cg_step
        jsr conga_move
        bne +
        jmp conga_schedule          ; off they've gone
+       jmp player_draw
_rts    rts

; Out: carry set if it's Mrs Eternia.
skis_here
        lda bld_flags
        and #BF_SKIS
        cmp #1
        rts

skis_trip
        jsr pl_hurt
        lda #STR_SKIS_HIT
        jmp caption_show

conga_caught
        jsr sense_hide
        lda #PS_CONGA
        sta pl_state
        lda #0
        sta pl_duck
        sta pl_climb
        lda cg_line                 ; two ways of putting it, in turn
        eor #1
        sta cg_line
        beq +
        lda #STR_CONGA_IN1
        bne ++
+       lda #STR_CONGA_IN2
+       jmp caption_show

; PS_CONGA, from player_update: he goes where they go.
conga_ride
        dec cg_step
        bne _rts
        lda #CONGA_PACE
        sta cg_step
        jsr conga_move
        lda cg_dx
        asl a
        lda #0
        rol a
        sta pl_dir
        lda pl_anim
        eor #1
        sta pl_anim
        lda pl_x
        clc
        adc cg_dx
        sta tmp4
        jsr conga_inside
        bcs _out
        lda tmp4
        sta pl_x
        jmp player_draw
_out    lda #0                      ; the end of the floor: PS_WALK
        sta pl_state
        lda cg_dx
        bpl +
        ldx cur_exits+EXIT_LEFT
        lda #MAP_W-2
        bne ++
+       ldx cur_exits+EXIT_RIGHT
        lda #0
+       cpx #NO_EXIT
        beq _wall
        sta pl_x
        txa
        jmp enter_neighbour
_wall   lda #<conga_erase           ; they let go of him, and that's that
        ldx #>conga_erase
        jsr conga_each
        jsr conga_schedule
        jmp player_draw
_rts    rts

; Everyone a step on. Out: Z set if none of them is on the screen any more.
conga_move
        lda #<conga_erase
        ldx #>conga_erase
        jsr conga_each
        lda cg_x
        clc
        adc cg_dx
        sta cg_x
        jsr conga_beat
        lda #<conga_draw
        ldx #>conga_draw
        ; fall through

; In: A/X = a routine, called for each dancer on the screen with row, col and A = which
; (1 the last .. CONGA_LEN the leader). It may trash anything. Out: Z set if none was.
conga_each
        sta ce_call
        stx ce_call+1
        lda cg_x
        sta ce_col
        lda #0
        sta ce_count
        lda #CONGA_LEN
        sta ce_which
        jsr skis_here
        bcc _one
        lda #1
        sta ce_which
_one    lda ce_col
        sta tmp4
        jsr conga_inside
        bcs _off
        inc ce_count
        lda cg_y
        sta row
        lda ce_col
        sta col
        lda ce_which
        jsr _call
_off    lda cg_dx                   ; the one behind
        asl a
        sta tmp4
        lda ce_col
        sec
        sbc tmp4
        sta ce_col
        dec ce_which
        bne _one
        lda ce_count
        rts
_call   jmp (ce_call)

; In: tmp4 = column (it may be off either side). Out: carry set if not within
; cg_min..cg_max.
conga_inside
        lda cg_max
        sec
        sbc cg_min
        sta tmp3
        lda tmp4
        sec
        sbc cg_min
        cmp tmp3
        beq +
        bcs _out
+       clc
        rts
_out    sec
        rts

conga_erase
        clc
        adc #SP_CONGA
        tax
        jmp spr_hide

conga_draw
        sta tmp3
        jsr skis_here
        bcc _dancer
        lda cg_dx                   ; to the right, or the left
        asl a
        lda #0
        rol a
        adc #AF_ETERNIA
        jmp _frame
_dancer ldx tmp3
        lda cg_beat
        and #1
        clc
        adc conga_frames-1,x
_frame  pha
        lda tmp3
        clc
        adc #SP_CONGA
        tax
        pla
        jmp spr_place

conga_touch
        lda pl_x
        sec
        sbc col
        clc
        adc #1
        cmp #3
        bcs +
        lda #1
        sta cg_hit
+       rts

; One, two, three, hey! Or swish.
conga_beat
        jsr skis_here
        bcc +
        lda #<sfx_skis
        ldx #>sfx_skis
        jmp sfx_play_b
+       inc cg_beat
        lda cg_beat
        and #3
        bne +
        lda #<sfx_hey
        ldx #>sfx_hey
        jmp sfx_play_b
+       lda #<sfx_drum
        ldx #>sfx_drum
        jmp sfx_play_b

; Out: carry set if there can be a conga on the floor he's standing on: it must go all the
; way across. Sets cg_y, cg_min and cg_max for it.
conga_floor
        jsr on_floor
        ora pl_jump
        bne _no
        ldx #0                      ; left and right: a room, or the wall
        lda cur_exits+EXIT_LEFT
        cmp #NO_EXIT
        bne +
        inx
+       stx cg_min
        ldx #MAP_W-2
        lda cur_exits+EXIT_RIGHT
        cmp #NO_EXIT
        bne +
        dex
+       stx cg_max
        lda pl_y
        sta cg_y
        sta row
        lda cg_min
        sta col
_col    jsr flags_col               ; room for them...
        ora flags_b
        and #TILEF_SOLID
        bne _no
        inc row
        inc row
        jsr flags_at                ; ...and something under their feet
        dec row
        dec row
        cmp #0
        beq _no
        inc col                     ; (to cg_max+1: the right half of the last one)
        lda cg_max
        clc
        adc #1
        cmp col
        bcs _col
        sec
        rts
_no     clc
        rts
