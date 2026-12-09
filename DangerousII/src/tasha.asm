; ---------------------------------------------------------------- Tasha
; She is on holiday too, and she wanders: every ten seconds or so she goes through to a
; neighbouring room, at random. A second and a half before she walks in on Thanos he hears
; her flip-flops. While she is there she paces one floor (room data: after the worker).
;
; She must not see him working. If she does as he sets a trap off - on his storey, and
; either facing his way or right next to him - then once he is back on his feet she says
; so, and it costs him a hat. Unless he has an alibi: an ice cream picked up somewhere
; (HZ_ALIBI). Then she thinks he's having fun, and the ice cream is spent. Behind her back,
; on another floor, or while she is elsewhere, he can work in peace.
;
; The same machinery (vig_after: what is said when the trap is over, and what it costs)
; serves the siesta: a trap then wakes the whole place up (siesta.asm).
; She is sprite 7 (SP_TASHA); during a phone call Lakis's face has it, and she is drawn
; again when he hangs up.

TS_STAY         = 400           ; frames in a room, plus up to 255
TS_WARN         = 75            ; flip-flop frames before she appears
TS_FLIP         = 15            ; frames per flip, or flop
TS_PACE         = 10            ; frames per step
TS_ANGRY        = 60            ; frames she stands and fumes
CAUGHT_COST     = 2             ; energy units: a hat
CAUGHT_COUNT    = 3
CAUGHT_BORDER   = 10
AF_TASHA_ANGRY  = AF_PEOPLE+17
AF_TASHA_R      = AF_PEOPLE+18  ; walking right (a pair), then left
AF_TASHA_L      = AF_PEOPLE+20
NO_AFTER        = $ff           ; vig_after: nothing to say

; The test harness pokes this to 0 for scripts written without her.
tasha_enabled   .byte 1

caught_lines
        .byte STR_CAUGHT1, STR_CAUGHT2, STR_CAUGHT3

; The inspection starts: she's in the last room, for a while.
tasha_reset
        lda #0
        sta ts_on
        sta ts_arrive
        sta ts_pose
        sta ts_summoned
        sta ts_seen
        sta alibi
        lda #NO_AFTER
        sta vig_after
        ldx bld_rooms
        dex
        stx ts_room
        ; fall through

; How long until she moves on.
tasha_stay
        jsr rand
        clc
        adc #<TS_STAY
        sta ts_timer
        lda #>TS_STAY
        adc #0
        sta ts_timer+1
        rts

; After a room is drawn: is she in it?
tasha_init
        lda #0
        sta ts_on
        sta ts_arrive
        sta ts_pose
        lda tasha_enabled
        bne +
        rts
+       lda ts_room
        cmp cur_room
        beq tasha_appear
        rts

; She's here: put her on her floor, at the end further from Thanos.
tasha_appear
        lda room_hazards            ; room data: past the hazards, the nephew, the worker
        sta ptr
        lda room_hazards+1
        sta ptr+1
        ldy #0
        lda (ptr),y
        asl a
        asl a
        tay
        iny                         ; Y -> the nephew's slot
        ldx #2
_slot   lda (ptr),y
        beq +
        iny
        iny
        iny
        iny
+       iny
        dex
        bne _slot
        lda (ptr),y
        bne +
        rts                         ; nowhere in this room for her to walk
+       sta ts_on
        ldx #0                      ; ts_x, ts_y, ts_min, ts_max
-       iny
        lda (ptr),y
        sta ts_x,x
        inx
        cpx #4
        bne -
        lda pl_x                    ; he's on the right: her left end, facing right
        cmp #MAP_W/2
        bcc +
        lda ts_min
        ldx #0
        beq ++
+       lda ts_max
        ldx #1
+       sta ts_x
        stx ts_dir
        lda #0
        sta ts_anim
        lda #TS_PACE
        sta ts_step
        lda ts_summoned             ; she came because of a selfie?
        ldx #0
        stx ts_summoned
        cmp #0
        beq +
        lda #STR_TASHA_SELFIE
        bne _say
+       lda ts_seen                 ; the first time in each building: who that is
        ldx #1
        stx ts_seen
        cmp #0
        bne tasha_draw
        lda #STR_TASHA_HERE
_say    jsr caption_show
        ; fall through

tasha_draw
        lda ts_pose
        beq +
        lda #AF_TASHA_ANGRY
        bne ++
+       lda ts_dir
        asl a
        ora ts_anim
        clc
        adc #AF_TASHA_R
+       ldx ts_x
        stx col
        ldx ts_y
        stx row
        ldx #SP_TASHA
        jmp spr_place

; Every play frame, after the player. Everyone waits for calls and vignettes, and she
; sleeps through the siesta.
tasha_update
        lda tasha_enabled
        beq _rts
        lda pl_state
        bne _rts
        lda siesta
        bne _rts
        lda ts_on
        beq +
        jsr tasha_walk
+       lda ts_arrive
        beq +
        jsr tasha_coming
+       lda ts_timer
        bne +
        dec ts_timer+1
