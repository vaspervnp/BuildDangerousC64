; ---------------------------------------------------------------- campaign
; Title screen -> stops in order -> an ending.
;   win or soft fail : on to the next stop (energy carries over, plus ENERGY_REFILL)
;   fail             : game over, sent home
;   win the last one : the finale (finale.asm), then Monday morning
;   soft fail on the last one: game over, like any fail
; GS_TITLE: the title (Fire starts, L switches language). GS_END: game over or the
; ending (Fire back to the title).

GS_TITLE        = 4
GS_END          = 5

ENERGY_REFILL   = 6             ; 3 hats between buildings

; .byte building count, then .word building per building
campaign_main
        .byte 6
        .word bld_airport, bld_ship, bld_hotel, bld_tomb, bld_ski, bld_volcano
; for the tests (pokew boot_campaign ...)
campaign_gallery
        .byte 1
        .word bld_gallery
campaign_single                 ; one building, poked in by generated route tests
        .byte 1
        .word bld_airport

; ---------------------------------------------------------------- title
title_show
        lda #TUNE_TITLE
        jsr music_start
title_draw                      ; (L redraws it in the other language)
        lda #GS_TITLE
        sta game_state
        lda #LIGHT_BLUE
        sta wall_colour
        jsr palette_black
        jsr screen_clear
        lda #<title_logo        ; RELAX in deckchair canvas by the sea, DANGEROUS in stripes
        sta ptr
        lda #>title_logo
        sta ptr+1
        jsr draw_tilemap
        lda #6                  ; on the water: Thanos, and Thanos mid-electrocution
        sta row
        lda #1
        sta col
        lda #AF_THANOS_R
        ldx #0
        jsr spr_place
        lda #37
        sta col
        lda #AF_VIGNETTE+VF_ZAP_B
        ldx #1
        jsr spr_place
        ldx #0
-       lda title_lines,x
        sta row
        lda title_lines+1,x
        sta pen
        lda title_lines+2,x
        stx cnt
        jsr print_text_centered
        ldx cnt
        inx
        inx
        inx
        cpx #title_lines_end-title_lines
        bne -
        lda #22
        sta row
        jsr hiscore_line
        jmp palette_normal

title_lines             ; row, pen, STR_*
        .byte 15, PEN3, STR_TITLE_TAG
        .byte 16, PEN2, STR_TITLE_START
        .byte 17, PEN1, STR_TITLE_LANG
        .byte 19, PEN3, STR_TITLE_KEYS1
        .byte 20, PEN3, STR_TITLE_KEYS2
        .byte 21, PEN3, STR_TITLE_KEYS3
        .byte 24, PEN1, STR_TITLE_CREDIT
title_lines_end

title_update
        lda keys_new
        and #KEY_LANG
        beq _start
        lda lang
        eor #1
        sta lang
        jmp title_draw
_start  lda keys_new
        and #KEY_FIRE
        bne campaign_start
        rts

; ---------------------------------------------------------------- the campaign
campaign_start
        lda boot_campaign
        sta camp_ptr
        lda boot_campaign+1
        sta camp_ptr+1
        lda #0
        sta camp_index
        sta evidence
        sta fin_step
        sta total_misses
        sta call_count          ; Lakis's calls start from the first script
        sta lakis_hurt
        sta hint_alibi
        sta caught_line
        sta alibi_line
        sta rant_index
        sta selfie_index
        sta hint_count          ; the first-trap hints again
        sta hint_marked         ; and the sign-off one
        sta hint_ptr
        sta hint_ptr+1
        sta score
        sta score+1
        sta score+2
        lda #ENERGY_MAX
        sta energy
        ; fall through

; Start the campaign's current building (camp_index).
campaign_building
        lda camp_index
        asl a
        tay
        iny
        lda camp_ptr
        sta ptr
        lda camp_ptr+1
        sta ptr+1
        lda (ptr),y
        sta bld_ptr
        iny
        lda (ptr),y
        sta bld_ptr+1
        jmp building_new

; Results panel, Fire: on to the next building, or an ending.
outcome_update
        lda keys_new
        and #KEY_FIRE
        bne +
        rts
+       lda outcome
        cmp #OUT_RIBBON
        bcs gameover_show       ; the ribbon was cut, or he ran out of energy
        inc camp_index
        lda camp_ptr
        sta ptr
        lda camp_ptr+1
        sta ptr+1
        ldy #0
        lda camp_index
        cmp (ptr),y
        bcs _last
        lda energy
        clc
        adc #ENERGY_REFILL
        cmp #ENERGY_MAX+1
        bcc +
        lda #ENERGY_MAX
