; =============================================================================
; music.asm - the SID music player of the C64 Vrouves (and Runner A.P.E.R, Sugar Byte),
; run 50 times a second from the frame interrupt (music_tick), whatever the main loop is
; doing. The tunes: tools/mkmusic64.py, music/*.txt.
;
; Three channels, each reading an order list (patterns, transposes, the loop) and its
; patterns (notes, lengths in ticks, instruments). An instrument sets the envelope, a
; wavetable (one step a tick: waveform and a note, relative or absolute: arpeggios,
; drums), a pulse width sweeping up and down, a vibrato after a delay and, for the bass,
; the low-pass filter closing from a cutoff. On a note's last tick the gate goes off with
; the envelope at 0 (a hard restart).
;
; snd_want is the tune wanted ($ff: none). The music plays (mus_live) while it is on
; (mus_on: S / N / F1), not paused, not in a siesta (quiet hours)
; and not over. In the last half minute of a stop it hurries: a tick more every fourth frame. The CPC's sound effects (sound.asm) borrow the voices: while one owns a
; voice (sid_own) the music leaves it alone; with the music playing they all go to
; voice 3, with it silent they have all three as on the CPC.
; =============================================================================

TUNE_NONE       = $ff

music_ticks
        ldx #0
        jsr channel_tick
        ldx #1
        jsr channel_tick
        ldx #2
        jsr channel_tick
        jmp filter_tick

; In: A = TUNE_*: play it (from the frame interrupt on).
music_start
        sta snd_want
        rts

music_stop
        lda #TUNE_NONE
        sta snd_want
        rts

; In: A = TUNE_*: play it from the beginning, even if it is the one playing.
music_restart
        ldx #TUNE_NONE
        stx snd_tune
        sta snd_want
        rts

; Once a frame, from the interrupt.
music_tick
        ldx snd_want
        cpx snd_tune
        beq +
        jsr start_tune
+       lda #0
        ldx mus_on
        beq _live
        ldx snd_tune
        cpx #TUNE_NONE
        beq _live
        ldx paused
        bne _live
        ldx siesta
        bne _live
        ldx ch_stop                     ; a tune that has ended
        beq +
        ldx ch_stop+1
        beq +
        ldx ch_stop+2
        bne _live
+       lda #1
_live   sta mus_live
        beq _write
        jsr music_ticks
        lda game_state              ; the last half minute of a stop: a quarter faster
        ora clock_hi
        bne _write
        lda clock_lo
        cmp #$31
        bcs _write
        lda frame_ctr
        and #3
        bne _write
        jsr music_ticks

_write  lda #FILTER_LP | 15
        sta SID_VOLUME
        ldx #$ff                        ; not playing: no gate on its voices
        lda mus_live
        bne +
        ldx #$fe
+       stx t8_irq
        .for v = 0, v < 3, v += 1
        lda sid_own
        and #1 << v
        bne +
        lda sid_freq_lo+v
        sta SID+7*v
        lda sid_freq_hi+v
        sta SID+1+7*v
        lda ch_pw_lo+v
        sta SID+2+7*v
        lda ch_pw_hi+v
        sta SID+3+7*v
        lda sid_ad+v
        sta SID+5+7*v
        lda sid_sr+v
        sta SID+6+7*v
        lda sid_ctrl+v
        and t8_irq
        sta SID+4+7*v
+
        .endfor
        lda mus_live                    ; the filter: the music's voices through it
        beq _route
        lda ch_flt+2
        asl a
        ora ch_flt+1
        asl a
        ora ch_flt
        sta t8_irq
        lda sid_own
        eor #7
        and t8_irq
        ora flt_res
_route  sta SID_ROUTE
        lda flt_cut
        sta SID_CUTOFF
        rts

FILTER_LP       = $10

; X = tune: the three channels from its start (TUNE_NONE: silent)
start_tune
        stx snd_tune
        cpx #TUNE_NONE
        bne +
        lda #0
        sta flt_cut
        sta flt_res
        sta ch_flt
        sta ch_flt+1
        sta ch_flt+2
        lda #1
        sta ch_stop
        sta ch_stop+1
        sta ch_stop+2
        rts
+
        stx t8_irq
        txa
        asl a
        adc t8_irq
        tay                             ; Y = 3 * tune
        ldx #0
-       lda tune_ord_lo,y
        sta ch_ord_lo,x
        lda tune_ord_hi,y
        sta ch_ord_hi,x
        lda #<pat_none                  ; the first tick reads the order list
        sta ch_pat_lo,x
        lda #>pat_none
        sta ch_pat_hi,x
        lda #0
        sta ch_ord_pos,x
        sta ch_trans,x
        sta ch_ins,x
        sta ch_dur,x
        sta ch_gate,x
        sta ch_live,x
        sta ch_stop,x
        sta ch_flt,x
        sta ch_pw_lo,x
        sta ch_pw_hi,x
        sta sid_freq_lo,x
        sta sid_freq_hi,x
        sta sid_ctrl,x
        sta sid_ad,x
        sta sid_sr,x
        lda #1
        sta ch_ticks,x
        iny
        inx
        cpx #3
        bne -
        lda #0
        sta flt_cut
        sta flt_spd
        sta flt_res
        rts

pat_none .byte P_END

; X = channel: a tick of its music
channel_tick
        lda ch_stop,x
        beq +
        lda sid_ctrl,x                  ; the tune is over: silent
        and #$fe
        sta sid_ctrl,x
        rts
+       dec ch_ticks,x
        beq _event
        lda ch_ticks,x
        cmp #1
        bne +
        lda #0                          ; the note's last tick: hard restart
        sta ch_gate,x
        sta sid_ad,x
        sta sid_sr,x
+       jmp effects

_event  lda ch_pat_lo,x
        sta snd_ptr
        lda ch_pat_hi,x
        sta snd_ptr+1
        ldy #0
_ev     lda (snd_ptr),y
        iny
        cmp #P_LEN
        bcc +
        sbc #P_LEN-1                    ; a length
        sta ch_dur,x
        bcs _ev                         ; (always)
+       cmp #P_END
        bcc +
        jsr next_pattern                ; the pattern's end
        bcc _ev
        lda #1                          ; the tune's end
        sta ch_stop,x
        lda #0
        sta ch_gate,x
        lda sid_ctrl,x
        and #$fe
        sta sid_ctrl,x
        rts
+       cmp #P_INS
        bcc _note
        sbc #P_INS                      ; an instrument
        sta ch_ins,x
        bcs _ev                         ; (always)

_note   sta t8_irq                      ; a note, 0: a rest
        tya
        clc
        adc snd_ptr
        sta ch_pat_lo,x
        lda snd_ptr+1
        adc #0
        sta ch_pat_hi,x
        lda ch_dur,x
        sta ch_ticks,x
        lda t8_irq
        bne _play
        sta ch_gate,x
        jmp effects
_play   clc
        adc ch_trans,x
        sta ch_note,x
        ldy ch_ins,x
        lda ins_ad,y
        sta sid_ad,x
        lda ins_sr,y
        sta sid_sr,x
        lda ins_wt,y
        sta ch_wt,x
        lda ins_pw_lo,y
        sta ch_pw_lo,x
        lda ins_pw_hi,y
        sta ch_pw_hi,x
        lda ins_pws,y
        sta ch_pws,x
        lda ins_vdel,y
        sta ch_vdel,x
        lda ins_vhalf,y
        sta ch_vcnt,x
        lda #0
        sta ch_vacc_lo,x
        sta ch_vacc_hi,x
        sta ch_vdir,x
        lda ins_vdepth,y
        beq _novib
        sta t8b_irq                     ; the vibrato's step: the semitone >> depth
        ldy ch_note,x
        lda freq_lo+1,y
        sec
        sbc freq_lo,y
        sta ch_vamt_lo,x
        lda freq_hi+1,y
        sbc freq_hi,y
-       lsr a
        ror ch_vamt_lo,x
        dec t8b_irq
        bne -
        sta ch_vamt_hi,x
        ldy ch_ins,x
_novib  lda ins_fcut,y
        beq +
        sta flt_cut                     ; the filter from this note's cutoff
        lda ins_fspd,y
        sta flt_spd
        lda ins_fres,y
        sta flt_res
        lda #1
+       sta ch_flt,x
        lda #1
        sta ch_gate,x
        sta ch_live,x
        ; (on to the effects)

; X = channel: vibrato, wavetable step, pulse sweep
effects
        lda ch_live,x
        beq _ret
        ldy ch_ins,x
        lda ins_vdepth,y
        beq _wt
        lda ch_vdel,x
        beq +
        dec ch_vdel,x
        jmp _wt
+       lda ch_vdir,x
        bne _down
        clc
        lda ch_vacc_lo,x
        adc ch_vamt_lo,x
        sta ch_vacc_lo,x
        lda ch_vacc_hi,x
        adc ch_vamt_hi,x
        sta ch_vacc_hi,x
        jmp _turn
_down   sec
        lda ch_vacc_lo,x
        sbc ch_vamt_lo,x
        sta ch_vacc_lo,x
        lda ch_vacc_hi,x
        sbc ch_vamt_hi,x
        sta ch_vacc_hi,x
_turn   dec ch_vcnt,x
        bne _wt
        lda ins_vspd,y
        sta ch_vcnt,x
        lda ch_vdir,x
        eor #1
        sta ch_vdir,x

_wt     ldy ch_wt,x
        lda wt_wave,y
        cmp #WT_JUMP
        bne +
        lda wt_note,y
        tay
        lda wt_wave,y
+       ora ch_gate,x
        sta sid_ctrl,x
        lda wt_note,y
        sta t8_irq
        iny
        tya
        sta ch_wt,x
        lda t8_irq
        bmi +
        clc                             ; relative to the note
        adc ch_note,x
        .byte $2c                       ; (bit abs: skips the and)
+       and #$7f                        ; absolute
        tay
        lda freq_lo,y
        clc
        adc ch_vacc_lo,x
        sta sid_freq_lo,x
        lda freq_hi,y
        adc ch_vacc_hi,x
        sta sid_freq_hi,x

        ldy #0                          ; the pulse sweep, turning round at $200 / $e00
        lda ch_pws,x
        beq _ret
        bpl +
        dey
+       clc
        adc ch_pw_lo,x
        sta ch_pw_lo,x
        tya
        adc ch_pw_hi,x
        sta ch_pw_hi,x
        sec
        sbc #2
        cmp #12
        bcc _ret
        lda #0
        sec
        sbc ch_pws,x
        sta ch_pws,x
_ret    rts

; X = channel: its next pattern from the order list -> snd_ptr, Y = 0, C
; clear; C set: the tune is over
next_pattern
        lda ch_ord_lo,x
        sta ord_ptr
        lda ch_ord_hi,x
        sta ord_ptr+1
        ldy ch_ord_pos,x
_o      lda (ord_ptr),y
        iny
        cmp #O_LOOP
        bcc +
        bne _end                        ; O_END (C set)
        lda (ord_ptr),y                 ; the loop
        tay
        jmp _o
_end    rts
+       cmp #$80
        bcc +
        sbc #O_TRANS                    ; a transpose
        sta ch_trans,x
        jmp _o
+       sta t8b_irq                     ; a pattern
        tya
        sta ch_ord_pos,x
        ldy t8b_irq
        lda pat_lo,y
        sta snd_ptr
        lda pat_hi,y
        sta snd_ptr+1
        ldy #0
        clc
        rts

; the filter's cutoff sweeps, between CUT_MIN and CUT_MAX
filter_tick
        lda flt_spd
        beq _r
        bmi _neg
        clc
        adc flt_cut
        bcs +
        cmp #CUT_MAX
        bcc _st
+       lda #CUT_MAX
        bne _st
_neg    clc
        adc flt_cut
        bcc +
        cmp #CUT_MIN
        bcs _st
+       lda #CUT_MIN
_st     sta flt_cut
_r      rts


; ---------------------------------------------------------------- the player's state
        .section vars
snd_want        .byte ?                 ; the tune wanted (TUNE_NONE: none)
snd_tune        .byte ?                 ; the tune playing
mus_on          .byte ?                 ; N / F1
mus_live        .byte ?                 ; playing now (music_tick)
sid_own         .byte ?                 ; bit per SID voice: a sound effect has it
t8_irq          .byte ?
t8b_irq         .byte ?
flt_cut         .byte ?                 ; the filter: cutoff (high byte), its sweep,
flt_spd         .byte ?                 ; resonance << 4
flt_res         .byte ?
ch_ord_lo       .fill 3                 ; by channel: the order list,
ch_ord_hi       .fill 3
ch_ord_pos      .fill 3                 ; the next entry in it,
ch_pat_lo       .fill 3                 ; the next event of the pattern
ch_pat_hi       .fill 3
ch_trans        .fill 3
ch_ticks        .fill 3                 ; ticks left of the note
ch_dur          .fill 3                 ; the pattern's length
ch_ins          .fill 3
ch_note         .fill 3                 ; the note playing (transposed)
ch_gate         .fill 3
ch_live         .fill 3                 ; a note has started
ch_stop         .fill 3                 ; the tune is over
ch_wt           .fill 3                 ; wavetable step
ch_pw_lo        .fill 3                 ; pulse width and its sweep
ch_pw_hi        .fill 3
ch_pws          .fill 3
ch_vdel         .fill 3                 ; vibrato: delay, ticks to the turn,
ch_vcnt         .fill 3                 ; direction, offset, step
ch_vdir         .fill 3
ch_vacc_lo      .fill 3
ch_vacc_hi      .fill 3
ch_vamt_lo      .fill 3
ch_vamt_hi      .fill 3
ch_flt          .fill 3                 ; through the filter
sid_freq_lo     .fill 3                 ; the music's registers
sid_freq_hi     .fill 3
sid_ctrl        .fill 3
sid_ad          .fill 3
sid_sr          .fill 3
        .send vars
