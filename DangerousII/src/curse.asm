; ---------------------------------------------------------------- the Pharaoh's curse
; In a tomb (building file: curse), every 25-45 s, for 6 s, left is right and right is left;
; the walls turn purple meanwhile. Reading what it says on one of the Pharaoh's old traps
; (HZ_OLD) brings it on at once, for 10 s: the traps are safe, the small print isn't.

CURSE_GAP       = 1250              ; frames between curses, plus up to 1023
CURSE_LEN       = 300
CURSE_OLD       = 500
CURSE_COLOUR    = PURPLE

; The test harness pokes this to 0 for scripts written without it.
curse_enabled   .byte BF_CURSE

; Every play frame, before the player. Waits, like everyone, for traps and calls.
curse_update
        lda curse_enabled
        and bld_flags
        beq _rts
        lda pl_state
        beq +
_rts    rts
+
        lda curse_timer
        ora curse_timer+1
        beq curse_schedule          ; just arrived
        lda curse_timer
        bne +
        dec curse_timer+1
+       dec curse_timer
        lda curse_on
        bne curse_cursed
        lda curse_timer
        ora curse_timer+1
        bne _rts
        lda #<CURSE_LEN
        ldx #>CURSE_LEN
        ; fall through

; In: A/X = for how many frames.
curse_start
        sta curse_timer
        stx curse_timer+1
        lda curse_on
        bne _say                    ; already: but longer now
        lda #1
        sta curse_on
        lda wall_colour
        sta curse_ink
        lda #CURSE_COLOUR
        sta wall_colour
        jsr palette_normal
_say    lda #<sfx_curse
        ldx #>sfx_curse
        jsr sfx_play
        lda #STR_CURSE
        jmp caption_show

curse_cursed
        lda curse_timer
        ora curse_timer+1
        beq _over
        lda keys                    ; (both at once are the same either way)
        and #KEY_LEFT+KEY_RIGHT
        beq _rts
        cmp #KEY_LEFT+KEY_RIGHT
        beq _rts
        lda keys
        eor #KEY_LEFT+KEY_RIGHT
        sta keys
_rts    rts
_over   jsr curse_lift
        lda #STR_CURSE_OVER
        jsr caption_show
        ; fall through

curse_schedule
        jsr rand
        and #3
        sta curse_timer+1
        jsr rand
        clc
        adc #<CURSE_GAP
        sta curse_timer
        lda curse_timer+1
        adc #>CURSE_GAP
        sta curse_timer+1
        rts

; A building starts or ends: not cursed, nothing scheduled.
curse_reset
        lda #0
        sta curse_timer
        sta curse_timer+1
        lda curse_on
        bne curse_lift
        rts

curse_lift
        lda #0
        sta curse_on
        lda curse_ink
        sta wall_colour
        jmp palette_normal
