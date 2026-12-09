; ---------------------------------------------------------------- building
; A building is a set of rooms joined at their edges. Each room has one "signed off"
; bit in bld_marked. Signing off a room that still holds an armed hazard is a Miss: it
; costs more energy than any trap and goes on the tally, but the room still counts as
; signed off. The exit opens once every room has been signed off, Misses included.
;
; Building data (generated from assets/buildings/*.txt by tools/c64gfx.py):
;   .byte room count, start room, start x, start row
;   .byte clock seconds (BCD hi, lo), seconds per dial step, Misses still graded "good"
;   .byte STR_* facade sign, four STR_* for the intro (Don Mustachio twice, Tasha,
;         Thanos), wall colour
;   .word the outdoor scene's room
;   .byte BF_* flags, Lakis's calls, TUNE_* its theme
;   .byte n, then n times: HZ_* type, STR_* (its own captions for those traps)
;   per room: .word room data, .byte exit left, right, up, down (room index or NO_EXIT)

BF_ROLLS        = 1             ; a ship (roll.asm)
BF_CONGA        = 2             ; there's a conga line (conga.asm)
BF_CURSE        = 4             ; it's cursed (curse.asm)
BF_SKIS         = 8             ; Mrs Eternia skis (conga.asm), and noise starts avalanches (roll.asm)
BF_CORK         = 16            ; the volcano: the cork's the way out (finale.asm), and it quakes (roll.asm)

MISS_COST       = 4             ; two hats; traps cost no energy, only time
MISS_TALLY_MAX  = $99           ; BCD
MISS_BORDER_FRAMES = 12

NO_EXIT         = $ff
EXIT_LEFT       = 0
EXIT_RIGHT      = 1
EXIT_UP         = 2
EXIT_DOWN       = 3
ROOM_REC_SIZE   = 6

; In: ptr = building. Sets it up from scratch (every hazard armed again, clock full)
; and places Thanos. Draws nothing: the outdoor intro comes first.
building_start
        ldy #0
        lda (ptr),y
        sta bld_rooms
        jsr bin_to_bcd
        sta rooms_bcd
        iny
        lda (ptr),y
        sta bld_start
        iny
        lda (ptr),y
        sta pl_x
        iny
        lda (ptr),y
        sta pl_y
        iny
        lda (ptr),y
        sta clock_hi
        iny
        lda (ptr),y
        sta clock_lo
        iny
        lda (ptr),y
        sta dial_step
        sta dial_ctr
        iny
        lda (ptr),y
        jsr bin_to_bcd
        sta miss_ok
        iny
        lda (ptr),y
        sta bld_sign
        iny
        tya
        clc
        adc ptr
        sta bld_lines
        lda ptr+1
        adc #0
        sta bld_lines+1
        iny
        iny
        iny
        iny
        lda (ptr),y
        sta wall_colour
        iny
        lda (ptr),y
        sta bld_outdoor
        iny
        lda (ptr),y
        sta bld_outdoor+1
        iny
        lda (ptr),y
        sta bld_flags
        iny
        lda (ptr),y                 ; Lakis's calls: how many; phone_schedule picks when
        tax
        iny
        lda (ptr),y
        sta bld_tune
        iny
        tya                         ; its own captions, then the rooms
        clc
        adc ptr
        sta bld_caps
        lda ptr+1
        adc #0
        sta bld_caps+1
        lda (ptr),y
        asl a
        sec                         ; (and the count)
        adc bld_caps
        sta bld_room_list
        lda bld_caps+1
        adc #0
        sta bld_room_list+1
        jsr phone_schedule
        lda #FRAMES_PER_SECOND
        sta clock_frames
        lda #0
        sta dial_index
        sta call_next
        sta bld_elapsed
        sta bld_elapsed+1
        sta miss_tally
        sta bld_signed
        sta signed_bcd
        jsr hazards_reset_all
        lda #0
        sta bld_marked
        sta bld_marked+1
        sta bld_marked+2
        sta bld_marked+3
        rts

; In: A = room index. Out: ptr2 = its record in the room list.
room_record
        sta tmp
        asl a                       ; *6
        adc tmp
        asl a
        adc bld_room_list
        sta ptr2
        lda bld_room_list+1
        adc #0
        sta ptr2+1
        rts

; In: A = room index. Loads and draws it (HUD rows included) and its exits.
room_enter
        sta cur_room
        jsr room_record
        ldy #0
        lda (ptr2),y
        sta ptr
        iny
        lda (ptr2),y
        sta ptr+1
        ldx #0
-       iny
        lda (ptr2),y
        sta cur_exits,x
        inx
        cpx #4
        bne -
        jsr room_load
        jmp room_draw

; In: ptr = room data. Out: ptr at its hazard list (past its length).
skip_tiles
        inc ptr
        bne +
        inc ptr+1
+       rts

; Arm every hazard in every room of the building.
hazards_reset_all
        lda #0
        sta cnt
_room   lda cnt
        cmp bld_rooms
        beq _rts
        jsr room_record
        ldy #0
        lda (ptr2),y
        sta ptr
        iny
        lda (ptr2),y
        sta ptr+1
        jsr skip_tiles
        ldy #0
        lda (ptr),y
        beq _next
        tax
        ldy #HZ_STATE+1
-       lda #HZ_ARMED
        sta (ptr),y
        iny
        iny
        iny
        iny
        dex
        bne -
_next   inc cnt
        bne _room
_rts    rts

; Walk/climb off the edge into a neighbouring room. pl_x/pl_y must already hold the
; position in the new room. In: A = room index. The screen is off while it redraws.
room_change
        pha
        jsr palette_black
        lda #0                      ; every sprite off: whoever is in the new room is
        sta spr_ena                 ; placed again below (the crowd outside is not)
        pla
        jsr room_enter
        jsr caption_reset
        jsr hud_draw_room_status
        jsr hud_draw_numbers
        jsr nephew_init
        jsr worker_init
        jsr tasha_init
        jsr conga_init
        lda #0                      ; a hint window went with the old room
        sta hint_row
        sta sense_on                ; and the "?"
        ldx #SP_SENSE
        jsr spr_hide
        lda pl_x
        sta old_xy
        lda pl_y
        sta old_xy+1
        jsr player_draw
        jmp palette_normal

; In: A = room index. Out: ptr3 = its byte in bld_marked, A = its bit. Preserves X.
room_bit
        pha
        lsr a
        lsr a
        lsr a
        clc
        adc #<bld_marked
        sta ptr3
        lda #>bld_marked
        adc #0
        sta ptr3+1
        pla
        and #7
        tay
        lda bit_of,y
        ldy #0
        rts

bit_of  .byte 1, 2, 4, 8, 16, 32, 64, 128

; Out: Z set if the current room is not signed off yet.
room_is_marked
        lda cur_room
        jsr room_bit
        and (ptr3),y
        rts

; Out: Z clear (A non-zero) if any trap in the current room is still armed (things to
; pick up don't count).
room_any_armed
        lda room_hazards
        sta ptr
        lda room_hazards+1
        sta ptr+1
        ldy #0
        lda (ptr),y
        beq _rts
        tax
        ldy #1+HZ_TYPE
_loop   lda (ptr),y
        cmp #HZ_EVIDENCE
        bcs _next
        iny
        lda (ptr),y
        dey
        cmp #HZ_ARMED
        beq _armed
_next   iny
        iny
        iny
        iny
        dex
        bne _loop
        lda #0
_rts    rts
_armed  lda #1
        rts

; Mark-safe key: sign off the current room. A room's outcome is decided the first
; time it is signed off; later presses only say so.
try_mark
        lda cur_room
        jsr room_bit
        sta tmp
        and (ptr3),y
        beq _new
        lda #<sfx_already
        ldx #>sfx_already
        jsr sfx_play
        lda #STR_MARK_ALREADY
        jmp caption_show
_new    lda (ptr3),y
        ora tmp
        sta (ptr3),y
        sta hint_marked             ; (non-zero) he knows about M now
        inc bld_signed
        sed
        lda signed_bcd
        clc
        adc #1
        sta signed_bcd
        cld
        jsr hud_draw_room_status
        jsr hud_draw_rooms
        jsr room_any_armed
        bne _miss
        lda #<SCORE_SIGNOFF
        ldx #>SCORE_SIGNOFF
        jsr score_add
        lda #<sfx_safe
        ldx #>sfx_safe
        jsr sfx_play
        lda bld_flags               ; the last postcard, at the volcano: just one more thing
        and #BF_CORK
        beq +
        jsr all_signed
        bne +
        lda #STR_CORK_NOW
        jmp caption_show
+       lda #STR_MARK_SAFE
        jmp caption_show
_miss   inc total_misses
        lda #<sfx_miss
        ldx #>sfx_miss
        jsr sfx_play
        lda miss_tally
        cmp #MISS_TALLY_MAX
        beq _capped
        sed
        clc
        adc #1
        sta miss_tally
        cld
        jsr hud_draw_misses
_capped lda #<SCORE_MISS
        ldx #>SCORE_MISS
        jsr score_sub
        lda #MISS_COST
        jsr energy_lose
        lda #ORANGE
        jsr set_border
        lda #MISS_BORDER_FRAMES
        sta border_timer
        lda #STR_MARK_MISS
        jmp caption_show

; Out: carry set if Thanos is standing in front of the exit door.
at_exit
        lda pl_x
        sta col
        ldx pl_y
        inx                         ; feet row
        stx row
        jsr cell_ptrs
        lda (mapp),y
        and #$7f
        cmp #TILE_EXIT_B
        beq _yes
        iny
        lda (mapp),y
        and #$7f
        cmp #TILE_EXIT_B
        beq _yes
        clc
        rts
_yes    sec
        rts

; Out: Z set if every room has been signed off.
all_signed
        lda bld_signed
        cmp bld_rooms
        rts

; Up at the exit door: leave if every room is signed off.
try_exit
        jsr all_signed
        beq _open
        lda #STR_EXIT_LOCKED
        jmp try_exit_not_yet
_open   lda #<sfx_exit
        ldx #>sfx_exit
        jsr sfx_play
        lda #PS_DONE
        sta pl_state
        lda #STR_EXIT_DONE
        jmp caption_show

; In: A = STR_*: not yet (the exit, or the cork).
try_exit_not_yet
        pha
        lda #<sfx_locked
        ldx #>sfx_locked
        jsr sfx_play
        pla
        jmp caption_show
