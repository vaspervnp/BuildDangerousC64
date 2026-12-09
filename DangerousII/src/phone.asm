; ---------------------------------------------------------------- Lakis's phone calls
; A few times per stop (the header says how many; the times are random: the first
; 20-51 s into the inspection, then every 30-61 s) the trainee minding the office phones.
; Thanos has to take it: input is locked and the clock keeps running, so the call is the
; delay. Lakis asks something; the right answer ends the call quickly (and scores), the
; wrong one - or eight seconds of silence - gets a longer reply, an accident report, and
; one more bandage on Lakis's portrait for the rest of the trip.
;
; The panel: 7 rows across the screen, at the top, or at the bottom when Thanos is up there.
;   row P           bricks
;   rows P+1..P+5   col 0 brick, cols 1-32 text, col 33 brick, cols 34-37 the face
;                   (rows P+1..P+4, sprites 4-7; black under it), cols 38-39 bricks
;   row P+6         bricks
; The caller's lines on rows P+1 and P+2, the two answers on rows P+4 and P+5. Talking is
; the mouth open and shut (the second set of four sprite frames). The bandages are
; characters in front of the face: its sprites go behind the characters' foreground
; colours ($d01b) while it is up.

CS_RING         = 0             ; phone ringing, he fumbles for it
CS_TALK         = 1             ; she's talking (mouth moving)
CS_HOLD         = 2             ; her line stays up a moment
CS_CHOOSE       = 3             ; pick an answer: Up/Down, Fire

CALL_RING       = 60
CALL_TALK       = 48
CALL_HOLD       = 70
CALL_WAIT       = 200           ; x2 frames = 8 s to answer, then she notices the silence
MOUTH_FRAMES    = 6
PHONE_TOP       = 2
PHONE_BOTTOM    = 17
PANEL_ROWS      = 7
PANEL_TEXT_COL  = 2
ANSWER_COL      = 4
FACE_COL        = 34
SCORE_CALL      = $50
CALL_SCRIPT_COUNT = 6
CALL_ENVELOPE   = 5             ; the one about where the policies are
CS_SIZE         = 9             ; call script: Q1, Q2, good, bad, yes1, yes2, no1, no2,
                                ; 1 if the good answer is listed first

; The tests poke this to 0 for scripts written without calls.
calls_enabled   .byte 1

call_scripts
        .byte STR_CALL1_Q1, STR_CALL1_Q2, STR_CALL1_GOOD, STR_CALL1_BAD
        .byte STR_CALL1_YES1, STR_CALL1_YES2, STR_CALL1_NO1, STR_CALL1_NO2, 1
        .byte STR_CALL2_Q1, STR_CALL2_Q2, STR_CALL2_GOOD, STR_CALL2_BAD
        .byte STR_CALL2_YES1, STR_CALL2_YES2, STR_CALL2_NO1, STR_CALL2_NO2, 0
        .byte STR_CALL3_Q1, STR_CALL3_Q2, STR_CALL3_GOOD, STR_CALL3_BAD
        .byte STR_CALL3_YES1, STR_CALL3_YES2, STR_CALL3_NO1, STR_CALL3_NO2, 0
        .byte STR_CALL4_Q1, STR_CALL4_Q2, STR_CALL4_GOOD, STR_CALL4_BAD
        .byte STR_CALL4_YES1, STR_CALL4_YES2, STR_CALL4_NO1, STR_CALL4_NO2, 1
        .byte STR_CALL5_Q1, STR_CALL5_Q2, STR_CALL5_GOOD, STR_CALL5_BAD
        .byte STR_CALL5_YES1, STR_CALL5_YES2, STR_CALL5_NO1, STR_CALL5_NO2, 1
        .byte STR_CALL6_Q1, STR_CALL6_Q2, STR_CALL6_GOOD, STR_CALL6_BAD
        .byte STR_CALL6_YES1, STR_CALL6_YES2, STR_CALL6_NO1, STR_CALL6_NO2, 0
call_scripts_end
        .cerror call_scripts_end-call_scripts != CALL_SCRIPT_COUNT*CS_SIZE

rant_lines
        .byte STR_RANT1A, STR_RANT1B, STR_RANT2A, STR_RANT2B, STR_RANT3A, STR_RANT3B

CALL_FIRST      = 20            ; seconds: never before this
CALL_GAP        = 30            ; at least this long between calls
CALL_SPREAD     = 31            ; plus 0..CALL_SPREAD (a mask)

; In: X = number of calls (1-3). Picks this building's call times into bld_calls
; (seconds into the inspection; 0 = no more calls). Preserves ptr.
phone_schedule
        lda #0
        ldy #5
