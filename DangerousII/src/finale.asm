; ---------------------------------------------------------------- the finale
; The last stop has no door: the way out is the champagne cork in the crater (HZ_CORK). Sat on
; and set off, once every postcard has gone, it takes him round the world: past all six stops,
; backwards, in time for his own wedding. Then the twist, and how it ends for Don Mustachio:
; with the policies found (evidence), or not. Not one Miss on the whole trip, and Thanos dances.
;
; It is a chain of outdoor scenes (scene.asm), all GS_OUTRO, counted by fin_step: 1 to FIN_TOUR
; the tour, then FIN_VOWS, FIN_AFTER, FIN_DANCE. Fire hurries them along instead of skipping
; them. Their words are the second page of strings.txt (str_page).

FIN_TOUR        = 6                 ; campaign_main's stops
FIN_VOWS        = 7
FIN_AFTER       = 8
FIN_DANCE       = 9

AF_RIDE         = AF_VIGNETTE+VF_RIDE
AF_BARE         = AF_PEOPLE+24      ; Don Mustachio, as he was before: idle, talking
AF_MOUSTACHE    = AF_PEOPLE+26      ; his moustache, on the wing
AF_SINGED       = AF_VIGNETTE+VF_FIRE_C

GROOM_X         = 18
BRIDE_X         = 15
FIN_READ        = 75                ; frames to read a line, once it's typed

; What's said about each stop as he goes by: the last one first
fin_lines
        .byte STR2_FLY6, STR2_FLY5, STR2_FLY4, STR2_FLY3, STR2_FLY2, STR2_FLY1

fin_fly
        .byte SC_SAY, NOBODY, SAY_LINE, 15
        .byte SC_SFX, 0
        .word sfx_fly
        .byte SC_SHOW, ACT_THANOS, 38, 12, AF_RIDE
        .byte SC_WALK, ACT_THANOS, 0, 2
        .byte SC_HIDE, ACT_THANOS
        .byte SC_WAIT, 10
        .byte SC_END

vows_script
        .byte SC_SHOW, ACT_CROWD, 1, STREET_Y, AF_ETERNIA
        .byte SC_SHOW, ACT_TASHA, BRIDE_X, STREET_Y, AF_TASHA_R
        .byte SC_WAIT, 40
        .byte SC_SAY, ACT_OWNER, STR2_VOW1, FIN_READ
        .byte SC_SFX, 0
        .word sfx_fly
        .byte SC_SHOW, ACT_THANOS, GROOM_X, 8, AF_RIDE
        .byte SC_WAIT, 5
        .byte SC_SHOW, ACT_THANOS, GROOM_X, 12, AF_RIDE
        .byte SC_WAIT, 5
        .byte SC_SHOW, ACT_THANOS, GROOM_X, 16, AF_RIDE
        .byte SC_WAIT, 5
        .byte SC_SHOW, ACT_THANOS, GROOM_X, STREET_Y, AF_SINGED
        .byte SC_SFX, 0
        .word sfx_thud
        .byte SC_WAIT, 60
        .byte SC_SAY, ACT_TASHA, STR2_VOW2, FIN_READ
        .byte SC_SAY, NOBODY, STR2_VOW3, FIN_READ
        .byte SC_SAY, ACT_TASHA, STR2_VOW4, FIN_READ
        .byte SC_SAY, NOBODY, STR2_VOW5, FIN_READ
        .byte SC_FRAME, ACT_THANOS, AF_THANOS_L
        .byte SC_SAY, ACT_OWNER, STR2_VOW6, FIN_READ
        .byte SC_SAY, NOBODY, STR2_VOW7, FIN_READ
        .byte SC_SFX, 1
        .word sfx_crowd
        .byte SC_CHEER, 8
        .byte SC_SAY, ACT_TASHA, STR2_TWIST1, FIN_READ
        .byte SC_SAY, ACT_TASHA, STR2_TWIST2, FIN_READ
        .byte SC_SAY, NOBODY, STR2_TWIST3, FIN_READ
        .byte SC_SAY, ACT_TASHA, STR2_TWIST4, FIN_READ
        .byte SC_SAY, ACT_TASHA, STR2_TWIST5, FIN_READ
        .byte SC_SAY, ACT_TASHA, STR2_TWIST6, FIN_READ
        .byte SC_SAY, ACT_TASHA, STR2_TWIST7, FIN_READ
        .byte SC_SAY, NOBODY, STR2_TWIST8, FIN_READ
        .byte SC_SAY, ACT_TASHA, STR2_TWIST9, FIN_READ
        .byte SC_SAY, ACT_TASHA, STR2_TWIST10, FIN_READ
        .byte SC_SAY, ACT_TASHA, STR2_TWIST11, FIN_READ
        .byte SC_CALL
        .word music_stop
        .byte SC_CALL
        .word face_show
        .byte SC_WAIT, 120
        .byte SC_CALL
        .word face_smile
        .byte SC_SFX, 0
        .word sfx_safe
        .byte SC_WAIT, 150
        .byte SC_END

