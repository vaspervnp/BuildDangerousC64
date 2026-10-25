; ---------------------------------------------------------------- input
; Scans the keyboard matrix and the joysticks (port 2, and port 1) and folds them into
; `keys`. Keys: cursor keys (with SHIFT for up and left) or Q A O P, SPACE (Fire),
; M (sign off), L (language), RUN/STOP (pause, the CPC's ESC).
; A joystick's second fire button (POT X of port 2, as on two-button sticks and pads)
; is the CPC's Fire 2 and both fires together pause: one alone waits JOY_GRACE frames
; for the other before it counts as Fire / M (or counts as it is let go, for a quick
; tap); after both, nothing more until both are up.
; With test_on set the keys come from test_kb and test_jf instead (the tests).

JOY_GRACE       = 5                 ; 0.1 s: "together", for two thumbs
JOY_FIRE1       = 1                 ; joy_fires bits
JOY_FIRE2       = 2
JOY_FIRES       = JOY_FIRE1|JOY_FIRE2

KEY_UP          = %00000001
KEY_DOWN        = %00000010
KEY_LEFT        = %00000100
KEY_RIGHT       = %00001000
KEY_FIRE        = %00010000
KEY_MARK        = %00100000
KEY_LANG        = %01000000
KEY_PAUSE       = %10000000

input_read
        lda test_on
        beq _scan
        lda test_jf
        sta tmp2
        lda test_kb
        sta tmp
        jmp _fold
_scan   lda #$ff                    ; joystick 1 first ($dc00 all high: no column):
        sta CIA1_PRA                ; it shares the lines of the keyboard's rows, so
        lda CIA1_PRB                ; while it is pushed the keys are not read
        eor #$ff
        and #$1f
        sta tmp3
        lda #0
        sta tmp
        lda tmp3
        bne _joy
        ldx #7                      ; the matrix: kb_rows[n] = $dc01 with column n low
-       lda col_select,x
        sta CIA1_PRA
        lda CIA1_PRB
        eor #$ff                    ; 1 = pressed
        sta kb_rows,x
        dex
        bpl -
        lda #$ff                    ; no column: joystick 2 reads true
        sta CIA1_PRA
        lda kb_rows+4               ; N or F1: the music on / off (music_key)
        and #$80
        sta tmp2
        lda kb_rows
        and #$10
        ora tmp2
        tax
        lda mus_key
        stx mus_key
        bne +
        txa
        beq +
        lda #1
        sta mus_key_new
+
        ldx #0
-       lda key_map,x               ; column, bit mask, KEY_*; $ff ends it
        bmi _shifted
        tay
        lda kb_rows,y
        and key_map+1,x
        beq +
        lda tmp
        ora key_map+2,x
        sta tmp
+       inx
        inx
        inx
        bne -
_shifted
        lda kb_rows+1               ; the cursor keys: SHIFT turns down into up,
        and #$80                    ; right into left
        sta tmp2
        lda kb_rows+6
        and #$10
        ora tmp2
        sta tmp2                    ; non-zero: a SHIFT is down
        lda kb_rows
        and #$80                    ; CRSR down
        beq _right
        lda #KEY_DOWN
        ldx tmp2
        beq +
        lda #KEY_UP
+       ora tmp
        sta tmp
_right  lda kb_rows
        and #$04                    ; CRSR right
        beq _joy
        lda #KEY_RIGHT
        ldx tmp2
        beq +
        lda #KEY_LEFT
+       ora tmp
        sta tmp
_joy    lda CIA1_PRA                ; joystick 2
        eor #$ff
        and #$1f
        ora tmp3                    ; and joystick 1
        tax
        and #$0f                    ; up, down, left, right: KEY_* bits alike
        ora tmp
        sta tmp
        lda #0
        sta tmp2
        txa
        and #$10
        beq +
        lda #JOY_FIRE1
        sta tmp2
+       lda SID_POTX                ; port 2's second button pulls POT X down; trusted
        cmp #$c0                    ; once it has been seen up (a mouse or paddle
        bcc _low                    ; there would read low for ever)
        sta pot_ok
        bcs +
_low    cmp #$80
        bcs +
        ldx pot_ok
        beq +
        lda tmp2
        ora #JOY_FIRE2
        sta tmp2
+       lda #$bf                    ; POT X/Y from port 2 for the next frame's read
        sta CIA1_PRA

; tmp = KEY_* held, tmp2 = joystick fires held. The CPC's fire logic from here.
_fold   lda tmp2
        bne _fires
        lda joy_lock                ; both up: a tap let go before its time counts now
        bne _free
        lda joy_wait
        beq _free
        cmp #JOY_GRACE+1
        bcs _free
        lda joy_last
        ora tmp
        sta tmp
_free   lda #0
        sta joy_lock
        sta joy_wait
        jmp _edge
_fires  ldx joy_lock
        bne _edge                   ; after a pause: until both are up
        cmp #JOY_FIRES
        bne _one
        sta joy_lock                ; both: pause
        lda tmp
        ora #KEY_PAUSE
        sta tmp
        jmp _edge
_one    ldx #KEY_FIRE               ; one: fire 1 is Fire, fire 2 is M
        cmp #JOY_FIRE1
        beq +
        ldx #KEY_MARK
+       stx joy_last
        lda joy_wait
        cmp #JOY_GRACE
        bcs _held
        inc joy_wait
        jmp _edge
_held   lda #JOY_GRACE+1            ; past waiting: it counts while held
        sta joy_wait
        lda tmp
        ora joy_last
        sta tmp
_edge   lda keys                    ; keys_new = pressed now but not last frame
        eor #$ff
        and tmp
        sta keys_new
        lda tmp
        sta keys
        rts

col_select      .byte $fe, $fd, $fb, $f7, $ef, $df, $bf, $7f

; column, bit, KEY_* flag
key_map
        .byte 7, $40, KEY_UP            ; Q
        .byte 1, $04, KEY_DOWN          ; A
        .byte 4, $40, KEY_LEFT          ; O
        .byte 5, $02, KEY_RIGHT         ; P
        .byte 7, $10, KEY_FIRE          ; SPACE
        .byte 4, $10, KEY_MARK          ; M
        .byte 5, $04, KEY_LANG          ; L
        .byte 7, $80, KEY_PAUSE         ; RUN/STOP
        .byte $ff

; N / F1 pressed (input_read): the music off, or on again. In a building it says so on
; the caption line.
music_key
        lda mus_key_new
        bne +
        rts
+       lda #0
        sta mus_key_new
        lda mus_on
        eor #1
        sta mus_on
        lda game_state
        cmp #GS_PLAY
        bne +
        lda paused
        bne +
        ldx mus_on
        lda music_lines,x
        jmp caption_show
+       rts

music_lines     .byte STR_MUSIC_OFF, STR_MUSIC_ON
