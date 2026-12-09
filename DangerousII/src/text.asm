; ---------------------------------------------------------------- text
; The font is hires characters (CH_FONT + glyph), so printing is writing a character and
; its colour (PEN1-3). Strings are glyph indices ending in $ff, generated from
; assets/text/strings.txt, packed (c64gfx.py pack_text): a code from TEXT_GLYPHS up stands
; for two others, in text_pair_a/b, and they may be pairs too. One address per language and
; per sixteen strings; the rest are found by counting $ffs.

; In: A = STR_* id (of the page str_page says). Out: ptr = the string in the current
; language, unpacked into text_buf: good until the next one. Preserves row, col, Y.
get_string
        ldx #<text_buf
        ldy #>text_buf
; In: also X/Y = where to unpack it (TEXT_MAX+1 bytes). Out: ptr = there. Preserves Y.
unpack_string
        stx txt_dst
        sty txt_dst+1
        sty txt_y
        sta txt_id
        lsr a                       ; its sixteen: an address each
        lsr a
        lsr a
        lsr a
        clc
        adc str_page                ; (strings.txt has a second page)
        tax
        lda lang
        bne +
        lda strings_en_lo,x
        sta txt_src
        lda strings_en_hi,x
        jmp ++
+       lda strings_gr_lo,x
        sta txt_src
        lda strings_gr_hi,x
+       sta txt_src+1
        ldy #0
        sty txt_out
        lda txt_id
        and #15
        beq _code
        tax
_skip   lda (txt_src),y             ; past the next $ff
        inc txt_src
        bne +
        inc txt_src+1
+       cmp #$ff
        bne _skip
        dex
        bne _skip
_code   lda (txt_src),y
        cmp #$ff
        beq _end
        inc txt_src
        bne +
        inc txt_src+1
+       jsr unpack_code
        ldy #0
        beq _code
_end    ldy txt_out
        sta (txt_dst),y
        lda txt_dst
        sta ptr
        lda txt_dst+1
        sta ptr+1
        ldy txt_y
        rts

; In: A = a glyph or a pair (they may be pairs too).
unpack_code
        cmp #TEXT_GLYPHS
        bcs _pair
        ldy txt_out
        sta (txt_dst),y
        inc txt_out
        rts
_pair   sbc #TEXT_GLYPHS
        tax
        lda text_pair_b,x
        pha
        lda text_pair_a,x
        jsr unpack_code
        pla
        jmp unpack_code

; In: ptr = string, row, col, pen. Out: col past the text.
print_str
        ldy #0
        lda (ptr),y
        cmp #$ff
        beq +
        jsr print_char
        inc col
        inc ptr
        bne print_str
        inc ptr+1
        bne print_str
+       rts

; In: ptr = string, row, pen. Centres it on the row.
print_centered
        ldy #0
-       lda (ptr),y
        cmp #$ff
        beq +
        iny
        bne -
+       tya
        eor #$ff
        sec
        adc #MAP_W                  ; MAP_W - length
        lsr a
        sta col
        jmp print_str

; Print bcd_n BCD bytes from ptr2 (most significant first) as 2*bcd_n digits at row, col
; in pen. print_bcd blanks leading zeros (the last digit always shows); print_bcd_zeros
; keeps them. Out: col past the digits.
print_bcd_zeros
        lda #0
        beq +
print_bcd
        lda #1
+       sta bcd_lead
        ldy #0
_byte   lda (ptr2),y
        lsr a
        lsr a
        lsr a
        lsr a
        jsr _digit
        lda bcd_n
        cmp #1
        bne _lo
        lda #0
        sta bcd_lead                ; last byte: its low digit always shows
_lo     ldy #0
        lda (ptr2),y
        and #$0f
        jsr _digit
        inc ptr2
        bne +
        inc ptr2+1
+       dec bcd_n
        bne _byte
        rts
_digit  bne _show
        ldx bcd_lead
        beq _show                   ; A is 0: digit zero
        lda #0                      ; glyph 0 is a space
        beq _put
_show   ldx #0
        stx bcd_lead
        clc
        adc #GLYPH_0
