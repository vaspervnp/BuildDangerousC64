; =============================================================================
; tapeboot.asm - the tape's boot file (LOAD, RUN: the KERNAL loads it at its
; own speed). It moves the turbo loader up out of the way, reads the game in
; turbo (tools/mktap.py; the border flickers with the bits) and starts it.
; No loading picture: the screen stays blank until the title.
; =============================================================================

        .include "hw.inc"

LOADER          = $c800

        * = $0801
        .word (+), 2026
        .null $9e, format("%d", boot)
+       .word 0

boot
        sei
        ldx #0
-       lda loader_src,x
        sta LOADER,x
        lda loader_src+256,x
        sta LOADER+256,x
        inx
        bne -
        jmp LOADER

loader_src
        .logical LOADER
        lda #$0b                        ; blank while it loads
        sta VIC_CTRL1
        lda #0
        sta VIC_SPR_ENA
        sta VIC_IRQ_MASK
_game   jsr tape_load                   ; the game
        bcs _bad
        jmp (tape_head+4)
_bad    lda #2                          ; a red border: wind back a little, PLAY
        sta $d020
        jmp _game

        .include "tape.asm"
        .here
loader_end
        .cerror loader_end - loader_src > 512, "the loader is longer than two pages"
