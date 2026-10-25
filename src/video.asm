; ---------------------------------------------------------------- video
; A multicolour character screen at $c000 (VIC bank 3), the character set at $c800.
; A cell of the screen is a cell of the room: the CPC's tiles are characters here, so
; drawing a tile is writing its character and its colour. The colours:
;   $d021  background, black (trap effects flash it: the CPC's pen 0)
;   $d022  the building's wall colour (the CPC's pen 2)
;   $d023  orange (the CPC's pen 1)
;   colour RAM: each tile's own colour (the CPC's pen 3 was always white); text is hires
; Everyone who moves is a hardware sprite (sprite numbers in const.inc), set through
; spr_place / spr_hide and written to the VIC by the frame interrupt.

FRAME_LINE      = 251                   ; the frame interrupt: the lower border
CTRL1_ON        = $1b                   ; display on, 25 rows, y scroll 3
CTRL1_OFF       = $0b
SPR_X0          = 24-4                  ; a sprite's x for column 0 (2 multicolour pixels of margin)
SPR_Y0          = 50-5                  ; ... and y for row 0 (5 lines over the footprint)

video_init
        lda CIA2_DDRA                   ; VIC bank 3: $c000-$ffff
        ora #3
        sta CIA2_DDRA
        lda CIA2_PRA
        and #$fc
        sta CIA2_PRA
        lda #$02                        ; screen $c000, characters $c800
        sta VIC_MEM
        lda #$18                        ; multicolour, 40 columns
        sta VIC_CTRL2
        ldx #0                          ; the character set: tiles and font
-       lda charset_tiles,x
        sta CHARSET,x
        lda charset_tiles+$100,x
        sta CHARSET+$100,x
        lda charset_tiles+$200,x
        sta CHARSET+$200,x
        lda charset_tiles+$300,x
        sta CHARSET+$300,x
        inx
        bne -
        .cerror charset_end-charset_tiles > $400, "the tiles and font outgrew the copy"
        lda #$34                        ; the sprite frames, into the RAM under the I/O
        sta $01
        ldx #0
-       .for i = 0, i < (sprite_data_end-sprite_data+255)/256, i += 1
        lda sprite_data+i*256,x
        sta SPRITES+i*256,x
        .endfor
        inx
        bne -
        lda #$35
        sta $01
        .cerror SPRITES+(sprite_data_end-sprite_data+255)/256*256 > $fff0, "too many sprite frames"
        lda #$ff
        sta VIC_SPR_MC                  ; every sprite multicolour
        lda #BLACK
        sta VIC_SPR_MC0
        lda #LIGHT_RED                  ; skin
        sta VIC_SPR_MC1
        lda #0
        sta VIC_SPR_PRIO
        sta VIC_SPR_XEXP
        sta VIC_SPR_YEXP
        lda #CTRL1_OFF
        sta vic_ctrl1
        lda #LIGHT_BLUE
        sta wall_colour
        jsr screen_clear
        jsr palette_normal
        lda #BLACK
        jsr set_border
        lda #BLACK
        jmp set_pen0

irq_init
        lda #FRAME_LINE
        sta VIC_RASTER
        lda vic_ctrl1
        sta VIC_CTRL1
        lda #1
        sta VIC_IRQ_MASK
        sta VIC_IRQ
        rts

; Once a frame, in the lower border: counts the frame, shows the sprites as set.
irq_frame
        pha
        txa
        pha
        tya
        pha
        cld
        lda #1
        sta VIC_IRQ
        inc frame_ctr
        ldx #7
        ldy #14
-       lda spr_xlo,x
        sta VIC_SPR_X,y
        lda spr_ypos,x
        sta VIC_SPR_Y,y
        lda spr_ptr,x
        sta SPR_PTRS,x
        lda spr_col,x
        sta VIC_SPR_COL,x
        lda spr_xhi,x
        lsr a
        rol irq_msb
        dey
        dey
        dex
        bpl -
        lda irq_msb
        sta VIC_SPR_XMSB
        lda spr_ena
        sta VIC_SPR_ENA
        jsr music_tick
        pla
        tay
        pla
        tax
        pla
        rti

