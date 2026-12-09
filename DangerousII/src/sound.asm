; ---------------------------------------------------------------- sound
; Sound effects, stepped once per game loop (sound_update): the CPC version's player and
; its effects, unchanged, with the AY's registers turned into the SID's as they are
; written. Two voices:
;   voice 0: events - traps, sign-off, Miss, exit, scenes, jingles   -> SID voice 1
;   voice 1: small things - footsteps, the escalator, ticks, speech  -> SID voice 2
; and the AY's one noise generator (voice 0 has it first) -> SID voice 3.
; A new effect replaces whatever its voice was playing.
;
; An effect is a list of 6-byte steps ended by a 0:
;   .byte frames            how long the step lasts (1-255)
;   .byte <period, >period  AY tone period: 62500/period Hz; 0 = no tone
;   .byte slide             signed, added to the period every frame after the first
;   .byte noise             AY noise period 1 (hiss) - 31 (rumble); 0 = no noise
;   .byte volume            low nibble: volume 0-15; high nibble: frames per volume step
;                           down (0 = steady)
; A tone becomes a pulse wave at SID frequency 1064277/period (the AY's 1 MHz, the PAL
; SID's 985248 Hz); a volume, the sustain level of an envelope with no attack or decay to
; speak of (the SID's levels are linear, the AY's not: vol_level).

V_PTR           = 0             ; .word next step, 0 = silent
V_FRAMES        = 2             ; frames left in this step
V_PERIOD        = 3             ; .word
V_SLIDE         = 5
V_NOISE         = 6
V_VOL           = 7
V_RATE          = 8
V_COUNT         = 9

SID_CLOCK_K     = 1064277       ; SID frequency = SID_CLOCK_K / AY period
WAVE_PULSE      = $40
WAVE_NOISE      = $80

sound_init
        lda #0
        ldx #2*V_SIZE-1
-       sta snd_voice0,x
        dex
        bpl -
        ldx #$18                    ; the SID quiet
-       sta SID,x
        dex
        bpl -
        sta sid_gate
        sta sid_gate+1
        sta sid_gate+2
        sta sid_vol
        sta sid_vol+1
        sta sid_vol+2
        sta sid_own                 ; every voice the music's
        lda #$08                    ; pulse width 50%
        sta SID+3
        sta SID+7+3
        lda #$0f
        sta SID_VOLUME
        ; fall through: write the silent state

; Write both voices to the SID. With the music playing (mus_live) the effects share
; voice 3, voice 0's first; with it silent, voice 0's tone has SID voice 1, voice 1's
; voice 2 and the noise (voice 0's first) voice 3, as the CPC's AY had them.
sound_write
        lda mus_live
        beq +
        jmp _shared
+       ldx #0                      ; voice 0 -> SID voice 1
        ldy #0
        jsr _tone
        ldx #V_SIZE                 ; voice 1 -> SID voice 2
        ldy #7
        jsr _tone
        ldx #0                      ; the noise: voice 0's, else voice 1's
        lda snd_voice0+V_NOISE
        bne +
        ldx #V_SIZE
        lda snd_voice1+V_NOISE
+       tay
        lda noise_freq,y
        sta tmp4
        lda snd_voice0+V_NOISE,x
        beq +
        lda snd_voice0+V_VOL,x
+       tay
        lda vol_level,y
        ldx #2
        ldy #WAVE_NOISE
        jsr sid_level
        bcc +
        lda tmp4
        sta SID+14+1
        lda #0
        sta SID+14
+       rts
; X = voice offset, Y = SID register offset
_tone   sty tmp3
        lda snd_voice0+V_PERIOD,x
        ora snd_voice0+V_PERIOD+1,x
        beq _silent
        lda snd_voice0+V_PERIOD,x
        sta div_d
        lda snd_voice0+V_PERIOD+1,x
        sta div_d+1
        txa
        pha
        jsr period_freq
        pla
        tax
        ldy snd_voice0+V_VOL,x
        lda vol_level,y
        bne +
_silent lda #0
+       ldy tmp3
        ldx sid_index,y
        ldy #WAVE_PULSE
        jsr sid_level
        bcc +
        ldy tmp3
        lda div_q
        sta SID,y
        lda div_q+1
        sta SID+1,y
+       rts

; the music playing: voices 1 and 2 are the music's; voice 3 the effects'
_shared lda #0
        ldx #0
        jsr sid_level
        lda #0
        ldx #1
        jsr sid_level
        ldx #0                      ; voice 0 if it sounds, else voice 1
        jsr _sounds
        bne +
        ldx #V_SIZE
        jsr _sounds
        beq _quiet
+       lda snd_voice0+V_NOISE,x
        beq _ptone
        tay                         ; the noise (alone: the SID can't mix it with a tone)
        lda noise_freq,y
        sta tmp4
        ldy snd_voice0+V_VOL,x
        lda vol_level,y
        ldx #2
        ldy #WAVE_NOISE
        jsr sid_level
        bcc +
        lda tmp4
        sta SID+14+1
        lda #0
        sta SID+14
+       rts
_ptone  lda snd_voice0+V_PERIOD,x
        sta div_d
        lda snd_voice0+V_PERIOD+1,x
        sta div_d+1
        txa
        pha
        jsr period_freq
        pla
        tax
        ldy snd_voice0+V_VOL,x
        lda vol_level,y
        ldx #2
        ldy #WAVE_PULSE
        jsr sid_level
        bcc +
        lda div_q
        sta SID+14
        lda div_q+1
        sta SID+14+1
+       rts
_quiet  lda #0
        ldx #2
        jmp sid_level
; X = voice offset. Z clear if it sounds: a volume, and a tone or the noise.
_sounds lda snd_voice0+V_VOL,x
        beq +
        lda snd_voice0+V_PERIOD,x
        ora snd_voice0+V_PERIOD+1,x
        ora snd_voice0+V_NOISE,x
+       rts

; Sets SID voice X (0-2) to sustain level A (0 = off: the voice back to the music),
; waveform Y. Out: carry set if the effect has the voice (write its frequency).
sid_level
        sta snd_lvl
        sty tmp2
        lda sid_reg,x
        tay
        lda snd_lvl
        bne _on
        lda sid_own                 ; off: the gate down, the voice to the music
        and spr_bits,x
        beq +
        lda tmp2
        sta SID+4,y
        lda sid_own
        eor spr_bits,x
        sta sid_own
+       lda #0
        sta sid_gate,x
        sta sid_vol,x
        clc
        rts
_on     lda sid_own                 ; the voice is the effect's from now
        ora spr_bits,x
        sta sid_own
        lda snd_lvl
        asl a
        asl a
        asl a
        asl a
        sta SID+6,y                 ; sustain level, release 0
        lda #0
        sta SID+5,y                 ; attack 0, decay 0
        sta SID+2,y                 ; pulse width 50%
        lda #8
        sta SID+3,y
        lda sid_gate,x
        beq _gate
        lda snd_lvl                  ; louder than before: the envelope has to start again
        cmp sid_vol,x
        bcc _keep
        beq _keep
_gate   lda tmp2                    ; the gate down and up: a new note
        sta SID+4,y
        ora #1
        sta SID+4,y
        lda #1
        sta sid_gate,x
_keep   lda snd_lvl
        sta sid_vol,x
        sec
        rts

sid_reg         .byte 0, 7, 14
sid_index       .byte 0, 0, 0, 0, 0, 0, 0, 1    ; by register offset (0 or 7)

; In: div_d = AY period (1-4095). Out: div_q = SID_CLOCK_K / period, at most $ffff.
period_freq
        lda #<SID_CLOCK_K
        sta div_q
        lda #>SID_CLOCK_K
        sta div_q+1
        lda #`SID_CLOCK_K
        sta div_q+2
        lda #0
        sta div_r
        sta div_r+1
        ldx #24
-       asl div_q
        rol div_q+1
        rol div_q+2
        rol div_r
        rol div_r+1
        lda div_r
        sec
        sbc div_d
        tay
        lda div_r+1
        sbc div_d+1
        bcc +
        sta div_r+1
        sty div_r
        inc div_q
+       dex
        bne -
        lda div_q+2
        beq +
        lda #$ff
        sta div_q
        sta div_q+1
+       rts

; AY volume 0-15 -> SID sustain level 0-15 (the AY's steps are about 3 dB, a third of
; the SID's level each: 15 * 2^((v-15)/3), at least 1 for a non-zero volume)
vol_level       .byte 0, 1, 1, 1, 1, 1, 1, 1, 2, 3, 3, 4, 6, 7, 10, 15

; AY noise period 0-31 -> SID noise frequency (high byte)
noise_freq      .byte 0
                .for i = 1, i < 32, i += 1
                .byte 255 / i
                .endfor

; In: A/X = effect (low, high). sfx_play on voice 0, sfx_play_b on voice 1. Preserves Y.
sfx_play
        sta snd_voice0+V_PTR
        stx snd_voice0+V_PTR+1
        lda #0                      ; V_FRAMES 0: the first step loads on the next update
        sta snd_voice0+V_FRAMES
        rts
sfx_play_b
        sta snd_voice1+V_PTR
        stx snd_voice1+V_PTR+1
        lda #0
        sta snd_voice1+V_FRAMES
        rts

; Once per game loop.
sound_update
        ldx #0
        jsr voice_tick
        ldx #V_SIZE
        jsr voice_tick
        jmp sound_write

; In: X = voice offset (0 / V_SIZE).
voice_tick
        lda snd_voice0+V_PTR,x
        sta ptr3
        lda snd_voice0+V_PTR+1,x
        sta ptr3+1
        ora ptr3
        beq _silent
        lda snd_voice0+V_FRAMES,x
        bne _run
        ldy #0                      ; the next step
        lda (ptr3),y
        beq _ended
        sec
        sbc #1
        sta snd_voice0+V_FRAMES,x
        iny
        lda (ptr3),y
        sta snd_voice0+V_PERIOD,x
        iny
        lda (ptr3),y
        sta snd_voice0+V_PERIOD+1,x
        iny
        lda (ptr3),y
        sta snd_voice0+V_SLIDE,x
        iny
        lda (ptr3),y
        sta snd_voice0+V_NOISE,x
        iny
        lda (ptr3),y
        and #$0f
        sta snd_voice0+V_VOL,x
        lda (ptr3),y
        lsr a
        lsr a
        lsr a
        lsr a
        sta snd_voice0+V_RATE,x
        sta snd_voice0+V_COUNT,x
        lda ptr3
        clc
        adc #6
        sta snd_voice0+V_PTR,x
        lda ptr3+1
        adc #0
        sta snd_voice0+V_PTR+1,x
        rts
_run    dec snd_voice0+V_FRAMES,x
        lda snd_voice0+V_SLIDE,x
        beq _decay
        ldy #0                      ; the slide, sign-extended
        cmp #$80
        bcc +
        dey
+       clc
        adc snd_voice0+V_PERIOD,x
        sta snd_voice0+V_PERIOD,x
        tya
        adc snd_voice0+V_PERIOD+1,x
        and #$0f                    ; 12-bit period
        sta snd_voice0+V_PERIOD+1,x
_decay  lda snd_voice0+V_RATE,x
        beq _rts
        dec snd_voice0+V_COUNT,x
        bne _rts
        sta snd_voice0+V_COUNT,x
        lda snd_voice0+V_VOL,x
        beq _rts
        dec snd_voice0+V_VOL,x
_rts    rts
_ended  sta snd_voice0+V_PTR,x
        sta snd_voice0+V_PTR+1,x
_silent lda #0
        sta snd_voice0+V_VOL,x
        sta snd_voice0+V_NOISE,x
        sta snd_voice0+V_PERIOD,x
        sta snd_voice0+V_PERIOD+1,x
        rts

; A syllable of speech on voice 1, its pitch picked by A (any value): a 4-frame blip,
; sagging, built in snd_babble. sfx_babble_hi is Tasha on the phone. Preserves X... not.
sfx_babble_hi
        and #7
        ora #8
        bne +
sfx_babble
        and #7
+       asl a
        tay
        lda #4                      ; frames
        sta snd_babble
        lda babble_pitches,y        ; period
        sta snd_babble+1
        lda babble_pitches+1,y
        sta snd_babble+2
        lda #6                      ; slide: the pitch sags
        sta snd_babble+3
        lda #0                      ; no noise
        sta snd_babble+4
        sta snd_babble+6            ; end
        lda #$1a                    ; volume 10, down a step a frame
        sta snd_babble+5
        lda #<snd_babble
        ldx #>snd_babble
        jmp sfx_play_b

babble_pitches
        .word 180, 150, 210, 165, 240, 140, 195, 225
        .word 90, 75, 105, 82, 120, 70, 98, 112     ; (Tasha's)

trap_sfx_lo     ; by HZ_* type
        .byte <sfx_zap, <sfx_bite, <sfx_drown, <sfx_head, <sfx_cut, <sfx_impale, <sfx_squash
        .byte <sfx_fire, <sfx_ice, <sfx_poison, <sfx_suck, <sfx_catapult, <sfx_evidence
        .byte <sfx_evidence, <sfx_evidence, <sfx_evidence, <sfx_evidence, <sfx_evidence
        .byte <sfx_cork
trap_sfx_hi
        .byte >sfx_zap, >sfx_bite, >sfx_drown, >sfx_head, >sfx_cut, >sfx_impale, >sfx_squash
        .byte >sfx_fire, >sfx_ice, >sfx_poison, >sfx_suck, >sfx_catapult, >sfx_evidence
        .byte >sfx_evidence, >sfx_evidence, >sfx_evidence, >sfx_evidence, >sfx_evidence
        .byte >sfx_cork
trap_sfx_end
        .cerror trap_sfx_end-trap_sfx_hi != HZ_TYPE_COUNT, "one trap_sfx entry per HZ_* type"

; ---------------------------------------------------------------- effects
; (from the CPC version: the same AY periods and volumes; sound_write turns them into SID)
; Notes as periods: C3 477  G3 319  C4 239  E4 189  G4 159  A4 142  C5 119  E5 95
; G5 80  C6 60  E6 47  G6 40

; voice 1
sfx_flip                                ; Tasha's flip-flops: flip
        .byte 2, <0, >0, $00, 2, $0e
        .byte 3, <260, >260, $00, 0, $1b
        .byte 0
sfx_flop                                ; flop
        .byte 2, <0, >0, $00, 5, $0e
        .byte 3, <380, >380, $00, 0, $1b
        .byte 0
sfx_step
        .byte 2, <0, >0, $00, 3, $16
        .byte 0
sfx_hum
        .byte 3, <900, >900, $00, 0, $06
        .byte 0
sfx_tick
        .byte 2, <47, >47, $00, 0, $19
        .byte 0
sfx_jump
        .byte 8, <300, >300, $e4, 0, $1c  ; boing
        .byte 0
sfx_crowd
        .byte 12, <0, >0, $00, 9, $07
        .byte 12, <0, >0, $00, 8, $0a
        .byte 12, <0, >0, $00, 9, $0c
        .byte 70, <0, >0, $00, 8, $6c
        .byte 0

; voice 0: the inspection sheet
sfx_safe
        .byte 5, <119, >119, $00, 0, $1c
        .byte 5, <95, >95, $00, 0, $1c
        .byte 14, <80, >80, $00, 0, $2c
        .byte 0
sfx_miss
        .byte 10, <600, >600, $00, 0, $0e
        .byte 4, <0, >0, $00, 0, $00
        .byte 20, <640, >640, $04, 0, $2e
        .byte 0
sfx_already
        .byte 5, <300, >300, $00, 0, $1a
        .byte 0
sfx_locked
        .byte 4, <400, >400, $00, 0, $0b
        .byte 3, <0, >0, $00, 0, $00
        .byte 6, <420, >420, $00, 0, $1b
        .byte 0
sfx_exit
        .byte 4, <119, >119, $00, 0, $0c
        .byte 4, <95, >95, $00, 0, $0c
        .byte 4, <80, >80, $00, 0, $0c
        .byte 20, <60, >60, $00, 0, $2d
        .byte 0

; voice 0: traps, one per HZ_* type (trap_sfx), roughly following each vignette's beats
sfx_zap
        .byte 3, <40, >40, $00, 1, $0f     ; buzz...
        .byte 3, <70, >70, $00, 0, $0e
        .byte 3, <40, >40, $00, 1, $0f
        .byte 3, <70, >70, $00, 0, $0e
        .byte 3, <40, >40, $00, 1, $0f
        .byte 3, <70, >70, $00, 0, $0e
        .byte 3, <40, >40, $00, 1, $0f
        .byte 24, <0, >0, $00, 2, $2c     ; ...crackle
        .byte 0
sfx_bite
        .byte 3, <0, >0, $00, 6, $0f      ; snap
        .byte 5, <0, >0, $00, 0, $00
        .byte 3, <0, >0, $00, 6, $0f      ; snap
        .byte 5, <0, >0, $00, 0, $00
        .byte 3, <0, >0, $00, 6, $0f      ; snap
        .byte 6, <0, >0, $00, 0, $00
        .byte 14, <45, >45, $03, 0, $2e    ; yelp
        .byte 0
sfx_drown
        .byte 14, <0, >0, $00, 5, $2f     ; splash
        .byte 2, <120, >120, $f4, 0, $0b  ; bubbles
        .byte 4, <0, >0, $00, 0, $00
        .byte 2, <90, >90, $f7, 0, $0a
        .byte 3, <0, >0, $00, 0, $00
        .byte 2, <150, >150, $f4, 0, $0b
        .byte 5, <0, >0, $00, 0, $00
        .byte 2, <100, >100, $f6, 0, $0a
        .byte 3, <0, >0, $00, 0, $00
        .byte 2, <130, >130, $f4, 0, $0a
        .byte 18, <380, >380, $08, 0, $2c   ; glug
        .byte 0
sfx_head
        .byte 2, <0, >0, $00, 3, $0f      ; clonk
        .byte 16, <160, >160, $0e, 0, $1f  ; bonnng
        .byte 6, <0, >0, $00, 0, $00
        .byte 4, <45, >45, $00, 0, $09     ; tweet tweet
        .byte 4, <0, >0, $00, 0, $00
        .byte 4, <40, >40, $00, 0, $09
        .byte 4, <0, >0, $00, 0, $00
        .byte 4, <45, >45, $00, 0, $09
        .byte 4, <0, >0, $00, 0, $00
        .byte 4, <40, >40, $00, 0, $09
        .byte 0
sfx_cut
        .byte 10, <0, >0, $00, 12, $08    ; doors rush in
        .byte 3, <0, >0, $00, 1, $0f      ; slam
        .byte 24, <70, >70, $00, 0, $2d    ; clanng
        .byte 0
sfx_impale
        .byte 6, <0, >0, $00, 4, $0b      ; pfff
        .byte 4, <0, >0, $00, 0, $00
        .byte 20, <300, >300, $f3, 0, $1f ; boinng up
        .byte 0
sfx_squash
        .byte 18, <0, >0, $00, 31, $0c    ; walls rumble in
        .byte 6, <0, >0, $00, 20, $0f     ; crunch
        .byte 10, <0, >0, $00, 0, $00
        .byte 14, <260, >260, $f0, 0, $1d ; spring back
        .byte 0
sfx_fire
        .byte 30, <0, >0, $00, 28, $2f    ; whoomp
        .byte 2, <0, >0, $00, 4, $09      ; crackles
        .byte 4, <0, >0, $00, 0, $00
        .byte 2, <0, >0, $00, 6, $08
        .byte 3, <0, >0, $00, 0, $00
        .byte 2, <0, >0, $00, 4, $09
        .byte 5, <0, >0, $00, 0, $00
        .byte 2, <0, >0, $00, 5, $08
        .byte 0
sfx_ice
        .byte 3, <40, >40, $00, 0, $0b     ; frost shimmer
        .byte 3, <50, >50, $00, 0, $0a
        .byte 3, <36, >36, $00, 0, $0b
        .byte 3, <45, >45, $00, 0, $0a
        .byte 3, <33, >33, $00, 0, $0b
        .byte 14, <0, >0, $00, 0, $00
        .byte 4, <0, >0, $00, 2, $0f      ; crack
        .byte 3, <0, >0, $00, 0, $00
        .byte 10, <0, >0, $00, 3, $1e     ; shatter
        .byte 2, <30, >30, $00, 0, $0a     ; tinkle
        .byte 2, <38, >38, $00, 0, $09
        .byte 2, <27, >27, $00, 0, $08
        .byte 0
sfx_poison
        .byte 6, <200, >200, $00, 0, $0b    ; wobble
        .byte 6, <240, >240, $00, 0, $0b
        .byte 6, <200, >200, $00, 0, $0b
        .byte 6, <240, >240, $00, 0, $0b
        .byte 36, <160, >160, $06, 0, $3c   ; deflate
        .byte 0
sfx_suck
        .byte 30, <400, >400, $f5, 6, $0c ; vacuum winds up
        .byte 3, <0, >0, $00, 1, $0f      ; thwop
        .byte 20, <0, >0, $00, 0, $00
        .byte 24, <40, >40, $03, 0, $3c    ; falling whistle
        .byte 6, <0, >0, $00, 25, $1f     ; thud
        .byte 0
sfx_catapult
        .byte 6, <500, >500, $00, 0, $09    ; creak
        .byte 8, <300, >300, $e2, 0, $0f  ; sproing
        .byte 30, <30, >30, $02, 0, $3c    ; up... and down
        .byte 12, <0, >0, $00, 20, $1f    ; crash
        .byte 0
sfx_evidence
        .byte 4, <0, >0, $00, 2, $08      ; paper rustle
        .byte 3, <0, >0, $00, 0, $00
        .byte 4, <0, >0, $00, 2, $08
        .byte 6, <0, >0, $00, 0, $00
        .byte 6, <159, >159, $00, 0, $0c    ; ta-
        .byte 16, <119, >119, $00, 0, $2d   ; -daa
        .byte 0


sfx_curse                               ; dun, dun, dunnn
        .byte 6, <700, >700, $00, 0, $0d
        .byte 2, <0, >0, $00, 0, $00
        .byte 6, <700, >700, $00, 0, $0d
        .byte 2, <0, >0, $00, 0, $00
        .byte 45, <880, >880, $00, 0, $4f
        .byte 0
sfx_cork                                ; mmm...
        .byte 14, <600, >600, -12 & $ff, 0, $0b
        .byte 2, <0, >0, $00, 1, $0f    ; pop
sfx_fly                                 ; wheeee
        .byte 40, <60, >60, $04, 0, $0b
        .byte 0
sfx_lava                                ; tsss
        .byte 8, <0, >0, $00, 2, $1d
        .byte 8, <250, >250, -24 & $ff, 0, $1c
        .byte 0

; voice 0: scenes and screens
sfx_roll                                ; timbers
        .byte 25, <700, >700, $06, 0, $1c
        .byte 25, <850, >850, -5 & $ff, 0, $1b
        .byte 0
sfx_skis                                ; Mrs Eternia: swish
        .byte 3, <0, >0, $00, 3, $0a
        .byte 0
sfx_drum                                ; the conga: one, two, three...
        .byte 4, <380, >380, 20, 0, $1d
        .byte 0
sfx_hey                                 ; ...hey!
        .byte 2, <0, >0, $00, 4, $0d
        .byte 6, <142, >142, -3 & $ff, 0, $1d
        .byte 0
sfx_scold                               ; "Tha-NOS!"
        .byte 5, <150, >150, -4 & $ff, 0, $0e
        .byte 3, <0, >0, $00, 0, $00
        .byte 16, <110, >110, $03, 0, $2f
        .byte 0
sfx_snip
        .byte 2, <0, >0, $00, 1, $0f
        .byte 3, <0, >0, $00, 0, $00
        .byte 2, <0, >0, $00, 1, $0c
        .byte 0
sfx_thud
        .byte 8, <0, >0, $00, 26, $1f
        .byte 0
sfx_ring
        .byte 2, <45, >45, $00, 0, $0c     ; brrring...
        .byte 2, <38, >38, $00, 0, $0c
        .byte 2, <45, >45, $00, 0, $0c
        .byte 2, <38, >38, $00, 0, $0c
        .byte 2, <45, >45, $00, 0, $0c
        .byte 2, <38, >38, $00, 0, $0c
        .byte 2, <45, >45, $00, 0, $0c
        .byte 2, <38, >38, $00, 0, $0c
        .byte 10, <0, >0, $00, 0, $00
        .byte 2, <45, >45, $00, 0, $0c     ; ...brrring
        .byte 2, <38, >38, $00, 0, $0c
        .byte 2, <45, >45, $00, 0, $0c
        .byte 2, <38, >38, $00, 0, $0c
        .byte 2, <45, >45, $00, 0, $0c
        .byte 2, <38, >38, $00, 0, $0c
        .byte 2, <45, >45, $00, 0, $0c
        .byte 2, <38, >38, $00, 0, $0c
        .byte 0
sfx_throw
        .byte 2, <0, >0, $00, 2, $0c      ; grunt...
        .byte 8, <0, >0, $00, 6, $18      ; ...whoosh
        .byte 0
sfx_bonk
        .byte 2, <0, >0, $00, 2, $0f      ; bonk
        .byte 10, <200, >200, $10, 0, $1e
        .byte 0
sfx_powerdown
        .byte 30, <120, >120, $0c, 0, $2d     ; the hum of everything, dying
        .byte 0
sfx_click
        .byte 1, <0, >0, $00, 1, $0f      ; camera shutter
        .byte 2, <0, >0, $00, 0, $00
        .byte 2, <0, >0, $00, 3, $0c
        .byte 0
sfx_hangup
        .byte 2, <0, >0, $00, 1, $0c      ; click
        .byte 4, <0, >0, $00, 0, $00
        .byte 2, <0, >0, $00, 1, $0a
        .byte 0
