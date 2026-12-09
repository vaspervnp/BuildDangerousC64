; ---------------------------------------------------------------- the ship rolls
; Afloat (building file: rolls), every 14-24 s the whole ship leans to one side for 4 s. All
; its floors run downhill, like a baggage belt (player.asm pl_belt): standing still he slides,
; uphill is slow, downhill quick - ducking, he holds on, and stairs and ladders have rails.
; And something that wasn't screwed down comes sliding along his floor from the high side:
; jump it, like anything the fun team throws at the feet (workers.asm pj_*).
; The volcano (building file: volcano) does the same, with earthquakes, and lumps of lava.
; The picture leans too: 38 columns, scrolled to one side ($d016; the CPC moved the CRTC's
; horizontal sync by a character).

ROLL_GAP        = 700               ; frames between rolls, plus up to 511
ROLL_LEN        = 200
ROLL_AT         = 170               ; with this many frames to go, here it comes
LOOSE_GFX       = 15                ; small.png: a barrel, two spin frames
SNOW_GFX        = 17                ; or a snowball
ROCK_GFX        = 19                ; or a lump of lava
LOOSE_SPEED     = 3
CTRL2_LEVEL     = $18               ; multicolour, 40 columns
CTRL2_RIGHT     = $17               ; 38 columns, the picture 7 pixels right
CTRL2_LEFT      = $10               ; 38 columns, as far left as it goes

; The test harness pokes this to 0 for scripts written without it.
rolls_enabled   .byte BF_ROLLS+BF_CORK

; Every play frame. Waits, like everyone, for traps and calls.
roll_update
        lda rolls_enabled
        and bld_flags
        beq _rts
        lda pl_state
        bne _rts
        lda roll_timer
        ora roll_timer+1
        beq roll_schedule           ; just come aboard
        lda roll_timer
        bne +
        dec roll_timer+1
+       dec roll_timer
        lda roll_dir
        bne _leaning
        lda siesta                  ; (none begins in quiet hours: if it comes to 0, another is
        ora roll_timer              ; scheduled instead)
        ora roll_timer+1
        bne _rts
        jsr rand                    ; over we go
        asl a
        bcc +
        lda #TILEF_BELT_R
        ldx #CTRL2_RIGHT
        ldy #STR_ROLL_R
        bne _lean
+       lda #TILEF_BELT_L
        ldx #CTRL2_LEFT
        ldy #STR_ROLL_L
_lean   sta roll_dir
        sty tmp4
        txa
        jsr roll_picture
        lda #<sfx_roll
        ldx #>sfx_roll
        jsr sfx_play
        lda roll_seen               ; the first one: what to do about it
        ldx #1
        stx roll_seen
        cmp #0
        bne +
        lda #STR_ROLL_HINT
        sta tmp4
+       jsr quaking
        beq _said
        lda tmp4
        cmp #STR_ROLL_HINT
        lda #STR_QUAKE_HINT
        beq +
        lda #STR_QUAKE
+       sta tmp4
_said   lda tmp4
        jsr caption_show
        lda #<ROLL_LEN
        sta roll_timer
        lda #>ROLL_LEN
        sta roll_timer+1
_rts    rts
_leaning
        lda roll_timer
        ora roll_timer+1
        beq _level
        lda roll_timer              ; (ROLL_LEN fits in a byte)
        cmp #ROLL_AT
        bne _rts
        jmp roll_loose
_level  jsr roll_level
        ; fall through

roll_schedule
        jsr rand
        and #1
        sta roll_timer+1
        jsr rand
        clc
        adc #<ROLL_GAP
        sta roll_timer
        lda roll_timer+1
        adc #>ROLL_GAP
        sta roll_timer+1
        rts

; A building starts or ends: nothing scheduled, and on an even keel.
roll_reset
        lda #0
        sta roll_timer
        sta roll_timer+1
        sta roll_seen
roll_level
        lda #0
        sta roll_dir
        lda #CTRL2_LEVEL
        ; fall through

; In: A = $d016.
roll_picture
        sta VIC_CTRL2
        rts

; Out: Z clear if it isn't a ship (the volcano).
quaking
        lda bld_flags
        and #BF_CORK
        rts

; At the ski resort, a trap going off is noise enough to start an avalanche: a snowball along
; his floor. In: hz = the trap that just went off.
avalanche_enabled .byte BF_SKIS     ; (the test harness pokes 0)

avalanche
        lda avalanche_enabled
        and bld_flags
        beq _rts
        ldy #HZ_TYPE
        lda (hz),y
        cmp #HZ_EVIDENCE            ; picking things up is quiet
        bcs _rts
        jsr rand                    ; from either side
        sta tmp4
        lda #SNOW_GFX
        jsr loose_start
        lda pj_on
        beq _rts
        lda #<sfx_roll
        ldx #>sfx_roll
        jsr sfx_play
        lda #STR_AVALANCHE
        jmp caption_show
_rts    rts

; Something comes loose at the high side, on his floor, if nothing is flying already.
roll_loose
        lda roll_dir
        sta tmp4
        jsr quaking
        bne +
        lda #LOOSE_GFX
        bne loose_start
+       lda #ROCK_GFX
loose_start                         ; A = what: its frame; tmp4 bit 7: from the right
        sta loose_what
        jsr on_floor                ; he's on the stairs, a ladder, or in the air: missed him
        ora pl_jump
        ora pj_on
        bne _rts
        ldx pl_y                    ; at the feet
        inx
        stx pj_row
        stx row
        lda #0
        ldx #1
        bit tmp4                    ; (TILEF_BELT_L is)
        bpl +
        lda #MAP_W-1
        ldx #$ff
+       sta col
        stx tmp3
_find   jsr flags_at                ; in from the wall, if there is one
        and #TILEF_SOLID
        beq _start
        lda col
        clc
        adc tmp3
        sta col
        cmp #MAP_W
        bcc _find
_rts    rts
_start  lda col                     ; (not out of thin air under his nose)
        sec
        sbc pl_x
        clc
        adc #4
        cmp #9
        bcc _rts
        lda col
        sta pj_x
        lda tmp3
        sta pj_dx
        lda loose_what
        sta pj_gfx
        lda #LOOSE_SPEED
        sta pj_speed
        sta pj_wait
        lda #1
        sta pj_on
        jmp pj_enter