; The policies were found: the wind gets up.
fin_caught
        .byte SC_SHOW, ACT_CROWD, 1, STREET_Y, AF_ETERNIA
        .byte SC_SHOW, ACT_TASHA, BRIDE_X, STREET_Y, AF_TASHA_R
        .byte SC_SHOW, ACT_THANOS, GROOM_X, STREET_Y, AF_THANOS_R
        .byte SC_WAIT, 30
        .byte SC_SAY, NOBODY, STR2_CAUGHT1, FIN_READ
        .byte SC_SAY, ACT_OWNER, STR2_CAUGHT2, FIN_READ
        .byte SC_SFX, 1
        .word sfx_fire
        .byte SC_SAY, NOBODY, STR2_CAUGHT3, 30
        .byte SC_FRAME, ACT_OWNER, AF_BARE
        .byte SC_SHOW, ACT_EXTRA, 25, STREET_Y-3, AF_MOUSTACHE
        .byte SC_WALK, ACT_EXTRA, 38, 5
        .byte SC_HIDE, ACT_EXTRA
        .byte SC_SFX, 1
        .word sfx_crowd
        .byte SC_SAY, NOBODY, STR2_CAUGHT4, FIN_READ
        .byte SC_SAY, NOBODY, STR2_CAUGHT5, FIN_READ
        .byte SC_SFX, 1
        .word sfx_skis
        .byte SC_WALK, ACT_CROWD, 22, 2+WALK_GLIDE
        .byte SC_SFX, 0
        .word sfx_bonk
        .byte SC_HIDE, ACT_OWNER
        .byte SC_WALK, ACT_CROWD, 38, 2+WALK_GLIDE
        .byte SC_HIDE, ACT_CROWD
        .byte SC_SAY, NOBODY, STR2_CAUGHT6, FIN_READ
        .byte SC_TUNE, TUNE_FANFARE
        .byte SC_CHEER, 10
        .byte SC_WAIT, 40
        .byte SC_END

; They weren't: he gets away with it.
fin_away
        .byte SC_SHOW, ACT_CROWD, 1, STREET_Y, AF_ETERNIA
        .byte SC_SHOW, ACT_TASHA, BRIDE_X, STREET_Y, AF_TASHA_R
        .byte SC_SHOW, ACT_THANOS, GROOM_X, STREET_Y, AF_THANOS_R
        .byte SC_WAIT, 30
        .byte SC_SAY, NOBODY, STR2_AWAY1, FIN_READ
        .byte SC_TUNE, TUNE_FANFARE
        .byte SC_CHEER, 6
        .byte SC_SAY, ACT_OWNER, STR2_AWAY2, FIN_READ
        .byte SC_WALK, ACT_OWNER, 38, 3
        .byte SC_HIDE, ACT_OWNER
        .byte SC_SAY, NOBODY, STR2_AWAY3, FIN_READ
        .byte SC_SAY, NOBODY, STR2_AWAY4, FIN_READ
        .byte SC_END

dance_script
        .byte SC_HIDE, ACT_OWNER
        .byte SC_SHOW, ACT_TASHA, BRIDE_X, STREET_Y, AF_TASHA_R
        .byte SC_SHOW, ACT_THANOS, GROOM_X, STREET_Y, AF_THANOS_L
        .byte SC_SAY, NOBODY, STR2_DANCE1, 20
        .byte SC_TUNE, TUNE_FANFARE
        .rept 6
        .byte SC_FRAME, ACT_THANOS, AF_THANOS_R
        .byte SC_WAIT, 16
        .byte SC_FRAME, ACT_THANOS, AF_THANOS_L
        .byte SC_WAIT, 16
        .endrept
        .byte SC_SAY, NOBODY, STR2_DANCE2, FIN_READ
        .byte SC_SFX, 1
        .word sfx_crowd
        .byte SC_CHEER, 8
        .byte SC_END

; From outro_start, and from scene_finish as each scene of it ends.
finale_start
        lda #0
        sta fin_step
        lda #TUNE_VOLCANO           ; from the beginning
        jsr music_restart
finale_next
        inc fin_step
        lda fin_step
        cmp #FIN_VOWS
        bcc _tour
        bne +
        lda #<vows_script
        ldx #>vows_script
        ldy #TUNE_WEDDING
        bne _tune
+       cmp #FIN_DANCE
        beq _dance
        bcs _done
        ldy #TUNE_TITLE
        lda evidence
        beq +
        lda #<fin_caught
        ldx #>fin_caught
        bne _tune
+       lda #<fin_away
        ldx #>fin_away
_tune   pha
        txa
        pha
        tya
        jsr music_start
        pla
        tax
        pla
        jmp _play
_dance  lda total_misses
        bne _done
        lda #<dance_script
        ldx #>dance_script
        jmp _play
_done   lda #0
        sta fin_step
        jmp results_show

_tour   tax                         ; 1.. : the last stop, the one before...
        clc
        adc #<(fin_lines-1)
        sta bld_lines
        lda #>(fin_lines-1)
        adc #0
        sta bld_lines+1
        stx tmp
        lda #FIN_TOUR
        sec
        sbc tmp
        asl a
        tay
        lda campaign_main+1,y
        sta ptr2
        lda campaign_main+2,y
        sta ptr2+1
        lda #<fin_fly
        ldx #>fin_fly
        jmp _there
