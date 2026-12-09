; ---------------------------------------------------------------- the owner's nephew
; Bambis, influencer, paces one floor of many rooms (room data: after the hazards). If he
; gets within a cell of Thanos he takes a selfie: Thanos is stuck for a few seconds -
; two camera flashes and a caption - while the clock runs. And it's online at once: Tasha
; is one of his thirteen followers, and here she comes. A few seconds later he is ready
; for another. He can be dodged: jump over him, or wait up a flight while he walks under.
; He is sprite 1.

NEPHEW_DELAY    = 9             ; frames per step
SELFIE_PAIRS    = 3             ; pairs of captions, taken in turn
NEPHEW_REST     = 200           ; frames after a selfie before he wants another

; The tests poke this to 0 for scripts written without him.
nephew_enabled  .byte 1

selfie_lines
        .byte STR_NEPHEW_HI1, STR_NEPHEW_BYE1
        .byte STR_NEPHEW_HI2, STR_NEPHEW_BYE2
        .byte STR_NEPHEW_HI3, STR_NEPHEW_BYE3

; Out: ptr = the room data past the hazard list (the nephew's byte).
room_people
        lda room_hazards
        sta ptr
        lda room_hazards+1
        sta ptr+1
        ldy #0
        lda (ptr),y                 ; past the hazard list
        asl a
        asl a
        sec                         ; + 1: the count
        adc ptr
        sta ptr
        bcc +
        inc ptr+1
+       rts

; After a room is drawn: is he in it?
nephew_init
        lda #0
        sta npc_on
        ldx #SP_NPC
        jsr spr_hide
        lda nephew_enabled
        beq _rts
        jsr room_people
        ldy #0
        lda (ptr),y
        beq _rts
        sta npc_on
        ldx #3                      ; npc_x, npc_y, npc_min, npc_max
-       lda nephew_src,x
        tay
        lda (ptr),y
        sta npc_x,x
        dex
        bpl -
        lda #0
        sta npc_dir
        sta npc_done
        sta npc_anim
        sta npc_pose
        lda #NEPHEW_DELAY
        sta npc_wait
        jmp nephew_draw
_rts    rts

nephew_src      .byte 1, 2, 3, 4

nephew_draw
        lda npc_pose
        beq +
        lda #AF_NEPHEW_SELFIE
        bne _frame
+       lda npc_anim
        clc
        adc #AF_NEPHEW
_frame  ldx npc_x
        stx col
        ldx npc_y
        stx row
        ldx #SP_NPC
        jmp spr_place

; Every play frame, after the player: walk, maybe pounce.
nephew_update
        lda npc_on
        bne +
        rts
+       lda pl_state                ; PS_WALK only: not over a vignette or the phone
        bne +
        lda siesta                  ; fast asleep
        beq ++
+       rts
+       lda npc_done                ; resting after the last selfie?
        beq _look
        dec npc_done
        jmp _walk
_look   lda pl_jump                 ; no selfie with Thanos in the air
        bne _walk
        lda pl_y                    ; within a cell, same floor: selfie
        sec
        sbc npc_y
        clc
        adc #1
        cmp #3
        bcs _walk
        lda pl_x
        sec
        sbc npc_x
        clc
        adc #1
        cmp #3
        bcs _walk
        jmp selfie_start
_walk   dec npc_wait
        bne _rts
        lda #NEPHEW_DELAY
        sta npc_wait
        lda npc_dir
        bne _left
        inc npc_x
        lda npc_x
        cmp npc_max
        jmp _moved
_left   dec npc_x
        lda npc_x
        cmp npc_min
_moved  bne _anim
        lda npc_dir                 ; the end of his beat: turn round
        eor #1
        sta npc_dir
_anim   lda npc_anim
        eor #1
        sta npc_anim
        jmp nephew_draw
_rts    rts

selfie_start
        jsr sense_hide
        lda #PS_SELFIE
        sta pl_state
        lda #NEPHEW_REST
        sta npc_done
        lda #1
        sta npc_pose
        lda #0
        sta selfie_step
        sta selfie_timer
        jsr nephew_draw
        jsr player_draw
        lda selfie_index            ; this selfie's captions
        asl a
        tax
        lda selfie_lines,x
        jmp caption_show

; PS_SELFIE: a little timed sequence. Steps: 0 pose (caption already up), 1 flash,
; 2 dark, 3 flash, 4 dark + his sign-off line, 5 done.
selfie_update
        lda selfie_timer
        beq _step
        dec selfie_timer
        rts
_step   lda selfie_step
        inc selfie_step
        ldx #70
        cmp #0
        beq _wait                   ; 0: let the caption type out
        cmp #5
        beq _done
        lsr a
        bcc _dark                   ; 2, 4
        lda #FX_FLASH               ; 1, 3: flash
        jsr set_fx
        lda #<sfx_click
        ldx #>sfx_click
        jsr sfx_play
        ldx #3
        bne _wait
_dark   pha
        lda #FX_NONE
        jsr set_fx
        pla
        ldx #8
        cmp #2                      ; (A = step/2: 1 = step 2, 2 = step 4)
        beq _bye
_wait   stx selfie_timer
        rts
_bye    lda selfie_index
        asl a
        tax
        lda selfie_lines+1,x
        jsr caption_show
        lda #90
        sta selfie_timer
        rts
_done   lda selfie_index
        clc
        adc #1
        cmp #SELFIE_PAIRS
        bcc +
        lda #0
+       sta selfie_index
        lda #0
        sta npc_pose
        sta pl_state                ; PS_WALK
        jsr tasha_summon            ; it's online: she knows where he is now
        jsr nephew_draw
        jmp player_draw
