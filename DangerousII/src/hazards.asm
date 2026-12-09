; ---------------------------------------------------------------- hazards
; Room hazard list: count, then per hazard 4 bytes: x, row, type, state.
; Triggering an armed hazard is the only way to disarm it: it always plays the type's
; vignette. It costs time (the clock runs on while he is being wrecked), not energy:
; energy is for Misses.
; On the C64 a hazard is drawn as a character of its own (CH_HAZARD + its place in the
; list): the overlay laid over the tile under it, made when the cell is drawn.

TRAP_COST       = 0

; Type ids follow HAZARD_TYPES in tools/c64gfx.py.
HZ_ELECTRIC     = 0
HZ_BITE         = 1
HZ_DROWN        = 2
HZ_HEAD         = 3
HZ_CUT          = 4
HZ_IMPALE       = 5
HZ_SQUASH       = 6
HZ_FIRE         = 7
HZ_ICE          = 8
HZ_POISON       = 9
HZ_SUCK         = 10
HZ_CATAPULT     = 11
HZ_EVIDENCE     = 12            ; not a trap: the owner's papers. Never counts as live.
HZ_ALIBI        = 13            ; nor is this: an ice cream, for Tasha's benefit (tasha.asm)
HZ_SHARE        = 14            ; nor this, though it looks it: a timeshare presentation
HZ_OLD          = 15            ; from here on nor are these: the Pharaoh's, passed by Thanos
                                ; himself in 1374 BC. But reading that is cursed (curse.asm)
HZ_CORK         = 18            ; and the last stop's way out (finale.asm)
HZ_TYPE_COUNT   = 19            ; (from HZ_EVIDENCE on: things to pick up)

HZ_ARMED        = 0
HZ_DISARMED     = 1

HZ_X            = 0
HZ_ROW          = 1
HZ_TYPE         = 2
HZ_STATE        = 3
HZ_SIZE         = 4

; Reach: Thanos can set off a hazard within one column of his body and anywhere
; from 4 rows above his head down to his feet, i.e. the whole storey he is on.
REACH_LEFT      = 1
REACH_W         = 4
REACH_UP        = 4
REACH_H         = 6

; per type: the vignette script, the STR_* caption, the energy it costs; the overlay is
; type*2 (armed tell), +1 disarmed (hazards.png: the free gift's, the Pharaoh's and the
; cork's come after the ice cream's, so the rule holds for them too)
hz_vig_lo       .byte <vig_electric, <vig_bite, <vig_drown, <vig_head, <vig_cut, <vig_impale
                .byte <vig_squash, <vig_fire, <vig_ice, <vig_poison, <vig_suck, <vig_catapult
                .byte <vig_evidence, <vig_evidence, <vig_share, <vig_old, <vig_old, <vig_old
                .byte <vig_cork
hz_vig_hi       .byte >vig_electric, >vig_bite, >vig_drown, >vig_head, >vig_cut, >vig_impale
                .byte >vig_squash, >vig_fire, >vig_ice, >vig_poison, >vig_suck, >vig_catapult
                .byte >vig_evidence, >vig_evidence, >vig_share, >vig_old, >vig_old, >vig_old
                .byte >vig_cork
hz_cap_tab      .byte STR_CAP_ZAP, STR_CAP_BITE, STR_CAP_DROWN, STR_CAP_HEAD, STR_CAP_CUT
                .byte STR_CAP_IMPALE, STR_CAP_SQUASH, STR_CAP_FIRE, STR_CAP_ICE, STR_CAP_POISON
                .byte STR_CAP_SUCK, STR_CAP_CATAPULT, STR_CAP_EVIDENCE, STR_CAP_ALIBI
                .byte STR_CAP_SHARE, STR_CAP_SPIKES, STR_CAP_BOULDER, STR_CAP_BLADE, STR_CAP_CORK
hz_cost         .byte TRAP_COST, TRAP_COST, TRAP_COST, TRAP_COST, TRAP_COST, TRAP_COST
                .byte TRAP_COST, TRAP_COST, TRAP_COST, TRAP_COST, TRAP_COST, TRAP_COST, 0
                .byte 0, 0, 0, 0, 0, 0
hz_cost_end
        .cerror hz_cost_end-hz_cost != HZ_TYPE_COUNT, "one entry per HZ_* type"

; Find the hazard at row, col. Out: carry set, hz = its entry and X = its place in the
; list if found. Preserves row, col.
hazard_find
        lda room_hazards
        sta hz
        lda room_hazards+1
        sta hz+1
        ldy #0
        lda (hz),y
        beq _none
        sta hf_cnt
        inc hz
        bne +
        inc hz+1
