; ---------------------------------------------------------------- first-time hints
; A window, away from Thanos, the first times something comes up (campaign-wide, so in
; practice at the airport):
;   the first three traps within reach - the third adds that he's on his own now, and that
;   Tasha mustn't see
;   a room whose traps have all gone off, until he first sends a postcard: press M
;   an ice cream, until he first takes one: what it's for
; It closes when he walks away, or something happens.

HINT_TRAPS      = 3
HINT_ROWS       = 6             ; bricks, four lines, bricks
HINT_TOP        = 2             ; where he isn't: the top, or just above the bottom
HINT_BOTTOM     = MAP_H-HINT_ROWS

; Close the window, if one is up: put those rows of the room back.
hint_hide
        lda hint_row
        bne +
        rts
+       sta row
        lda #0
        sta hint_row
        lda #HINT_ROWS
        jsr rows_restore
        jmp player_draw

; Every play frame, after the player.
hint_update
        lda pl_state                ; walking only; a trap, a call or a selfie closes it
        bne hint_hide
        jsr mark_hint_due           ; a cleared room, not signed off: that comes first
        lda #HK_MARK
        bcs _want
        jsr hazard_in_reach
        bcc hint_hide
        ldy #HZ_TYPE                ; something to pick up: an alibi, the first time
        lda (hz),y
        cmp #HZ_EVIDENCE
        bcc _real
        cmp #HZ_ALIBI
        bne hint_hide
        lda hint_alibi
        bne hint_hide
        lda #HK_ALIBI
        bne _want
_real   lda hz                      ; the trap the last window was for?
        cmp hint_ptr
        bne _new_trap
        lda hz+1
        cmp hint_ptr+1
        beq _trap
_new_trap
        lda hint_count              ; a new trap: one of the first three?
        cmp #HINT_TRAPS
        bcs hint_hide
        inc hint_count
        lda hz
        sta hint_ptr
        lda hz+1
        sta hint_ptr+1
        jsr hint_hide               ; (a window still up for another trap)
_trap   lda hint_count              ; two lines, or four on the last
        cmp #HINT_TRAPS
        lda #HK_TRAP
        bcc _want
        lda #HK_LAST
_want   cmp hint_kind               ; the window wanted: up already?
        bne _new
        lda hint_row
        beq _show
        rts
_new    pha
        jsr hint_hide
        pla
        sta hint_kind
_show   lda pl_y                    ; where he isn't
        cmp #12
        lda #HINT_TOP
        bcs +
        lda #HINT_BOTTOM
+       sta hint_row
        sta row
        jsr brick_row
        lda #HINT_ROWS-2            ; the sides, black inside
        sta cnt
_side   inc row
        jsr cell_ptrs
        ldy #MAP_W-2
        lda #TILE_BLACK
-       sta (scr),y
        dey
        bne -
        lda #0
        sta col
        lda #TILE_BRICK
        jsr draw_tile_at
        lda #MAP_W-1
        sta col
        lda #TILE_BRICK
        jsr draw_tile_at
        dec cnt
        bne _side
        inc row
        jsr brick_row
        ldx hint_kind               ; the text: line count, then row, string, pen per line
        lda hint_texts_lo-1,x
        sta ptr3
        lda hint_texts_hi-1,x
        sta ptr3+1
        ldy #0
        lda (ptr3),y
        sta cnt
_line   iny
        lda (ptr3),y
        clc
        adc hint_row
        sta row
        iny
        lda (ptr3),y
        sta tmp
        iny
        lda (ptr3),y
        sta pen
        sty tmp2
        lda tmp
        jsr print_text_centered
        ldy tmp2
        dec cnt
        bne _line
        rts

HK_TRAP         = 1
HK_LAST         = 2
HK_MARK         = 3
HK_ALIBI        = 4
hint_texts_lo   .byte <ht_trap, <ht_last, <ht_mark, <ht_alibi
hint_texts_hi   .byte >ht_trap, >ht_last, >ht_mark, >ht_alibi
ht_trap .byte 2, 2,STR_HINT_TRAP1,PEN3, 3,STR_HINT_TRAP2,PEN3
ht_last .byte 4, 1,STR_HINT_TRAP1,PEN3, 2,STR_HINT_TRAP2,PEN3
        .byte    3,STR_HINT_OWN1,PEN1,  4,STR_HINT_OWN2,PEN1
ht_mark .byte 2, 2,STR_HINT_MARK1,PEN3, 3,STR_HINT_MARK2,PEN3
ht_alibi .byte 2, 2,STR_HINT_ALIBI1,PEN3, 3,STR_HINT_ALIBI2,PEN3

; Out: carry set if this room's traps have all gone off, it isn't signed off yet and
; no room has been signed off this campaign (after that he knows about M).
mark_hint_due
        lda hint_marked
        bne _no
        jsr room_is_marked
        bne _no
        lda room_hazards
        sta ptr
        lda room_hazards+1
        sta ptr+1
        ldy #0
        lda (ptr),y
        beq _no
        sta cnt
        lda #0
        sta tmp                     ; traps gone off
_loop   iny
        iny
        iny
        lda (ptr),y                 ; type
        iny
        cmp #HZ_EVIDENCE
        bcs _next                   ; things to pick up don't count
        lda (ptr),y                 ; state
        cmp #HZ_ARMED
        beq _no                     ; one still armed
        inc tmp
_next   dec cnt
        bne _loop
        lda tmp
        cmp #1                      ; carry if at least one
        rts
_no     clc
        rts