+       sta energy
        jmp campaign_building
_last   lda outcome
        cmp #OUT_WIN
        beq ending_show
        ; a soft fail on the last building ends like a fail

; ---------------------------------------------------------------- endings
gameover_show
        jsr end_screen
        lda #TUNE_GAMEOVER
        sta snd_want
        lda #3
        sta row
        lda #PEN1
        sta pen
        lda #STR_OVER_BIG
        jsr big_text
        lda #2                  ; the stamp's frame
        sta row
        jsr brick_row
        lda #6
        sta row
        jsr brick_row
        lda #8
        sta row
        lda #19
        sta col
        lda #AF_UPSIDE_DOWN
        ldx #SP_THANOS
        jsr spr_place
        lda outcome             ; the tourists went in, or Tasha went out
        cmp #OUT_NOENERGY
        lda #STR_OVER_TIME1
        ldx #STR_OVER_TIME2
        bcc +
        lda #STR_OVER_HATS1
        ldx #STR_OVER_HATS2
+       stx tmp4
        ldx #12
        stx row
        jsr end_line
        lda #14
        sta row
        lda tmp4
        jsr end_line
        jmp end_screen_done

; After the credits, if there were any: Monday morning, at the office.
ending_show
        jsr end_screen
        jsr palette_normal
        lda #TEXT_PAGE2
        sta str_page
        lda #<sfx_ring
        ldx #>sfx_ring
        jsr sfx_play
        lda #1                  ; Lakis's face, with whatever he has earned (phone.asm)
        sta call_row
        lda #0
        sta call_mouth
        jsr draw_face
        lda #2
        sta row
        lda #PEN1
        sta pen
        lda #STR2_END_BIG
        jsr big_text
        lda #7
        sta row
        lda #STR2_END1
        jsr end_slow
        lda #9
        sta row
        lda #STR2_END2
        jsr end_slow
        lda #11
        sta row
        lda #STR2_END3
        jsr end_slow
        lda #TUNE_TITLE
        jsr music_start
        lda #14
        sta row
        lda #PEN1
        sta pen
        lda #STR2_END4
        jsr print_text_centered
        lda #0
        sta str_page
        jmp end_screen_done

; end_line, and time to take it in.
end_slow
        jsr end_line
        lda #90
        sta cnt
-       jsr wait_vbl
        jsr sound_update
        dec cnt
        bne -
        rts

; Final score, hi-score, "press fire".
end_screen_done
        lda #18
        sta row
        lda #STR_LBL_FINAL
        jsr panel_label
        lda #PANEL_VALUE_COL-2
        sta col
        lda #<score
        ldx #>score
        ldy #3
        jsr bcd_at
        jsr print_bcd_zeros
        lda #20
        sta row
        jsr hiscore_line
        lda #23
        sta row
        lda #PEN2
        sta pen
        lda #STR_PRESS_FIRE
        jsr print_text_centered
        jmp palette_normal

; Blank screen for an ending; records the hi-score first.
end_screen
        lda #GS_END
        sta game_state
        jsr hiscore_update
        jsr caption_reset
        jsr palette_black
        jmp screen_clear

end_update
        lda keys_new
        and #KEY_FIRE
        bne +
        rts
+       lda #0                  ; (Lakis's face, Monday morning, had the sprites behind)
        sta VIC_SPR_PRIO
        jmp title_show

; In: A = STR_*, row. White, centred.
end_line
        ldx #PEN3
        stx pen
        jmp print_text_centered

; In: A = STR_*, row = top row, pen.
big_text
        jsr get_string
        jmp print_big_centered

; In: row. "HI-SCORE 000000" under the panel label column.
hiscore_line
        lda #STR_LBL_HISCORE
        jsr panel_label
        lda #PANEL_VALUE_COL-2
        sta col
        lda #<hi_score
        ldx #>hi_score
        ldy #3
        jsr bcd_at
        jmp print_bcd_zeros

hiscore_update
        ldx #0
-       lda hi_score,x
        cmp score,x
        bcc _new                ; hi < score at the first differing byte
        bne _rts                ; hi > score
        inx
        cpx #3
        bne -
_rts    rts
_new    ldx #2
-       lda score,x
        sta hi_score,x
        dex
        bpl -
        rts