; Wait for the next frame (the CPC's wait for the vertical sync). The tests stop here:
; one pass of the main loop a frame.
wait_vbl
        lda frame_ctr
-       cmp frame_ctr
        beq -
        rts

; The building's colours, or the blackout's (blackout.asm), and the picture on.
palette_normal
        lda blackout
        beq +
        lda #BLUE
        sta VIC_BG1
        lda #BLACK
        sta VIC_BG2
        jmp _on
+       lda wall_colour
        sta VIC_BG1
        lda #ORANGE
        sta VIC_BG2
_on     lda vic_ctrl1
        ora #$10
        bne ctrl1_set
; The picture off (black) while it is redrawn. Sprites go with it.
palette_black
        lda vic_ctrl1
        and #$ef
ctrl1_set
        sta vic_ctrl1
        sta VIC_CTRL1
        rts

; In: A = colour for the border.
set_border
        sta VIC_BORDER
        rts

; In: A = colour for the background (trap effects).
set_pen0
        sta VIC_BG0
        rts

; In: A = 0: the picture where it belongs, else jolted (y scroll 3 -> 0).
vig_shake
        cmp #1
        lda vic_ctrl1
        and #$f8
        bcs +
        ora #3
+       jmp ctrl1_set

; Every character black, every sprite off, the double-size text characters free.
screen_clear
        lda #0
        tax
-       sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2e8,x
        inx
        bne -
        sta spr_ena
        lda #CH_BIG
        sta big_next
        rts

; In: row, col. Out: scr, clr, mapp = the row's screen, colour and map addresses, Y = col.
; Preserves X.
cell_ptrs
        ldy row
        lda scr_lo,y
        sta scr
        sta clr
        lda scr_hi,y
        sta scr+1
        eor #(>SCREEN)^$d8
        sta clr+1
        lda map_lo,y
        sta mapp
        lda map_hi,y
        sta mapp+1
        ldy col
        rts

; Blank one character row (black). In: row. Preserves row, col.
clear_row
        lda col
        pha
        lda #0
        sta col
        jsr cell_ptrs
        ldy #MAP_W-1
        lda #0
-       sta (scr),y
        dey
        bpl -
        pla
        sta col
        rts

; Draw the room-map cell at row, col: its tile, or the hazard on it (bit 7).
; Preserves row, col.
draw_cell
        jsr cell_ptrs
        lda (mapp),y
        bpl draw_tile_at
        jsr hazard_find
        bcs draw_hazard
        jsr cell_ptrs
        lda (mapp),y
        and #$7f
        ; fall through

; Draw tile A at row, col. Preserves row, col.
draw_tile_at
        pha
        jsr cell_ptrs
        pla
        sta (scr),y
        tax
        lda tile_colours,x
        sta (clr),y
        rts

; Draw an RLE tile map (c64gfx.py tilemap) from the top-left of the screen, skipping
; black cells. In: ptr = map.
draw_tilemap
        lda #0
        sta row
        sta col
_run    ldy #0
        lda (ptr),y
        beq _rts
        sta cnt
        iny
        lda (ptr),y
        sta tmp
        lda ptr
        clc
        adc #2
        sta ptr
        bcc _cell
        inc ptr+1
_cell   lda tmp
        beq _skip
        jsr draw_tile_at
_skip   inc col
        lda col
        cmp #MAP_W
        bne _next
        lda #0
        sta col
        inc row
_next   dec cnt
        bne _cell
        beq _run
_rts    rts

; ---------------------------------------------------------------- sprites
; In: X = sprite, A = frame (AF_*), row, col = the top-left cell of its footprint.
; Preserves X, row, col.
spr_place
        sta spr_frame,x
        tay
        clc
        adc #SPR_BLOCK0
        sta spr_ptr,x
        lda sprite_colours,y
        sta spr_col,x
        lda row
        asl a
        asl a
        asl a
        adc #SPR_Y0
        sta spr_ypos,x
        lda col
        asl a
        asl a
        asl a
        sta spr_xlo,x
        lda #0
        rol a
        sta spr_xhi,x
        lda spr_xlo,x
        clc
        adc #SPR_X0
        sta spr_xlo,x
        bcc +
        inc spr_xhi,x
+       lda spr_ena
        ora spr_bits,x
        sta spr_ena
        rts

; In: X = sprite. Takes it off. Preserves X, Y.
spr_hide
        lda spr_bits,x
        eor #$ff
        and spr_ena
        sta spr_ena
        rts

spr_bits        .byte 1, 2, 4, 8, 16, 32, 64, 128

; ---------------------------------------------------------------- tables
scr_lo  .for i = 0, i < MAP_H, i += 1
        .byte <(SCREEN+i*MAP_W)
        .endfor
scr_hi  .for i = 0, i < MAP_H, i += 1
        .byte >(SCREEN+i*MAP_W)
        .endfor
map_lo  .for i = 0, i < MAP_H, i += 1
        .byte <(room_map+i*MAP_W)
        .endfor
map_hi  .for i = 0, i < MAP_H, i += 1
        .byte >(room_map+i*MAP_W)
        .endfor