_put    jsr print_char
        inc col
        ldy #0
        rts

; In: A = 0-99. Out: A = the same value in BCD.
bin_to_bcd
        ldx #$ff
        sec
-       inx
        sbc #10
        bcs -
        adc #10
        sta tmp
        txa
        asl a
        asl a
        asl a
        asl a
        ora tmp
        rts

; In: A = glyph, row, col, pen. Preserves row, col, ptr, ptr2.
print_char
        clc
        adc #CH_FONT
        pha
        jsr cell_ptrs
        pla
        sta (scr),y
        lda pen
        sta (clr),y
        rts

; ---------------------------------------------------------------- double-size text
; Each font pixel becomes 2x2: a glyph covers 2x2 cells, four characters made for it in
; the character set as it is printed (from CH_BIG on; screen_clear frees them). Used by
; the end screens.

; In: ptr = string, row = top row, pen. Centres it (each glyph is 2 cells wide).
print_big_centered
        ldy #0
-       lda (ptr),y
        cmp #$ff
        beq +
        iny
        bne -
+       sty tmp
        lda #MAP_W/2
        sec
        sbc tmp
        sta col
_char   ldy #0
        lda (ptr),y
        cmp #$ff
        beq +
        jsr print_big_char
        inc col
        inc col
        inc ptr
        bne _char
        inc ptr+1
        bne _char
+       rts

; In: A = glyph, row = top row, col = left column, pen. Preserves row, col, ptr.
print_big_char
        tax
        bne +
        lda #0                      ; a space: four blank cells
        jsr _blank
        inc col
        jsr _blank
        inc row
        jsr _blank
        dec col
        jsr _blank
        dec row
        rts
_blank  lda #0
        jmp print_char
+       lda big_next                ; no room left: nothing (the strings are short)
        cmp #CH_BIG_END-4+1
        bcc +
        rts
+       txa                         ; ptr3 = the glyph's 8 bytes
        clc
        adc #CH_FONT
        jsr char_addr
        lda ptr2
        sta ptr3
        lda ptr2+1
        sta ptr3+1
        lda #0                      ; quarter: 0 top left, 1 top right, 2/3 bottom
        sta tmp2
_quarter
        lda big_next
        jsr char_addr               ; ptr2 = the new character's bytes
        ldy #0
_line   tya                         ; glyph line = (quarter / 2) * 4 + line / 2
        lsr a
        sta tmp3
        lda tmp2
        and #2
        asl a
        ora tmp3
        sty tmp3
        tay
        lda (ptr3),y
        ldy tmp2                    ; left quarters: the high nibble
        cpy #1
        beq _low
        cpy #3
        beq _low
        lsr a
        lsr a
        lsr a
        lsr a
_low    and #$0f
        tax
        lda widen,x
        ldy tmp3
        sta (ptr2),y
        iny
        cpy #8
        bne _line
        ldx tmp2                    ; and on the screen
        lda col
        clc
        adc big_dx,x
        sta col
        lda row
        clc
        adc big_dy,x
        sta row
        lda big_next
        sec
        sbc #CH_FONT                ; (print_char adds it)
        jsr print_char
        ldx tmp2
        lda col
        sec
        sbc big_dx,x
        sta col
        lda row
        sec
        sbc big_dy,x
        sta row
        inc big_next
        inc tmp2
        lda tmp2
        cmp #4
        bne _quarter
        rts

big_dx  .byte 0, 1, 0, 1
big_dy  .byte 0, 0, 1, 1

; 4 pixels -> 8 (each doubled)
widen   .for i = 0, i < 16, i += 1
        .byte ((i >> 3) & 1) * $c0 | ((i >> 2) & 1) * $30 | ((i >> 1) & 1) * $0c | (i & 1) * $03
        .endfor

; In: A = character. Out: ptr2 = its 8 bytes in the character set.
char_addr
        sta ptr2+1
        asl a
        asl a
        asl a
        sta ptr2
        lda ptr2+1
        lsr a
        lsr a
        lsr a
        lsr a
        lsr a
        ora #>CHARSET
        sta ptr2+1
        rts
