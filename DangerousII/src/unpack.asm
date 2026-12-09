; =============================================================================
; unpack.asm - the file on the disk and the tape: the game packed (tools/mkprg.py, the
; LZ packer of the C64 Vrouves, tools/lz.py), and this, which unpacks it.
;
; In the file, after this: the part from $d000 up (the sprite frames, the music), then the
; rest, $0801 on. It unpacks the first where it goes, moves the second up out of the way
; (just under itself, at $cf00), unpacks it to $0801 - in place: what it writes never
; catches up with what it reads, mkprg.py checks - and starts the game. About two seconds.
;
; Defined by tools/mkprg.py (64tass -D): HI_SRC, HI_DST, LO_SRC, LO_DST, FIRST_PAGE,
; LAST_PAGE, SHIFT (pages the packed rest moves up), START.
; =============================================================================

BOOT    = $0810
RELOC   = $cf00                 ; this, out of the way while $0801 on is written
src     = $02
dst     = $04
ptr     = $06
t0      = $08
t1      = $09
t2      = $0a

        * = $0801
        .word (+), 2026
        .null $9e, format("%d", boot)
+       .word 0
        .fill 3, 0              ; (boot at $0810: the game's own start is $080d)

boot
        .cerror boot != BOOT, "the tape's jump (Makefile) says $0810"
        sei
        lda #$34                ; nothing but RAM
        sta $01
        ldx #unpacker_end-unpacker
-       lda unpacker-1,x
        sta RELOC-1,x
        dex
        bne -
        jmp RELOC

unpacker
        .logical RELOC
        lda #<HI_SRC            ; the part from $d000 up
        sta src
        lda #>HI_SRC
        sta src+1
        lda #<HI_DST
        sta dst
        lda #>HI_DST
        sta dst+1
        jsr lz_unpack
        ldx #LAST_PAGE          ; the rest up, a page at a time from the top
_page   stx _from+2
        txa
        clc
        adc #SHIFT
        sta _to+2
        ldy #0
_from   lda $ff00,y
_to     sta $ff00,y
        iny
        bne _from
        dex
        cpx #FIRST_PAGE-1
        bne _page
        lda #<LO_DST            ; and unpacked into its place
        sta src
        lda #>LO_DST
        sta src+1
        lda #<$0801
        sta dst
        lda #>$0801
        sta dst+1
        jsr lz_unpack
        lda #$35                ; the I/O in: the game takes over
        sta $01
        jmp START

; src = packed, dst = where to: $00-$7f n+1 literal bytes, $80-$bf a copy of n-$7e bytes
; from 1 + the next byte back in the output, $c0-$fe a copy of n-$be bytes from 'offset'
; (two bytes) back, $ff the end.
lz_unpack
        ldy #0
_tok    jsr _get
        cmp #$ff
        beq _end
        cmp #$80
        bcs _copy
        tax
        inx
-       jsr _get
        sta (dst),y
        inc dst
        bne +
        inc dst+1
+       dex
        bne -
        beq _tok                ; (always)
_copy   sta t2                  ; the length
        and #$3f
        clc
        adc #2
        tax
        jsr _get
        sta t0
        lda #0
        sta t1
        bit t2
        bvs _far
        inc t0                  ; (near: offset - 1, up to 256)
        bne _go
        inc t1
        bne _go                 ; (always)
_far    jsr _get
        sta t1
_go     lda dst                 ; ptr = dst - offset
        sec
        sbc t0
        sta ptr
        lda dst+1
        sbc t1
        sta ptr+1
-       lda (ptr),y
        sta (dst),y
        inc ptr
        bne +
        inc ptr+1
+       inc dst
        bne +
        inc dst+1
+       dex
        bne -
        beq _tok                ; (always)
_end    rts
_get    lda (src),y
        inc src
        bne +
        inc src+1
+       rts
        .endlogical
unpacker_end
        .cerror unpacker_end-unpacker > 255, "the unpacker is too big to copy"
        .cerror * > HI_SRC, "the unpacker runs into the packed data"
