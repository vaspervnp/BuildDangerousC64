; ---------------------------------------------------------------- blackouts
; From the second building on, the owner hasn't paid the electricity bill: every 40-60 s
; the lights go for 5 s. Orange ($d023: floors, frames) goes black and the walls ($d022)
; dark blue; only the cells' own colours still show - the sockets, the hats - and the
; sprites. The workers keep throwing. palette_normal (video.asm) uses the dark colours
; while it lasts, so a room change or a phone call doesn't switch the lights back on.

BLACKOUT_GAP    = 2000              ; frames between blackouts, plus up to 1023
BLACKOUT_LEN    = 250               ; 5 s

; The tests poke this to 0 for scripts written without them.
blackouts_enabled .byte 1

; Every play frame, whatever Thanos is doing.
blackout_update
        lda blackouts_enabled
        beq _rts
        lda camp_index              ; not in the first building
        beq _rts
        lda blackout_timer
        ora blackout_timer+1
        beq _schedule               ; a new building: the first one is still to come
        lda blackout_timer
        bne +
        dec blackout_timer+1
+       dec blackout_timer
        lda blackout_timer
        ora blackout_timer+1
        bne _rts
        lda blackout                ; time: lights off, or back on
        eor #1
        sta blackout
        pha
        jsr palette_normal
        pla
        beq _schedule
        lda #<BLACKOUT_LEN
        sta blackout_timer
        lda #>BLACKOUT_LEN
        sta blackout_timer+1
        lda #<sfx_powerdown
        ldx #>sfx_powerdown
        jsr sfx_play
        lda #STR_BLACKOUT
        jmp caption_show
_schedule
        jsr rand
        and #3
        sta blackout_timer+1
        jsr rand
        clc
        adc #<BLACKOUT_GAP
        sta blackout_timer
        lda blackout_timer+1
        adc #>BLACKOUT_GAP
        sta blackout_timer+1
_rts    rts

; A building starts or ends: lights on, nothing scheduled.
blackout_reset
        lda #0
        sta blackout
        sta blackout_timer
        sta blackout_timer+1
        rts