+       ldx #0
_loop   ldy #HZ_X
        lda (hz),y
        cmp col
        bne _next
        iny
        lda (hz),y
        cmp row
        bne _next
        sec
        rts
_next   lda hz
        clc
        adc #HZ_SIZE
        sta hz
        bcc +
        inc hz+1
+       inx
        cpx hf_cnt
        bne _loop
_none   clc
        rts

; Draw hazard hz (X = its place in the list) on its cell, row, col: its overlay (the
; armed tell or the disarmed look) over the tile under it, as a character of its own.
; Preserves row, col.
draw_hazard
        txa
        clc
        adc #CH_HAZARD
        sta tmp                     ; the character
        asl a                       ; ptr2 = its 8 bytes in the character set
        asl a
        asl a
        sta ptr2
        lda tmp
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        ora #>CHARSET
        sta ptr2+1
        ldy #HZ_TYPE
        lda (hz),y
        asl a
        iny
        ora (hz),y                  ; + state: the overlay
        sta tmp2
        asl a                       ; ptr3 = its 16 bytes (data, mask)
        asl a
        asl a
        asl a
        sta ptr3
        lda tmp2
        lsr a
        lsr a
        lsr a
        lsr a
        sta ptr3+1
        lda ptr3
        clc
        adc #<hazard_gfx
        sta ptr3
        lda ptr3+1
        adc #>hazard_gfx
        sta ptr3+1
        jsr cell_ptrs
        lda (mapp),y
        and #$7f
        sta tmp3                    ; the tile under it
        asl a                       ; ptr = the tile's 8 bytes
        asl a
        asl a
        sta ptr
        lda tmp3
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        ora #>CHARSET
        sta ptr+1
        ldy #7
-       lda (ptr),y
        sty tmp4
        pha
        tya
        ora #8
        tay
        pla
        and (ptr3),y                ; the mask: where the tile shows
        ldy tmp4
        ora (ptr3),y
        sta (ptr2),y
        dey
        bpl -
        jsr cell_ptrs
        lda tmp
        sta (scr),y
        ldx tmp2
        lda hazard_colours,x        ; the overlay's own colour, or the tile's
        bne +
        ldx tmp3
        lda tile_colours,x
+       sta (clr),y
        rts

; A building may have its own words for a trap (building file: caption <type> <STRING>).
; In: A = the type's usual caption, hz = the hazard. Out: A = the one to show.
hz_caption
        sta tmp
        ldy #HZ_TYPE
        lda (hz),y
        sta tmp2
        lda bld_caps
        sta ptr
        lda bld_caps+1
        sta ptr+1
        ldy #0
        lda (ptr),y
        beq _usual
        tax
-       iny
        lda (ptr),y
        iny
        cmp tmp2
        beq _own
        dex
        bne -
_usual  lda tmp
        rts
_own    lda (ptr),y
        rts

; Fire pressed: set off the first armed hazard within reach.
; Out: carry set if a vignette started (or the cork said not yet).
try_trigger
        jsr hazard_in_reach
        bcc _rts
        ldy #HZ_TYPE
        lda (hz),y
        cmp #HZ_CORK                ; that one last of all
        bne _go
        jsr all_signed
        beq _go
        lda #STR_CORK_LATER
        jsr try_exit_not_yet
        sec
        rts
_go     jsr vig_start
        sec
_rts    rts

; Out: carry set and hz = the first armed hazard within Thanos's reach (hints.asm too).
hazard_in_reach
        lda room_hazards
        sta hz
        lda room_hazards+1
        sta hz+1
        ldy #0
        lda (hz),y
        beq _none
        tax
        inc hz
        bne _loop
        inc hz+1
_loop   ldy #HZ_STATE
        lda (hz),y
        cmp #HZ_ARMED
        bne _next
        lda pl_x
        sec
        sbc #REACH_LEFT
        sta tmp
        ldy #HZ_X
        lda (hz),y
        sec
        sbc tmp
        cmp #REACH_W
        bcs _next
        lda pl_y
        sec
        sbc #REACH_UP
        sta tmp
        ldy #HZ_ROW
        lda (hz),y
        sec
        sbc tmp
        cmp #REACH_H
        bcs _next
        sec                         ; found
        rts
_next   lda hz
        clc
        adc #HZ_SIZE
        sta hz
        bcc +
        inc hz+1
+       dex
        bne _loop
_none   clc
        rts
