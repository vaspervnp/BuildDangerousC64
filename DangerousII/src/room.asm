; ---------------------------------------------------------------- room
; The room map mirrors the screen: 40x25 cells. Rows 0-1 are the HUD band, rows 2-24 the
; room. Its data (c64gfx.py load_room): a length, that many bytes - its hazard list
; (hazards.asm), then who walks about in it - and its tiles: runs, single tiles, copies of
; the row above (room_load, c64gfx.py encode_cells), terminated by 0. Cells holding a
; hazard have bit 7 set. Room data lives in RAM and hazard states are written back into
; it, so a room remembers what was disarmed.

; In: ptr = room data. The HUD rows of the map are left alone (the HUD owns them).
room_load
        ldy #0
        lda (ptr),y                 ; the length of what comes before the tiles
        tax
        inc ptr
        bne +
        inc ptr+1
+       lda ptr
        sta room_hazards
        lda ptr+1
        sta room_hazards+1
        txa
        clc
        adc ptr
        sta ptr
        bcc +
        inc ptr+1
+       lda #<(room_map+MAP_W*HUD_ROWS)
        sta ptr2
        lda #>(room_map+MAP_W*HUD_ROWS)
        sta ptr2+1
_op     ldy #0
        lda (ptr),y
        inc ptr
        bne +
        inc ptr+1
+       tax
        beq _hazards
        bmi _short
        lda (ptr),y                 ; 1-127: a run, then its tile
        inc ptr
        bne +
        inc ptr+1
+
-       sta (ptr2),y
        iny
        dex
        bne -
        jmp _adv
_short  and #$40
        bne _copy
        txa                         ; %10tttttt: one tile
        and #$3f
        sta (ptr2),y
        ldy #1
        jmp _adv
_copy   txa                         ; %11nnnnnn: n+1 cells from the row above
        and #$3f
        tax
        inx
        lda ptr2
        sec
        sbc #MAP_W
        sta ptr3
        lda ptr2+1
        sbc #0
        sta ptr3+1
-       lda (ptr3),y
        sta (ptr2),y
        iny
        dex
        bne -
_adv    tya                         ; ptr2 += Y
        clc
        adc ptr2
        sta ptr2
        bcc _op
        inc ptr2+1
        jmp _op
_hazards
        lda room_hazards
        sta ptr
        lda room_hazards+1
        sta ptr+1
        lda (ptr),y                 ; (Y = 0)
        beq _rts
        sta cnt
        ldy #1
_mark   lda (ptr),y                 ; x
        sta col
        iny
        lda (ptr),y                 ; row
        sta row
        iny
        iny
        iny
        sty tmp
        jsr cell_ptrs
        lda (mapp),y
        ora #$80
        sta (mapp),y
        ldy tmp
        dec cnt
        bne _mark
_rts    rts

; Draw the whole map (the HUD's tiles too).
room_draw
        lda #0
        sta row
        lda #MAP_H
        ; fall through

; Redraw A rows of the map from row `row` (row ends past them).
rows_restore
        sta rr_cnt
_row    lda #0
        sta col
        jsr cell_ptrs
        ldy #0
_col    lda (mapp),y
        bmi _hz
        sta (scr),y
        tax
        lda tile_colours,x
        sta (clr),y
_next   iny
        cpy #MAP_W
        bne _col
        inc row
        dec rr_cnt
        bne _row
        rts
_hz     sty col
        jsr draw_cell
        jsr cell_ptrs
        jmp _next

; In: row, col. Out: A = tile flags. Anything outside the play area (HUD rows, past
; the bottom, right of column 39, or column $ff) is solid. Preserves row, col.
flags_at
        ldx row
        cpx #MAP_H
        bcs _solid
        cpx #HUD_ROWS
        bcc _solid
        ldy col
        cpy #MAP_W
        bcs _solid
        lda map_lo,x
        sta mapp
        lda map_hi,x
        sta mapp+1
        lda (mapp),y
        and #$7f
        tax
        lda tile_flags,x
        rts
_solid  lda #TILEF_SOLID
        rts

; Two cells side by side. In: row, col. Out: flags_b = flags(col), A = flags(col+1).
flags_pair
        jsr flags_at
        sta flags_b
        inc col
        jsr flags_at
        dec col
        rts

; Two cells stacked. Out: A = flags(row,col) | flags(row+1,col).
flags_col
        jsr flags_at
        sta flags_b
        inc row
        jsr flags_at
        dec row
        ora flags_b
        rts
