; ---------------------------------------------------------------- siesta
; From the second destination on: every 40-60 s it is quiet hours, for 8 s. The light goes
; low and everyone falls asleep where they stand - entertainers, Don Mustachio, Bambis,
; Tasha - so Thanos can walk straight past them. But set off a trap and he wakes the whole
; place up: that's the end of the siesta, and a hat (tasha.asm work_noticed).
; palette_normal (video.asm) uses the low light while it lasts, so a room change or a phone
; call doesn't end it early: the walls ($d022) go dark grey and orange ($d023) brown.

SIESTA_GAP      = 2000              ; frames between siestas, plus up to 1023
SIESTA_LEN      = 400               ; 8 s

; The test harness pokes this: 0 never, 1 from the second destination, 2 everywhere.
siestas_enabled .byte 1

; Every play frame, whatever Thanos is doing.
siesta_update
        lda siestas_enabled
        beq _rts
        sec
        sbc #1
        ora camp_index              ; not at the airport
        beq _rts
        lda siesta_timer
        ora siesta_timer+1
        beq siesta_schedule         ; a new building: the first one is still to come
        lda siesta_timer
        bne +
        dec siesta_timer+1
+       dec siesta_timer
        lda siesta_timer
        ora siesta_timer+1
        bne _rts
        lda siesta                  ; time: off to sleep, or up again
        bne siesta_over
        lda pl_state                ; not in the middle of a trap or a call: next frame
        beq +
        lda #1
        sta siesta_timer
        rts
+       lda #1
        sta siesta
        jsr palette_normal
        lda #<sfx_powerdown
        ldx #>sfx_powerdown
        jsr sfx_play
        lda #STR_SIESTA
        jsr caption_show
        lda #<SIESTA_LEN
        sta siesta_timer
        lda #>SIESTA_LEN
        sta siesta_timer+1
_rts    rts

; Everybody up.
siesta_over
        lda #0
        sta siesta
        jsr palette_normal
        ; fall through

siesta_schedule
        jsr rand
        and #3
        sta siesta_timer+1
        jsr rand
        clc
        adc #<SIESTA_GAP
        sta siesta_timer
        lda siesta_timer+1
        adc #>SIESTA_GAP
        sta siesta_timer+1
        rts

; A building starts or ends: everybody awake, nothing scheduled.
siesta_reset
        lda #0
        sta siesta
        sta siesta_timer
        sta siesta_timer+1
        rts
