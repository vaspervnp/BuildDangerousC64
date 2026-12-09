; ---------------------------------------------------------------- the inspector's sixth sense
; With an armed trap within reach (the same test as SPACE's), a "?" tingles over Thanos's
; head, blinking white and orange: the first three traps get the hint window as well,
; the rest only this. Not in mid-air, not over the owner's papers, not under the HUD.
; It sits in the cell row over his head, from the middle of his left cell to the middle
; of his right one: sprite 6.

SENSE_BLINK     = 8                 ; frames per colour

; Every play frame, after the player.
sense_update
        lda pl_state
        bne sense_hide
        lda cg_on                   ; (its sprite is a dancer's)
        cmp #CG_DANCING
        beq sense_hide
        lda pl_jump
        bne sense_hide
        lda pl_y
        cmp #HUD_ROWS+1             ; room for it over his head
        bcc sense_hide
        jsr hazard_in_reach
        bcc sense_hide
        ldy #HZ_TYPE
        lda (hz),y
        cmp #HZ_SHARE               ; (it gives him the same feeling)
        bcs _tingle                 ; ... as do the old ones
        cmp #HZ_EVIDENCE
        bcs sense_hide              ; things to pick up don't
_tingle
        ldx pl_y
        dex                         ; the row over his head
        lda sense_on
        beq _new
        cpx sense_xy+1              ; still there: blink
        bne _moved
        lda pl_x
        cmp sense_xy
        beq _blink
_moved  jsr sense_hide              ; he moved: from the old place to the new
        ldx pl_y
        dex
_new    stx sense_xy+1
        lda pl_x
        sta sense_xy
        lda #1
        sta sense_on
        lda #0
        sta sense_tick
        beq _paint
_blink  inc sense_tick
        lda sense_tick
        and #SENSE_BLINK-1
        beq _paint
        rts
_paint  lda sense_xy
        sta col
        lda sense_xy+1
        sta row
        lda #AF_SENSE
        ldx #SP_SENSE
        jsr spr_place
        lda spr_xlo+SP_SENSE        ; half a cell right: over the middle of him
        clc
        adc #4
        sta spr_xlo+SP_SENSE
        bcc +
        inc spr_xhi+SP_SENSE
+       lda sense_tick
        and #SENSE_BLINK
        beq +
        lda #ORANGE
        bne ++
+       lda #WHITE
+       sta spr_col+SP_SENSE
        rts

; Take it away, if it is up. Called too as a trap, a call or a selfie starts.
; Preserves A, X, Y.
sense_hide
        pha
        lda sense_on
        beq +
        lda #0
        sta sense_on
        txa
        pha
        ldx #SP_SENSE
        jsr spr_hide
        pla
        tax
+       pla
        rts
