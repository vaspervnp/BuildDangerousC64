; ---------------------------------------------------------------- first-trap hints
; The first three traps Thanos comes within reach of (campaign-wide, so in practice in
; Sunny Vale) open a window: "You are in front of a trap. Press SPACE to activate it."
; The third adds "From now on, you are on your own. Find and activate all the traps."
; The window closes when the trap goes off or he walks away, and opens again if he comes
; back to that trap. After the third trap, no more.
; And when he has set off every trap in a room, until he first signs one off: "This room is
; clear. Don't forget to sign it off: press M."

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
        lda hz                      ; the trap the last window was for?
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
hint_texts_lo   .byte <ht_trap, <ht_last, <ht_mark
hint_texts_hi   .byte >ht_trap, >ht_last, >ht_mark
ht_trap .byte 2, 2,STR_HINT_TRAP1,PEN3, 3,STR_HINT_TRAP2,PEN3
ht_last .byte 4, 1,STR_HINT_TRAP1,PEN3, 2,STR_HINT_TRAP2,PEN3
        .byte    3,STR_HINT_OWN1,PEN1,  4,STR_HINT_OWN2,PEN1
ht_mark .byte 2, 2,STR_HINT_MARK1,PEN3, 3,STR_HINT_MARK2,PEN3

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
        beq _next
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