-       sta bld_calls,y
        dey
        bpl -
        stx cnt
        lda #<CALL_FIRST
        sta tmp
        lda #>CALL_FIRST
        sta tmp2
        ldy #0
_next   sty tmp3
        jsr rand
        ldy tmp3
        and #CALL_SPREAD
        clc
        adc tmp
        sta tmp
        sta bld_calls,y
        lda tmp2
        adc #0
        sta tmp2
        sta bld_calls+1,y
        lda tmp                     ; the next one comes at least CALL_GAP later
        clc
        adc #CALL_GAP
        sta tmp
        bcc +
        inc tmp2
+       iny
        iny
        dec cnt
        bne _next
        rts

; 16-bit xorshift (the CPC's, bit for bit). Stirred every game loop (main.asm), so the
; time spent on the title screen seeds it. Out: A = the new value's low byte.
rand
        lda rnd_seed+1              ; C = h & 1
        lsr a
        lda rnd_seed                ; A = (h & 1) << 7 | l >> 1, C = l & 1
        ror a
        eor rnd_seed+1
        sta rnd_seed+1              ; h'
        lda rnd_seed
        lsr a                       ; C = l & 1
        lda rnd_seed+1
        ror a                       ; (l & 1) << 7 | h' >> 1
        eor rnd_seed
        sta rnd_seed                ; l'
        eor rnd_seed+1
        sta rnd_seed+1              ; h'' = l' ^ h'
        lda rnd_seed
        rts

; From play_update while he is walking: is a call due?
phone_check
        lda calls_enabled
        beq _rts
        lda pl_jump                 ; not in mid-air: she can wait for him to land
        bne _rts
        lda call_next
        cmp #3
        bcs _rts
        asl a
        tay
        lda bld_calls,y
        ora bld_calls+1,y
        beq _rts                    ; no more calls in this building
        lda bld_elapsed
        cmp bld_calls,y
        lda bld_elapsed+1
        sbc bld_calls+1,y
        bcc _rts                    ; not yet
        inc call_next
        jmp phone_start
_rts    rts

phone_start
        jsr sense_hide
        lda #PS_PHONE
        sta pl_state
        lda #CS_RING
        sta call_state
        lda #0
        sta call_choice
        sta call_qlen
        sta call_qpos
        sta call_mouth
        sta call_asked
        lda #CALL_RING
        sta call_timer
        lda call_count              ; the next script, round the campaign
        tax
        inx
        cpx #CALL_SCRIPT_COUNT
        bcc +
        ldx #0
+       stx call_count
        tax
        lda times_cs,x
        clc
        adc #<call_scripts
        sta call_script
        lda #>call_scripts
        adc #0
        sta call_script+1
        lda pl_y                    ; the panel goes where he isn't
        cmp #12
        lda #PHONE_TOP
        bcs +
        lda #PHONE_BOTTOM
+       sta call_row
        lda #<sfx_ring
        ldx #>sfx_ring
        jsr sfx_play
        lda #STR_PHONE_RING
        jsr caption_show
        lda pl_x                    ; he picks up
        sta col
        lda pl_y
        sta row
        lda #AF_VIGNETTE+VF_PHONE
        ldx #SP_THANOS
        jmp spr_place

times_cs        .byte 0, CS_SIZE, 2*CS_SIZE, 3*CS_SIZE, 4*CS_SIZE, 5*CS_SIZE

; Every frame of a call (player_update, PS_PHONE).
phone_update
        lda call_state
        cmp #CS_CHOOSE
        bne +
        jmp phone_choose
+       dec call_timer
        beq _timeout
        cmp #CS_TALK
        bne _rts
        lda call_timer              ; talking: flap the mouth every MOUTH_FRAMES frames
-       sec
        sbc #MOUTH_FRAMES
        beq _flap
        bcs -
_rts    rts
_flap   lda call_mouth
        eor #1
        sta call_mouth
        jsr draw_face
        lda call_timer
        jmp sfx_babble_hi
_timeout
        lda call_state
        beq _answer                 ; CS_RING: he answers, she starts
        cmp #CS_TALK
        beq +
        jmp phone_next              ; CS_HOLD: the next thing she says, or she hangs up
+       lda #0                      ; she's said it: mouth shut
        sta call_mouth
        jsr draw_face
        lda call_asked
        bne _ask
        lda #CS_HOLD
        sta call_state
        lda #CALL_HOLD
        sta call_timer
        rts
_ask    lda #0                      ; that was the question: the answers
        sta call_asked
        lda #CS_CHOOSE
        sta call_state
        lda #CALL_WAIT
        sta call_timer
        lda #STR_PHONE_HINT         ; how to answer, on the spare row
        jsr get_string
        lda call_row
        clc
        adc #3
        sta row
        lda #PANEL_TEXT_COL
        sta col
        lda #PEN2
        sta pen
        jsr print_str
        jmp draw_answers
_answer jsr panel_draw
        lda #1
        sta call_asked
        lda call_script
        sta ptr2
        lda call_script+1
        sta ptr2+1
        ldy #0
        lda (ptr2),y
        sta tmp
        iny
        lda (ptr2),y
        tax
        lda tmp
        jmp phone_say

phone_choose
        lda keys_new
        and #KEY_UP+KEY_DOWN
        beq _fire
        lda call_choice
        eor #1
        sta call_choice
        jmp draw_answers
_fire   lda keys_new
        and #KEY_FIRE
        bne _chosen
        inc call_tick               ; the answer clock runs at half speed
        lda call_tick
        lsr a
        bcc +
        rts
+       dec call_timer
        beq +
        rts
+       lda #STR_PHONE_SILENT1      ; silence: she notices, then as a wrong answer
        ldx #STR_PHONE_SILENT2
        jsr queue_add
        jmp _wrong
_chosen lda call_script
        sta ptr2
        lda call_script+1
        sta ptr2+1
        ldy #CS_SIZE-1
        lda call_choice             ; 0 = top line: right if the good answer is listed first
        eor (ptr2),y
        beq _wrong
        lda #<SCORE_CALL
        ldx #>SCORE_CALL
        jsr score_add
        jsr hud_draw_score
        ldy #4                      ; her happy reply
        jsr _pair
        jsr queue_add
        lda #1
        sta call_happy
        jmp phone_next
_wrong  lda lakis_hurt               ; one more bandage (from the next time he's drawn)
        cmp #BANDAGES
        beq +
        inc lakis_hurt
+       ldy #6                      ; the unhappy reply
        jsr _pair
        jsr queue_add
        lda rant_index              ; and a rant, the next of three
        pha
        clc
        adc #1
        cmp #3
        bcc +
        lda #0
+       sta rant_index
        pla
        asl a
        tay
        lda rant_lines+1,y
        tax
        lda rant_lines,y
        jsr queue_add
        lda #0
        sta call_happy
        jmp phone_next
_pair   lda call_script             ; A, X = the two lines at script + Y
        sta ptr2
        lda call_script+1
        sta ptr2+1
        iny
        lda (ptr2),y
        tax
        dey
        lda (ptr2),y
        rts

; Say the next queued pair of lines, or hang up.
phone_next
        lda call_qpos
        cmp call_qlen
        bcs phone_end
        inc call_qpos
        asl a
        tay
        lda call_q+1,y
        tax
        lda call_q,y
        ; fall through

; In: A, X = her two lines (STR_*). Prints them and starts her talking.
phone_say
        sta tmp3
        stx tmp4
        jsr panel_clear_text
        lda #PEN3
        sta pen
        lda call_row
        sta row
        inc row
        lda tmp3
        jsr _line
        inc row
        lda tmp4
        jsr _line
        lda #CS_TALK
        sta call_state
        lda #CALL_TALK
        sta call_timer
        rts
_line   jsr get_string
        lda #PANEL_TEXT_COL
        sta col
        jmp print_str

; She hangs up: put the room back.
phone_end
        lda #<sfx_hangup
        ldx #>sfx_hangup
        jsr sfx_play
        lda call_happy
        beq +
        lda #STR_PHONE_END_GOOD
        bne ++
+       lda #STR_PHONE_END_BAD
+       jsr caption_show
        lda call_row
        sta row
        lda #PANEL_ROWS
        jsr rows_restore
        jsr face_hide
        lda #PS_WALK
        sta pl_state
        lda npc_on
        beq +
        jsr nephew_draw
+       lda ts_on
        beq +
        jsr tasha_draw
+       jmp player_draw

; The face off (sprites 4-7; Tasha, if she's about, is drawn again after).
face_hide
        ldx #3
-       txa
        pha
        clc
        adc #SP_FACE
        tax
        jsr spr_hide
        pla
        tax
        dex
        bpl -
        lda #0
        sta VIC_SPR_PRIO
        rts

; In: A, X = a pair of lines to say.
queue_add
        pha
        lda call_qlen
        inc call_qlen
        asl a
        tay
        pla
        sta call_q,y
        txa
        sta call_q+1,y
        rts

; ---------------------------------------------------------------- the panel
panel_draw
        lda call_row
        sta row
        jsr brick_row
        lda row
        clc
        adc #PANEL_ROWS-1
        sta row
        jsr brick_row
        lda call_row
        sta row
        lda #PANEL_ROWS-2
        sta cnt
_row    inc row
        ldx #0
-       lda panel_bricks,x
        sta col
        lda #TILE_BRICK
        stx tmp
        jsr draw_tile_at
        ldx tmp
        inx
        cpx #4
        bne -
        dec cnt
        bne _row
        lda #FACE_COL               ; under the face
        sta col
-       lda #TILE_BRICK
        jsr draw_tile_at
        inc col
        lda col
        cmp #FACE_COL+4
        bne -
        lda call_row                ; the face's cells: black behind her
        sta row
        lda #4
        sta cnt
-       inc row
        lda #FACE_COL
        sta col
-       lda #TILE_BLACK
        jsr draw_tile_at
        inc col
        lda col
        cmp #FACE_COL+4
        bne -
        dec cnt
        bne --
        jsr panel_clear_text
        jmp draw_face

panel_bricks    .byte 0, FACE_COL-1, FACE_COL+4, FACE_COL+5

; Blank the text area (rows P+1..P+5, cols 1-32).
panel_clear_text
        lda call_row
        sta row
        lda #PANEL_ROWS-2
        sta cnt
-       inc row
        jsr cell_ptrs
        lda #TILE_BLACK
        ldy #FACE_COL-2
-       sta (scr),y
        dey
        bne -
        dec cnt
        bne --
        rts

; Lakis's face: four sprites, the mouth open if call_mouth is set, then the bandages.
draw_face
        lda call_row
        clc
        adc #1
        asl a
        asl a
        asl a
        adc #50                     ; her top line on the screen
        sta tmp
        ldx #3
-       lda call_mouth              ; frame: 4 a face, the four quarters
        asl a
        asl a
        stx tmp2
        ora tmp2
        clc
        adc #AF_LAKIS
        sta spr_ptr+SP_FACE,x
        tay
        clc
        lda #SPR_BLOCK0
        adc spr_ptr+SP_FACE,x
        sta spr_ptr+SP_FACE,x
        lda sprite_colours,y
        sta spr_col+SP_FACE,x
        tya
        sta spr_frame+SP_FACE,x
        lda face_dx,x
        sta spr_xlo+SP_FACE,x
        lda #1
        sta spr_xhi+SP_FACE,x
        lda face_dy,x
        clc
        adc tmp
        sta spr_ypos+SP_FACE,x
        dex
        bpl -
        lda spr_ena
        ora #$f0
        sta spr_ena
        lda #$f0                    ; behind the bandages
        sta VIC_SPR_PRIO
        lda lakis_hurt
        beq _rts
        sta cnt
        ldx #0
-       lda call_row
        sec                         ; +1
        adc bandage_spots,x
        sta row
        lda bandage_spots+1,x
        sta col
        stx tmp2
        lda #TILE_BANDAGE
        jsr draw_tile_at
        ldx tmp2
        inx
        inx
        dec cnt
        bne -
_rts    rts

; Where the bandages go, in order: row and column of the cell
BANDAGES        = 4
bandage_spots
        .byte 1, FACE_COL+2, 0, FACE_COL+1, 2, FACE_COL+1, 3, FACE_COL

face_dx .byte <(24+FACE_COL*8), <(24+FACE_COL*8+16), <(24+FACE_COL*8), <(24+FACE_COL*8+16)
face_dy .byte 0, 0, 21, 21
        .cerror 24+FACE_COL*8 < 256, "the face is right of x 255"

; The two answers, the chosen one in white with a dash.
draw_answers
        lda call_script
        sta ptr2
        lda call_script+1
        sta ptr2+1
        ldy #2
        lda (ptr2),y                ; good
        sta tmp3
        iny
        lda (ptr2),y                ; bad
        sta tmp4
        ldy #CS_SIZE-1
        lda (ptr2),y
        bne +                       ; good first: on top
        lda tmp3
        ldx tmp4
        stx tmp3
        sta tmp4
+       lda call_row
        clc
        adc #4
        sta row
        lda tmp3
        ldx #0
        jsr _one
        inc row
        lda tmp4
        ldx #1
_one    pha                         ; A = line, X = 0 top / 1 bottom
        lda #PEN1
        sta pen
        lda #0                      ; (a space)
        cpx call_choice
        bne +
        lda #PEN3
        sta pen
        lda #GLYPH_DASH
+       ldx #PANEL_TEXT_COL
        stx col
        jsr print_char
        pla
        jsr get_string
        lda #ANSWER_COL
        sta col
        jmp print_str