+       dec ts_timer
        lda ts_timer
        ora ts_timer+1
        beq tasha_move
_rts    rts

; Off to a neighbouring room, whichever comes up.
tasha_move
        jsr tasha_stay
        jsr tasha_leave
        jsr rand
        and #3
        sta tmp3                    ; the exit to try first
        lda ts_room                 ; ptr2 = her room's record: .word data, .byte 4 exits
        jsr room_record
        ldx #4
_try    lda tmp3
        clc
        adc #2
        tay
        lda (ptr2),y
        cmp #NO_EXIT
        bne _go
        lda tmp3
        clc
        adc #1
        and #3
        sta tmp3
        dex
        bne _try
        rts                         ; a building of one room: she stays
_go     sta ts_room
        cmp cur_room
        beq tasha_warn
        rts
tasha_warn
        lda #TS_WARN
        sta ts_arrive
        rts

; If she's on the screen, take her off it.
tasha_leave
        lda ts_on
        beq +
        lda #0
        sta ts_on
        ldx #SP_TASHA
        jmp spr_hide
+       rts

; Bambis has put a selfie online (nephew.asm): she knows where he is.
tasha_summon
        lda ts_on
        ora ts_arrive
        bne +                       ; already here, or on her way
        lda cur_room
        sta ts_room
        lda #1
        sta ts_summoned
        jsr tasha_stay
        jmp tasha_warn
+       rts

; Flip, flop...
tasha_coming
        dec ts_arrive
        lda ts_arrive
        bne _mod
        jmp tasha_appear
_mod    sec
        sbc #TS_FLIP
        bcc _rts
        bne _mod
        lda ts_anim
        eor #1
        sta ts_anim
        bne +
        lda #<sfx_flip
        ldx #>sfx_flip
        jmp sfx_play_b
+       lda #<sfx_flop
        ldx #>sfx_flop
        jmp sfx_play_b
_rts    rts

; A step along her floor every TS_PACE frames, round again at either end.
tasha_walk
        lda ts_pose                 ; fuming: not just now
        beq _step
        dec ts_pose
        bne _rts
        jmp tasha_draw
_step   dec ts_step
        bne _rts
        lda #TS_PACE
        sta ts_step
        lda ts_x
        ldx ts_dir
        bne _left
        cmp ts_max
        bcs _turn
        inc ts_x
        jmp _set
_left   cmp ts_min
        beq _turn
        bcc _turn
        dec ts_x
_set    lda ts_anim
        eor #1
        sta ts_anim
        jmp tasha_draw
_turn   lda ts_dir
        eor #1
        sta ts_dir
        jmp tasha_draw
_rts    rts

; Out: carry set if she can see Thanos.
tasha_sees
        lda ts_on
        beq _no
        lda ts_y                    ; on her storey, up to a few steps up its stairs
        sec
        sbc pl_y
        cmp #5
        bcs _no
        lda pl_x
        sec
        sbc ts_x                    ; how far to her right he is, signed
        clc
        adc #2
        cmp #5
        bcc _yes                    ; right next to her
        asl a                       ; carry: he's to her left
        lda #0
        rol a                       ; 1 left, 0 right: her way of putting it
        cmp ts_dir
        beq _yes
_no     clc
        rts
_yes    sec
        rts

; A trap is going off (vig_start). In: A = its type. Works out what will be said about it
; afterwards. Preserves hz.
work_noticed
        cmp #HZ_SHARE               ; a free gift: one ice cream
        beq _gift
        cmp #HZ_EVIDENCE            ; picking things up isn't work
        bcs _rts
        lda siesta
        bne _woke
        jsr tasha_sees
        bcc _rts
        lda alibi
        beq _caught
        dec alibi
        jsr hud_draw_alibi
        lda #0
        sta vig_cost
        lda alibi_line              ; two ways of putting it, in turn
        eor #1
        sta alibi_line
        beq +
        lda #STR_ALIBI1
        bne _after
+       lda #STR_ALIBI2
        bne _after
_caught ldx caught_line
        txa
        clc
        adc #1
        cmp #CAUGHT_COUNT
        bcc +
        lda #0
+       sta caught_line
        lda caught_lines,x
        jmp _cost
_gift   lda #0
        sta vig_cost
        lda #STR_SHARE_GIFT
        bne _after
_woke   jsr siesta_over
        lda #STR_SIESTA_WOKE
_cost   ldx #CAUGHT_COST
        stx vig_cost
_after  sta vig_after
_rts    rts

; The trap is over (vig_update): whatever there is to say about it.
work_outcome
        lda vig_after
        cmp #NO_AFTER
        beq _rts
        ldx #NO_AFTER
        stx vig_after
        jsr caption_show
        lda vig_cost
        beq _rts
        jsr energy_lose
        lda #<sfx_scold
        ldx #>sfx_scold
        jsr sfx_play
        lda #RED
        jsr set_border
        lda #CAUGHT_BORDER
        sta border_timer
        lda ts_on
        beq _rts
        lda #TS_ANGRY
        sta ts_pose
        jmp tasha_draw
_rts    rts
