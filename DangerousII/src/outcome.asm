; ---------------------------------------------------------------- game state and outcomes
; GS_INTRO: the outdoor scene before the building (owner's speech, Thanos walks in).
; GS_PLAY: Thanos inspects. It ends one of three ways (see scenario.md):
;   win      - he leaves through the exit (every room signed off). Graded by Misses.
;   soft fail- the clock runs out with at least half the rooms signed off: the owner
;              delays the opening.
;   fail     - the clock runs out with fewer signed off (the crowd goes in), or his
;              energy runs out (contract terminated).
; GS_OUTRO: the outdoor scene for that ending.
; GS_RESULTS: the results panel over it; Fire moves the campaign on (campaign.asm).

GS_PLAY         = 0
GS_RESULTS      = 1
GS_INTRO        = 2
GS_OUTRO        = 3

OUT_WIN         = 0
OUT_DELAY       = 1
OUT_RIBBON      = 2
OUT_NOENERGY    = 3

PANEL_TOP       = 6
PANEL_BOTTOM    = 18
PANEL_LABEL_COL = 8
PANEL_VALUE_COL = 28            ; 4-digit values; the score starts 2 columns earlier

; Start building bld_ptr from scratch, with its intro. Score and energy carry over.
building_new
        jsr palette_black
        lda #0                      ; last stop's ice cream has melted
        sta alibi
        lda bld_ptr
        sta ptr
        lda bld_ptr+1
        sta ptr+1
        jsr building_start
        lda bld_tune                ; the stop's own tune, from the quay on
        jsr music_start
        lda bld_flags               ; at the last stop, Lakis has found something
        and #BF_CORK
        beq +
        lda #CALL_ENVELOPE
        sta call_count
+       jsr hud_init
        jsr player_init
        lda #GS_INTRO
        sta game_state
        lda #<scene_intro
        ldx #>scene_intro
        jmp scene_start

; The intro is over (or skipped): Thanos is through the door.
play_begin
        jsr siesta_reset
        jsr roll_reset
        jsr conga_reset
        jsr curse_reset
        jsr tasha_reset
        lda #GS_PLAY
        sta game_state
        lda #0
        sta paused
        lda bld_start
        jmp room_change

; RUN/STOP in a building: stop everything (the clock included) until it again.
pause_toggle
        lda paused
        eor #1
        sta paused
        beq _resume
        jsr sound_init              ; silence
        lda #CAPTION_ROW
        sta row
        jsr clear_row
        lda #STR_PAUSED
        jsr get_string
        lda #CAPTION_ROW
        sta row
        lda #PEN2
        sta pen
        jmp print_centered
_resume lda #CAPTION_ROW
        sta row
        jsr clear_row
        jmp caption_reset

; A scene ended or was skipped with Fire.
scene_finish
        lda game_state
        cmp #GS_INTRO
        beq play_begin
        lda fin_step
        beq results_show
        jmp finale_next
        ; the outro is over

results_show
        lda #GS_RESULTS
        sta game_state
        lda #0
        sta str_page
        jsr caption_reset
        jsr caption_clear
        jmp outcome_draw

; Once per frame while playing, after the player has moved.
play_update
        lda pl_state
        cmp #PS_DONE
        bne +
        lda #OUT_WIN
        jmp outcome_start
+       jsr clock_update
        lda pl_state
        cmp #PS_WALK
        beq +
        rts                         ; let a trap finish playing first
+       lda energy
        bne +
        lda #OUT_NOENERGY
        jmp outcome_start
+       lda clock_hi
        ora clock_lo
        beq +
        jmp phone_check             ; time left: maybe Lakis calls
+       lda bld_signed              ; time's up: at least half signed off is a soft fail
        asl a
        cmp bld_rooms
        lda #OUT_DELAY
        bcs outcome_start
        lda #OUT_RIBBON
        ; fall through

; In: A = OUT_*. Adds the bonuses (wins only), then plays that ending's outdoor scene.
outcome_start
        pha
        jsr music_stop
        jsr siesta_reset            ; everybody up
        jsr roll_reset
        jsr curse_reset
        jsr palette_normal
        pla
        sta outcome
        lda #0
        ldx #5
-       sta bonus_time,x
        dex
        bpl -
        lda outcome
        cmp #OUT_WIN
        bne outro_start
        lda clock_hi                ; time bonus = seconds left * 10: shift the BCD a digit
        asl a
        asl a
        asl a
        asl a
        sta tmp
        lda clock_lo
        lsr a
        lsr a
        lsr a
        lsr a
        ora tmp
        sta bonus_time
        lda clock_lo
        asl a
        asl a
        asl a
        asl a
        sta bonus_time+1
        lda #0                      ; energy bonus = units * 25
        sta tmp
        sta tmp2
        ldx energy
        beq _energy_done
        sed
-       lda tmp
        clc
        adc #$25
        sta tmp
        lda tmp2
        adc #0
        sta tmp2
        dex
        bne -
        cld
_energy_done
        lda tmp2
        sta bonus_energy
        lda tmp
        sta bonus_energy+1
        lda miss_tally
        bne _add
        lda #>SCORE_CLEAN_SWEEP
        sta bonus_clean
_add    lda bonus_time+1
        ldx bonus_time
        jsr score_add
        lda bonus_energy+1
        ldx bonus_energy
        jsr score_add
        lda bonus_clean+1
        ldx bonus_clean
        jsr score_add
        ; fall through

outro_start
        lda #GS_OUTRO
        sta game_state
        lda bld_flags               ; the last stop: the finale
        and #BF_CORK
        beq +
        lda outcome                 ; OUT_WIN
        bne +
        jmp finale_start
+       ldx outcome
        lda outro_lo,x
        pha
        lda outro_hi,x
        tax
        pla
        jmp scene_start

outcome_draw
        lda #PANEL_TOP
        sta row
-       jsr clear_row
        inc row
        lda row
        cmp #PANEL_BOTTOM+1
        bne -
        lda #PANEL_TOP
        sta row
        jsr brick_row
        lda #PANEL_BOTTOM
        sta row
        jsr brick_row

        lda outcome                 ; title and verdict
        asl a
        tax
        lda outcome_texts+1,x
        pha
        lda outcome_texts,x
        ldx #PANEL_TOP+2
        stx row
        ldx #PEN1
        stx pen
        jsr print_text_centered
        pla
        bne +
        jsr win_verdict
+       ldx #PANEL_TOP+3
        stx row
        ldx #PEN3
        stx pen
        jsr print_text_centered

        lda #PANEL_TOP+5
        sta row
        lda #STR_LBL_MISSES
        jsr panel_label
        lda #PANEL_VALUE_COL+2
        sta col
        lda #<miss_tally
        ldx #>miss_tally
        ldy #1
        jsr bcd_at
        jsr print_bcd
        lda #PANEL_TOP+6
        sta row
        lda #<bonus_time
        ldx #>bonus_time
        ldy #STR_LBL_TIME
        jsr panel_line
        lda #PANEL_TOP+7
        sta row
        lda #<bonus_energy
        ldx #>bonus_energy
        ldy #STR_LBL_ENERGY
        jsr panel_line
        lda #PANEL_TOP+8
        sta row
        lda #<bonus_clean
        ldx #>bonus_clean
        ldy #STR_LBL_CLEAN
        jsr panel_line
        lda #PANEL_TOP+9
        sta row
        lda #STR_LBL_SCORE
        jsr panel_label
        lda #PANEL_VALUE_COL-2
        sta col
        lda #<score
        ldx #>score
        ldy #3
        jsr bcd_at
        jsr print_bcd_zeros
        lda #PANEL_BOTTOM-1
        sta row
        lda #PEN2
        sta pen
        lda #STR_PRESS_FIRE
        ; fall through

; In: A = STR_*, row, pen.
print_text_centered
        jsr get_string
        jmp print_centered

; Out: A = verdict string for a win, by Misses against the building's tolerance.
win_verdict
        lda miss_tally
        bne +
        lda #STR_OUT_CLEAN
        rts
+       cmp miss_ok
        bcc +
        beq +
        lda #STR_OUT_BARELY
        rts
+       lda #STR_OUT_GOOD
        rts

; In: row, A/X = 2 BCD bytes (high first), Y = label STR_*. Label left, value right.
panel_line
        sta ptr2
        stx ptr2+1
        lda ptr2
        pha
        lda ptr2+1
        pha
        tya
        jsr panel_label
        pla
        sta ptr2+1
        pla
        sta ptr2
        lda #2
        sta bcd_n
        lda #PANEL_VALUE_COL
        sta col
        jmp print_bcd

; In: row, A = label STR_*. Out: pen = white.
panel_label
        ldx #PEN3
        stx pen
        jsr get_string
        lda #PANEL_LABEL_COL
        sta col
        jmp print_str

; In: row. A row of bricks across the screen.
brick_row
        lda #0
        sta col
-       lda #TILE_BRICK
        jsr draw_tile_at
        inc col
        lda col
        cmp #MAP_W
        bne -
        rts

; title, verdict per OUT_* (verdict 0 = graded by win_verdict)
outcome_texts
        .byte STR_EXIT_DONE, 0
        .byte STR_OUT_TIMEUP, STR_OUT_DELAY
        .byte STR_OUT_TIMEUP, STR_OUT_RIBBON
        .byte STR_OUT_FIRED, STR_OUT_NOENERGY