_play   ldy bld_ptr
        sty ptr2
        ldy bld_ptr+1
        sty ptr2+1
_there  pha                         ; the place: ptr2 = its building data
        txa
        pha
        ldy #8                      ; (past the header's numbers)
        lda (ptr2),y
        sta bld_sign
        ldy #13
        lda (ptr2),y
        sta wall_colour
        iny
        lda (ptr2),y
        sta bld_outdoor
        iny
        lda (ptr2),y
        sta bld_outdoor+1
        pla
        tax
        pla
        jsr scene_start
        lda #TEXT_PAGE2
        sta str_page
        lda fin_step                ; the volcano's, from here on: uncorked
        cmp #1
        beq _uncork
        cmp #FIN_VOWS
        bcs _uncork
        rts
_uncork ldx #0
_run    lda uncorked,x
        bne +
        rts
+       sta row
        lda uncorked+1,x
        sta col
        lda uncorked+2,x
        sta cnt
        lda uncorked+3,x
        sta tmp2
        stx tmp4
-       jsr cell_ptrs
        lda tmp2
        sta (mapp),y
        jsr draw_cell
        inc col
        dec cnt
        bne -
        lda tmp4
        clc
        adc #4
        tax
        jmp _run

; Where the cork was in its outdoor scene: row, column, how many, tile; 0
uncorked
        .byte 9, 17, 6, TILE_BLACK, 10, 18, 4, TILE_BLACK
        .byte 11, 18, 4, TILE_LAVA, 12, 18, 4, TILE_LAVA+1, 0

; Out: carry set if the scene about to start is a stop on the tour: nobody about.
finale_touring
        ldx fin_step
        dex
        cpx #FIN_TOUR
        rts

; ---------------------------------------------------------------- his face
; His head off the sprite frame, every multicolour pixel four characters by two (the sprite's
; pixels are twice as wide as high): black, his skin ($d022 for it) and his own colour
; (character colour). For the first time in two games, it changes: one pixel, at the corner
; of the mouth, upwards.
HEAD_ROW0       = 1                 ; the first row of his head in the frame
HEAD_ROWS       = 11
HEAD_X0         = 2                 ; the columns of him in the frame (12 pixels)
HEAD_W          = 10
HEAD_TOP        = 2                 ; on the screen
HEAD_COL        = 0
SMILE_X         = 10                ; in the frame
SMILE_Y         = 8
CH_SKIN         = CH_BIG            ; a character all $d022 (made here)
CH_OWN          = CH_BIG+1          ; and one all character colour

face_show
        jsr palette_black
        jsr screen_clear
        ldx #7
-       lda #$55
        sta CHARSET+CH_SKIN*8,x
        lda #$ff
        sta CHARSET+CH_OWN*8,x
        dex
        bpl -
        lda #CH_BIG+2
        sta big_next
        lda #HEAD_ROW0
        sta tmp3                    ; the frame's row
        lda #HEAD_TOP
        sta row
_row    lda #HEAD_X0
        sta tmp4                    ; the frame's column
        lda #HEAD_COL
        sta col
_pixel  jsr face_pixel
        jsr big_pixel
        inc tmp4
        lda tmp4
        cmp #HEAD_X0+HEAD_W
        bne _pixel
        inc row
        inc row
        inc tmp3
        lda tmp3
        cmp #HEAD_ROW0+HEAD_ROWS
        bne _row
        jsr palette_normal
        lda #LIGHT_RED
        sta VIC_BG1
        rts

face_smile
        lda #HEAD_TOP+2*(SMILE_Y-HEAD_ROW0)
        sta row
        lda #HEAD_COL+4*(SMILE_X-HEAD_X0)
        sta col
        lda #0
        ; fall through

; In: A = the pixel's colour bits (0/1 black, 2 his own, 3 skin), row, col = its top left
; cell. Out: col past it.
big_pixel
        tax
        lda big_chars,x
        sta tmp
        lda #2
        sta tmp2
_line   jsr cell_ptrs
        ldx #4
-       lda tmp
        sta (scr),y
        lda sprite_colours+AF_THANOS_R
        ora #8
        sta (clr),y
        iny
        dex
        bne -
        inc row
        dec tmp2
        bne _line
        dec row
        dec row
        lda col
        clc
        adc #4
        sta col
        rts

big_chars
        .byte 0, 0, CH_OWN, CH_SKIN

; Out: A = the colour bits of pixel tmp4 on row tmp3 of his frame.
face_pixel
        lda tmp3                    ; 3 bytes a row
        asl a
        adc tmp3
        sta tmp
        lda tmp4
        lsr a
        lsr a
        clc
        adc tmp
        tax
        sei                         ; (the frame is under the I/O)
        lda #$34
        sta $01
        lda sprite_data+AF_THANOS_R*64,x
        ldy #$35
        sty $01
        cli
        sta tmp
        lda tmp4
        and #3
        eor #3
        tax
        lda tmp
-       dex
        bmi +
        lsr a
        lsr a
        jmp -
+       and #3
        rts
