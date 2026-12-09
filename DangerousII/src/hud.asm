; ---------------------------------------------------------------- HUD band (rows 0-1)
; Row 0, left to right:
;   straw hats (energy - Tasha's patience -, two units per hat: a Miss costs two hats)
;   current-room postcard, postcards sent / rooms in the building
;   Miss icon and tally
;   welcome drink (the tourists') and seconds left of it
;   ice creams in hand (alibis, tasha.asm)
;   score
; Icons are tiles written into the map's HUD row, so room redraws keep them; numbers
; are printed straight to the screen and must be reprinted after a full redraw.
; Row 1: caption line, typed out a few characters per frame and cleared after
; CAPTION_FRAMES. It stays plain black in the map (TILE_BLACK).

ENERGY_MAX      = 16            ; units; shown as ENERGY_HATS hats
ENERGY_HATS     = 8
HUD_ROW         = 0
ENERGY_ROW      = HUD_ROW
ENERGY_COL      = 1
ROOM_ICON_ROW   = HUD_ROW
ROOM_ICON_COL   = 10
ROOMS_COL       = 11            ; "nn/nn"
MISS_ICON_COL   = 17
MISS_COL        = 18
DIAL_COL        = 22
CLOCK_COL       = 23            ; 4 digits
ALIBI_COL       = 28            ; up to ALIBI_SHOWN
ALIBI_SHOWN     = 3
SCORE_COL       = 33            ; 6 digits
CAPTION_ROW     = 1

FRAMES_PER_SECOND = 50
DIAL_STEPS      = 8

SCORE_DISARM    = $0050         ; BCD
SCORE_SIGNOFF   = $0100
SCORE_MISS      = $0200         ; taken off
SCORE_CLEAN_SWEEP = $0500
SCORE_EVIDENCE  = $0500
CAPTION_FRAMES  = 150           ; 3 seconds
CAPTION_CPF     = 2             ; characters typed per frame

; Energy is not reset here: it carries over through the campaign.
hud_init
        lda #0
        sta border_timer
        lda #BLACK
        jsr set_border
        jsr caption_reset
        lda #0                      ; (the title may have left its own there)
        ldx #MAP_W*HUD_ROWS-1
-       sta room_map,x
        dex
        bpl -
        lda #HUD_ROW
        sta row
        lda #MISS_ICON_COL
        sta col
        lda #TILE_MISS
        jsr hud_set_tile
        jsr hud_draw_room_status
        jsr hud_draw_energy
        jsr hud_draw_dial
        jsr hud_draw_alibi
        jmp hud_draw_numbers

; The ice creams in hand.
hud_draw_alibi
        lda #HUD_ROW
        sta row
        lda #ALIBI_COL
        sta col
-       lda col
        sec
        sbc #ALIBI_COL
        cmp alibi
        lda #TILE_BLACK
        bcs +
        lda #TILE_ALIBI
+       jsr hud_set_tile
        inc col
        lda col
        cmp #ALIBI_COL+ALIBI_SHOWN
        bne -
        rts

; In: A = tile, row, col = HUD cell. Writes it into the map and draws it.
hud_set_tile
        pha
        jsr cell_ptrs
        pla
        sta (mapp),y
        jmp draw_cell

; Everything printed rather than tiled; needed after any full-screen redraw.
hud_draw_numbers
        jsr hud_draw_rooms
        jsr hud_draw_misses
        jsr hud_draw_clock
        jmp hud_draw_score

; In: A = 1 or 2 bytes... (helpers) ptr2 = A/X, bcd_n = Y.
bcd_at  sta ptr2
        stx ptr2+1
        sty bcd_n
        rts

hud_draw_rooms
        lda #HUD_ROW
        sta row
        lda #ROOMS_COL
        sta col
        lda #PEN3
        sta pen
        lda #<signed_bcd
        ldx #>signed_bcd
        ldy #1
        jsr bcd_at
        jsr print_bcd
        lda #GLYPH_SLASH
        jsr print_char
        inc col
        lda #<rooms_bcd
        ldx #>rooms_bcd
        ldy #1
        jsr bcd_at
        jmp print_bcd

hud_draw_misses
        lda #HUD_ROW
        sta row
        lda #MISS_COL
        sta col
        lda #PEN1
        sta pen
        lda #<miss_tally
        ldx #>miss_tally
        ldy #1
        jsr bcd_at
        jmp print_bcd

hud_draw_clock
        lda #HUD_ROW
        sta row
        lda #CLOCK_COL
        sta col
        lda #PEN3
        sta pen
        lda #<clock_hi
        ldx #>clock_hi
        ldy #2
        jsr bcd_at
        jmp print_bcd

hud_draw_dial
        lda #HUD_ROW
        sta row
        lda #DIAL_COL
        sta col
        lda dial_index
        clc
        adc #TILE_DIAL_0
        jmp hud_set_tile

hud_draw_score
        lda #HUD_ROW
        sta row
        lda #SCORE_COL
        sta col
        lda #PEN3
        sta pen
        lda #<score
        ldx #>score
        ldy #3
        jsr bcd_at
        jmp print_bcd_zeros

; One frame of the outside clock: a second goes every FRAMES_PER_SECOND frames, the
; dial loses an eighth every dial_step seconds. Stops at zero.
clock_update
        lda clock_hi
        ora clock_lo
        bne +
        rts
+       dec clock_frames
        beq +
        rts
+       lda #FRAMES_PER_SECOND
        sta clock_frames
        inc bld_elapsed             ; seconds into the inspection (Tasha's call times)
        bne +
        inc bld_elapsed+1
+       sed
        lda clock_lo
        sec
        sbc #1
        sta clock_lo
        lda clock_hi
        sbc #0
        sta clock_hi
        cld
        ora clock_lo
        beq _empty
        lda clock_hi                ; the last 30 seconds tick
        bne _dial_step
        lda clock_lo
        cmp #$31
        bcs _dial_step
        lda #<sfx_tick
        ldx #>sfx_tick
        jsr sfx_play_b
_dial_step
        dec dial_ctr
        beq +
        jmp hud_draw_clock
+       lda dial_step
        sta dial_ctr
        lda dial_index
        cmp #DIAL_STEPS-1           ; the last eighth only goes when the clock hits zero
        bcc +
        jmp hud_draw_clock
+       clc
        adc #1
        bne _dial
_empty  lda #DIAL_STEPS
_dial   sta dial_index
        jsr hud_draw_dial
        jmp hud_draw_clock

; In: A/X = BCD amount 0-9999 (low, high). Saturates at 999999.
score_add
        sed
        clc
        adc score+2
        sta score+2
        txa
        adc score+1
        sta score+1
        lda score
        adc #0
        sta score
        cld
        bcc +
        lda #$99
        jmp score_fill
+       jmp hud_draw_score

; In: A/X = BCD amount 0-9999 (low, high). Stops at 0.
score_sub
        sta tmp
        stx tmp2
        sed
        sec
        lda score+2
        sbc tmp
        sta score+2
        lda score+1
        sbc tmp2
        sta score+1
        lda score
        sbc #0
        sta score
        cld
        bcs +
        lda #0
score_fill
        sta score
        sta score+1
        sta score+2
+       jmp hud_draw_score

; Forget any caption in progress (the screen under it has been redrawn).
caption_reset
        lda #0
        sta caption_timer
        sta caption_ptr
        sta caption_ptr+1
        rts

; In: A = energy to lose (stops at 0). Redraws the hats.
energy_lose
        sta tmp
        lda energy
        sec
        sbc tmp
        bcs +
        lda #0
+       sta energy
        ; fall through

; Hats are written into the HUD rows of the room map, so redraws keep them.
hud_draw_energy
        lda #ENERGY_ROW
        sta row
        lda #ENERGY_COL
        sta col
_hat    lda col                     ; units left for this hat = energy - 2*index
        sec
        sbc #ENERGY_COL
        asl a
        sta tmp
        lda energy
        sec
        sbc tmp
        bcc _empty
        beq _empty
        cmp #1
        beq _half
        lda #TILE_HAT_FULL
        bne _set
_half   lda #TILE_HAT_HALF
        bne _set
_empty  lda #TILE_HAT_EMPTY
_set    jsr hud_set_tile
        inc col
        lda col
        cmp #ENERGY_COL+ENERGY_HATS
        bne _hat
        rts

; Checkbox for the current room: empty until it has been signed off.
hud_draw_room_status
        jsr room_is_marked
        beq +
        lda #TILE_CHECK_DONE
        bne ++
+       lda #TILE_CHECK_EMPTY
+       ldx #ROOM_ICON_ROW
        stx row
        ldx #ROOM_ICON_COL
        stx col
        jmp hud_set_tile

; In: A = STR_* id. The text appears over the next frames (see hud_update).
caption_show
        pha
        jsr caption_clear
        pla
        ldx #<caption_buf           ; its own copy: it's typed over the frames to come
        ldy #>caption_buf
        jsr unpack_string
        lda ptr
        sta caption_ptr
        lda ptr+1
        sta caption_ptr+1
        lda #0
        sta caption_col
        lda #CAPTION_FRAMES
        sta caption_timer
        rts

caption_clear
        lda #CAPTION_ROW
        sta row
        jmp clear_row

hud_update
        lda border_timer
        beq _caption
        dec border_timer
        bne _caption
        lda #BLACK
        jsr set_border
_caption
        lda caption_ptr+1
        beq _timer
        sta ptr+1
        lda caption_ptr
        sta ptr
        lda caption_col
        sta col
        lda #CAPTION_ROW
        sta row
        lda #PEN3
        sta pen
        lda #CAPTION_CPF
        sta cnt
_char   ldy #0
        lda (ptr),y
        cmp #$ff
        beq _typed
        jsr print_char
        inc col
        inc ptr
        bne +
        inc ptr+1
+       dec cnt
        bne _char
        lda ptr
        sta caption_ptr
        lda ptr+1
        sta caption_ptr+1
        lda col
        sta caption_col
        rts
_typed  lda #0
        sta caption_ptr
        sta caption_ptr+1
        rts
_timer  lda caption_timer
        beq +
        dec caption_timer
        bne +
        jmp caption_clear
+       rts
