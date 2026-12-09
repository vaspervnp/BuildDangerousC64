; ---------------------------------------------------------------- trap vignettes
; A vignette is a short script of full Thanos frames, a few seconds long. It starts
; with a .byte P_* (the particle this trap throws about: sparks, bubbles...), then
; 4-byte steps:
;   .byte frame + pattern  frame VF_* (or VF_NONE), plus P1/P2/P3: two particles around him
;   .byte frames to hold
;   .byte fx + extras      FX_* (the background recoloured: the room floods, fills with
;                          gas...), plus SHAKE (the screen jolts for the step), SND (the
;                          trap's sound again), and L1..L4 / R1..R3 (he is shoved sideways)
;   .byte dy               signed rows from where he stands
; or .byte VIG_SAY, STR_*: a caption, between steps. Terminated by VIG_END. Input is locked
; while it plays; when it ends the hazard is disarmed.
; On the C64 the frames are Thanos's sprite, the particles sprites 4 and 5.

VIG_END         = $ff
VIG_SAY         = $fe               ; then a STR_*: a caption, between steps
VF_NONE         = $3e               ; draw nothing: he is off screen / inside the vent

P1              = $40               ; particles beside him, left high and right low
P2              = $80               ; ... right high and left low
P3              = $c0               ; ... over his head

FX_NONE         = 0
FX_FLASH        = 1
FX_FIRE         = 2
FX_WATER        = 3
FX_GAS          = 4
FX_ICE          = 5
FX_DUST         = 6
SHAKE           = 8
SND             = 16
R1              = $20               ; dx, signed, in bits 5-7
R2              = $40
R3              = $60
L4              = $80
L3              = $a0
L2              = $c0
L1              = $e0

; Particles, in small.png after the thrown tools
P_SPARK         = 6
P_BUBBLE        = 7
P_FLAME         = 8
P_SMOKE         = 9
P_STAR          = 10
P_SHARD         = 11
P_SKULL         = 12
P_FEATHER       = 13

fx_colours      ; the background per FX_*
        .byte BLACK, WHITE, RED, BLUE, GREEN, CYAN, GREY

; Where the two particles of each pattern go: dx, dy, dx, dy from his top-left cell
particle_spots
        .char -1, 0, 2, 1
        .char 2, 0, -1, 1
        .char 0, -1, 1, -1

; Frames in vignettes.png
VF_ZAP_A        = 0                 ; lit up, hat blown off his head
VF_ZAP_B        = 1                 ; x-ray
VF_ZAP_C        = 2                 ; singed and smoking
VF_BITE_A       = 3
VF_BITE_B       = 4
VF_BITE_C       = 5                 ; bandaged ankle
VF_DROWN_A      = 6                 ; bubbles
VF_DROWN_B      = 7                 ; bobbing, rubber duck on the hat
VF_DROWN_C      = 8                 ; dripping
VF_HEAD_A       = 9                 ; lamp on the hat
VF_HEAD_B       = 10                ; accordion
VF_HEAD_C       = 11                ; stars
VF_CUT_A        = 12                ; doors slam
VF_CUT_B        = 13                ; two halves
VF_CUT_C        = 14                ; taped together
VF_IMP_A        = 15                ; sits down
VF_IMP_B        = 16                ; leaps
VF_IMP_C        = 17                ; plaster
VF_SQ_A         = 18                ; walls close in
VF_SQ_B         = 19                ; pancake
VF_SQ_C         = 20                ; springs back
VF_FIRE_A       = 21                ; fireball
VF_FIRE_B       = 22                ; briquette
VF_FIRE_C       = 23                ; smoking briquette
VF_ICE_A        = 24                ; ice block
VF_ICE_B        = 25                ; cracking
VF_ICE_C        = 26                ; shards
VF_POI_A        = 27                ; wobble left
VF_POI_B        = 28                ; wobble right
VF_POI_C        = 29                ; deflated
VF_SUCK_A       = 30                ; lifted
VF_SUCK_B       = 31                ; legs only
VF_UPSIDE_DOWN  = 32                ; spat out / falling back down
VF_CAT_A        = 33                ; crouch
VF_CAT_B        = 34                ; launched
VF_CAT_D        = 35                ; landed, plaster and feathers
VF_READ         = 36                ; reading the owner's papers
VF_PHONE        = 37                ; on the phone (not a trap: phone.asm)
VF_RIDE         = 38                ; riding the cork (a pair)

vig_electric
        .byte P_SPARK
        .byte VF_ZAP_A+P1, 3, FX_FLASH+SHAKE, 0
        .byte VF_ZAP_B+P2, 3, FX_NONE, 0
        .byte VF_ZAP_A+P3, 3, FX_FLASH, 0
        .byte VF_ZAP_B+P1, 3, FX_NONE+SHAKE, 0
        .byte VF_ZAP_A+P2, 3, FX_FLASH, 0
        .byte VF_ZAP_B+P3, 3, FX_NONE, 0
        .byte VF_ZAP_A+P1, 3, FX_FLASH+SND+SHAKE, 0     ; and again
        .byte VF_ZAP_B+P2, 3, FX_NONE, 0
        .byte VF_ZAP_A+P3, 3, FX_FLASH, 0
        .byte VF_ZAP_B+P1, 3, FX_NONE+SHAKE, 0
        .byte VF_ZAP_A+P2, 3, FX_FLASH, 0
        .byte VF_ZAP_B, 8, FX_NONE, 0
        .byte VF_ZAP_C+P3, 12, FX_NONE, 0               ; sparks still coming off the hat
        .byte VF_ZAP_C, 12, FX_NONE, 0
        .byte VF_ZAP_C+P3, 12, FX_NONE, 0
        .byte VF_ZAP_C, 40, FX_NONE, 0
        .byte VIG_END

vig_bite
        .byte P_STAR
        .byte VF_BITE_A+P1, 3, FX_NONE, 0
        .byte VF_BITE_B+P2, 3, FX_NONE+SHAKE, 0
        .byte VF_BITE_A+P3, 3, FX_NONE, 255
        .byte VF_BITE_B+P1, 3, FX_NONE+L1, 0
        .byte VF_BITE_A+P2, 3, FX_NONE+SND, 255
        .byte VF_BITE_B+P3, 3, FX_NONE+R1, 0
        .byte VF_BITE_A+P1, 3, FX_NONE+SHAKE, 0
        .byte VF_BITE_B+P2, 3, FX_NONE, 255
        .byte VF_BITE_A+P3, 3, FX_NONE+L1, 0
        .byte VF_BITE_B+P1, 3, FX_NONE, 0
        .byte VF_BITE_A+P2, 3, FX_NONE+R1, 255
        .byte VF_BITE_B, 6, FX_NONE, 0
        .byte VF_BITE_C, 14, FX_NONE, 0                 ; hopping on the good foot
        .byte VF_BITE_C, 4, FX_NONE, 255
        .byte VF_BITE_C, 14, FX_NONE, 0
        .byte VF_BITE_C, 4, FX_NONE, 255
        .byte VF_BITE_C, 40, FX_NONE, 0
        .byte VIG_END

vig_drown
        .byte P_BUBBLE
        .byte VF_DROWN_A+P1, 6, FX_WATER, 0
        .byte VF_DROWN_A+P2, 6, FX_WATER, 0
        .byte VF_DROWN_B+P3, 6, FX_WATER, 255
        .byte VF_DROWN_B+P1, 6, FX_WATER, 0
        .byte VF_DROWN_A+P2, 6, FX_WATER+SND, 0
        .byte VF_DROWN_A+P3, 6, FX_WATER, 0
        .byte VF_DROWN_B+P1, 6, FX_WATER, 255
        .byte VF_DROWN_B+P2, 6, FX_WATER, 0
        .byte VF_DROWN_A+P3, 6, FX_WATER, 0
        .byte VF_DROWN_B+P3, 10, FX_WATER, 255
        .byte VF_DROWN_C, 10, FX_NONE, 0
        .byte VF_DROWN_C+P1, 8, FX_NONE, 0              ; the last of the bubbles
        .byte VF_DROWN_C, 40, FX_NONE, 0
        .byte VIG_END

vig_head
        .byte P_STAR
        .byte VF_HEAD_A, 6, FX_NONE, 0
        .byte VF_HEAD_B, 2, FX_DUST+SHAKE, 0
        .byte VF_HEAD_B, 3, FX_NONE+SHAKE, 0
        .byte VF_HEAD_B, 12, FX_NONE, 0
        .byte VF_HEAD_C+P1, 6, FX_NONE, 0               ; stars going round
        .byte VF_HEAD_C+P3, 6, FX_NONE+R1, 0
        .byte VF_HEAD_C+P2, 6, FX_NONE, 0
        .byte VF_HEAD_C+P3, 6, FX_NONE+L1, 0
        .byte VF_HEAD_C+P1, 6, FX_NONE, 0
        .byte VF_HEAD_C+P3, 6, FX_NONE+R1, 0
        .byte VF_HEAD_C+P2, 6, FX_NONE, 0
        .byte VF_HEAD_C+P3, 6, FX_NONE, 0
        .byte VF_HEAD_C, 40, FX_NONE, 0
        .byte VIG_END

vig_cut
        .byte P_SMOKE
        .byte VF_CUT_A, 3, FX_DUST+SHAKE, 0
        .byte VF_CUT_A+P1, 3, FX_NONE+SHAKE, 0
        .byte VF_CUT_B+P2, 6, FX_NONE, 0
        .byte VF_CUT_B, 20, FX_NONE, 0
        .byte VF_CUT_B, 6, FX_NONE+R1, 0                ; the halves wobble
        .byte VF_CUT_B, 6, FX_NONE, 0
        .byte VF_CUT_B, 6, FX_NONE+L1, 0
        .byte VF_CUT_B, 10, FX_NONE, 0
        .byte VF_CUT_C+P3, 8, FX_NONE+SND, 0            ; taped back together
        .byte VF_CUT_C, 12, FX_NONE, 0
        .byte VF_CUT_C+P3, 8, FX_NONE, 0
        .byte VF_CUT_C, 40, FX_NONE, 0
        .byte VIG_END

vig_impale
        .byte P_FEATHER
        .byte VF_IMP_A, 10, FX_NONE, 0
        .byte VF_IMP_A+P1, 3, FX_NONE+SHAKE, 0
        .byte VF_IMP_B+P2, 3, FX_NONE, 255
        .byte VF_IMP_B+P3, 3, FX_NONE, 254
        .byte VF_IMP_B+P1, 3, FX_NONE, 253
        .byte VF_IMP_B+P2, 5, FX_NONE, 253
        .byte VF_IMP_B+P3, 3, FX_NONE, 254
        .byte VF_IMP_B+P1, 3, FX_NONE, 255
        .byte VF_IMP_A+P2, 3, FX_NONE+SHAKE, 0
        .byte VF_IMP_C+P3, 12, FX_NONE, 0               ; feathers settling
        .byte VF_IMP_C+P1, 10, FX_NONE, 0
        .byte VF_IMP_C+P2, 10, FX_NONE, 0
        .byte VF_IMP_C, 40, FX_NONE, 0
        .byte VIG_END

vig_squash
        .byte P_SMOKE
        .byte VF_SQ_A, 8, FX_NONE, 0
        .byte VF_SQ_A, 4, FX_NONE+SHAKE, 0
        .byte VF_SQ_B+P1, 2, FX_DUST+SHAKE, 0
        .byte VF_SQ_B+P2, 3, FX_NONE+SHAKE, 0
        .byte VF_SQ_B, 18, FX_NONE, 0
        .byte VF_SQ_C, 4, FX_NONE+SND, 255               ; boing...
        .byte VF_SQ_B, 3, FX_NONE, 0
        .byte VF_SQ_C, 4, FX_NONE, 255
        .byte VF_SQ_B, 3, FX_NONE, 0
        .byte VF_SQ_C, 6, FX_NONE, 254
        .byte VF_SQ_C+P3, 10, FX_NONE, 0
        .byte VF_SQ_C, 40, FX_NONE, 0
        .byte VIG_END

vig_fire
        .byte P_FLAME
        .byte VF_FIRE_A+P1, 3, FX_FIRE+SHAKE, 0
        .byte VF_FIRE_A+P2, 3, FX_FLASH, 0
        .byte VF_FIRE_A+P3, 3, FX_FIRE+SHAKE, 0
        .byte VF_FIRE_A+P1, 3, FX_FLASH, 0
        .byte VF_FIRE_A+P2, 3, FX_FIRE, 0
        .byte VF_FIRE_A+P3, 3, FX_FLASH+SND, 0
        .byte VF_FIRE_A+P1, 3, FX_FIRE, 0
        .byte VF_FIRE_A+P2, 3, FX_FLASH, 0
        .byte VF_FIRE_B+P3, 8, FX_FIRE, 0
        .byte VF_FIRE_B+P1, 8, FX_NONE, 0
        .byte VF_FIRE_B+P3, 8, FX_NONE, 0
        .byte VF_FIRE_C+P3, 10, FX_NONE, 0              ; still smouldering
        .byte VF_FIRE_C, 10, FX_NONE, 0
        .byte VF_FIRE_C+P3, 10, FX_NONE, 0
        .byte VF_FIRE_C, 40, FX_NONE, 0
        .byte VIG_END

vig_ice
        .byte P_SHARD
        .byte VF_ICE_A+P1, 6, FX_ICE, 0
        .byte VF_ICE_A+P2, 6, FX_ICE, 0
        .byte VF_ICE_A, 20, FX_ICE, 0
        .byte VF_ICE_B, 6, FX_ICE+SHAKE, 0
        .byte VF_ICE_B, 10, FX_ICE, 0
        .byte VF_ICE_B, 4, FX_ICE+SHAKE+SND, 0
        .byte VF_ICE_C+P1, 4, FX_FLASH, 0               ; shards everywhere
        .byte VF_ICE_C+P2, 4, FX_NONE, 0
        .byte VF_ICE_C+P3, 4, FX_NONE, 0
        .byte VF_ICE_C+P1, 4, FX_NONE, 0
        .byte VF_ICE_C, 8, FX_NONE, 0
        .byte VF_ICE_C, 3, FX_NONE+R1, 0                ; shivering
        .byte VF_ICE_C, 3, FX_NONE, 0
        .byte VF_ICE_C, 3, FX_NONE+L1, 0
        .byte VF_ICE_C, 3, FX_NONE, 0
        .byte VF_ICE_C, 3, FX_NONE+R1, 0
        .byte VF_ICE_C, 40, FX_NONE, 0
        .byte VIG_END

vig_poison
        .byte P_SKULL
        .byte VF_POI_A+P3, 5, FX_GAS, 0
        .byte VF_POI_B+P1, 5, FX_GAS, 0
        .byte VF_POI_A, 5, FX_GAS+L1, 0
        .byte VF_POI_B+P3, 5, FX_GAS+R1, 0
        .byte VF_POI_A+P2, 5, FX_GAS, 0
        .byte VF_POI_B, 5, FX_GAS+R1, 0
        .byte VF_POI_A+P3, 5, FX_GAS+SND, 0
        .byte VF_POI_B+P1, 5, FX_GAS+L1, 0
        .byte VF_POI_A, 5, FX_GAS, 0
        .byte VF_POI_C+P3, 10, FX_GAS, 0
        .byte VF_POI_C, 10, FX_NONE, 0
        .byte VF_POI_C+P3, 10, FX_NONE, 0
        .byte VF_POI_C, 40, FX_NONE, 0
        .byte VIG_END

vig_suck
        .byte P_SMOKE
        .byte VF_SUCK_A+P1, 4, FX_NONE, 0
        .byte VF_SUCK_A+P2, 4, FX_NONE+SHAKE, 255
        .byte VF_SUCK_B+P3, 4, FX_NONE, 254
        .byte VF_NONE, 30, FX_NONE, 0                   ; somewhere in the ducts
        .byte VF_NONE, 4, FX_NONE+SHAKE, 0
        .byte VF_NONE, 8, FX_NONE, 0
        .byte VF_NONE, 4, FX_NONE+SHAKE+SND, 0
        .byte VF_UPSIDE_DOWN+P3, 3, FX_DUST, 253         ; spat out
        .byte VF_UPSIDE_DOWN, 3, FX_NONE, 254
        .byte VF_UPSIDE_DOWN, 3, FX_NONE, 255
        .byte VF_UPSIDE_DOWN+P1, 3, FX_DUST+SHAKE, 0
        .byte VF_UPSIDE_DOWN+P2, 20, FX_NONE, 0
        .byte VF_UPSIDE_DOWN, 30, FX_NONE, 0
        .byte VIG_END

vig_catapult                       ; up through every floor above, then back down
        .byte P_STAR
        .byte VF_CAT_A, 8, FX_NONE, 0
        .byte VF_CAT_A, 4, FX_NONE+SHAKE, 0
        .byte VF_CAT_B, 2, FX_NONE, 253
        .byte VF_CAT_B, 2, FX_NONE, 250
        .byte VF_CAT_B, 2, FX_NONE, 247
        .byte VF_CAT_B, 2, FX_NONE, 244
        .byte VF_CAT_B, 2, FX_NONE, 241
        .byte VF_CAT_B, 2, FX_NONE, 237
        .byte VF_NONE, 25, FX_NONE, 0
        .byte VF_UPSIDE_DOWN, 2, FX_NONE, 237
        .byte VF_UPSIDE_DOWN, 2, FX_NONE, 241
        .byte VF_UPSIDE_DOWN, 2, FX_NONE, 245
        .byte VF_UPSIDE_DOWN, 2, FX_NONE, 249
        .byte VF_UPSIDE_DOWN, 2, FX_NONE, 253
        .byte VF_CAT_D+P1, 3, FX_DUST+SHAKE+SND, 0
        .byte VF_CAT_D+P2, 4, FX_NONE+SHAKE, 0
        .byte VF_CAT_D+P3, 8, FX_NONE, 0                ; seeing stars
        .byte VF_CAT_D+P1, 8, FX_NONE, 0
        .byte VF_CAT_D+P3, 8, FX_NONE, 0
        .byte VF_CAT_D+P2, 8, FX_NONE, 0
        .byte VF_CAT_D, 40, FX_NONE, 0
        .byte VIG_END

vig_evidence
        .byte 0
        .byte VF_READ, 50, FX_NONE, 0
        .byte VIG_END

vig_share                           ; thirteen seconds of it
        .byte 0
        .byte VF_READ, 210, FX_NONE, 0
        .byte VIG_SAY, STR_SHARE_2
        .byte VF_POI_A, 100, FX_NONE, 0
        .byte VF_POI_B, 120, FX_NONE, 0
        .byte VIG_SAY, STR_SHARE_3
        .byte VF_POI_C, 215, FX_NONE, 0
        .byte VIG_END

vig_old                             ; what it says on it, and in the small print
        .byte 0
        .byte VF_READ, 100, FX_NONE, 0
        .byte VIG_SAY, STR_OLD_SMALL
        .byte VF_READ, 120, FX_NONE, 0
        .byte VIG_END

vig_cork                            ; he sits down, as he would on anything
        .byte P_STAR
        .byte VF_IMP_A, 60, FX_NONE, 0
        .byte VF_IMP_A, 4, FX_NONE+SHAKE, 0
        .byte VF_IMP_A, 20, FX_NONE, 0
        .byte VF_IMP_A, 4, FX_FIRE+SHAKE, 0
        .byte VF_IMP_A, 12, FX_NONE, 0
        .byte VF_IMP_A, 4, FX_FIRE+SHAKE, 0
        .byte VF_IMP_A, 4, FX_NONE, 0
        .byte VF_RIDE+P1, 3, FX_FLASH+SHAKE+SND, 0      ; pop
        .byte VF_RIDE+P2, 3, FX_FIRE+SHAKE, 256-2
        .byte VF_RIDE+1, 3, FX_FLASH, 256-5
        .byte VF_RIDE, 3, FX_FIRE+SHAKE, 256-8
        .byte VF_RIDE+1, 3, FX_FLASH, 256-11
        .byte VF_NONE, 4, FX_FIRE+SHAKE, 0
        .byte VF_NONE, 4, FX_FLASH, 0
        .byte VF_NONE, 4, FX_FIRE+SHAKE, 0
        .byte VF_NONE, 40, FX_FIRE, 0
        .byte VIG_END

; In: hz = hazard entry. Charges the energy, shows the caption, starts the script.
vig_start
        jsr sense_hide              ; the "?" first
        lda hz
        sta vig_hazard
        lda hz+1
        sta vig_hazard+1
        ldy #HZ_TYPE
        lda (hz),y
        jsr work_noticed            ; did anyone see that?
        lda vig_hazard
        sta hz
        lda vig_hazard+1
        sta hz+1
        jsr vig_sound
        ldy #HZ_TYPE
        lda (hz),y
        tax
        lda hz_vig_lo,x
        sta ptr
        lda hz_vig_hi,x
        sta ptr+1
        ldy #0
        lda (ptr),y                 ; the script's particle
        sta vig_particle
        lda ptr
        clc
        adc #1
        sta vig_ptr
        lda ptr+1
        adc #0
        sta vig_ptr+1
        lda hz_cap_tab,x
        pha
        lda hz_cost,x
        jsr energy_lose
        pla
        ldy #HZ_TYPE
        ldx vig_hazard
        stx hz
        ldx vig_hazard+1
        stx hz+1
        jsr hz_caption
        jsr caption_show
        lda pl_x
        sta vig_col
        lda pl_y
        sta vig_row
        lda #$ff
        sta vig_spots+1             ; no particles yet
        sta vig_spots+3
        lda #0
        sta vig_timer
        lda #PS_VIGNETTE
        sta pl_state
        rts

; The hazard's own sound (vig_hazard's type).
vig_sound
        lda vig_hazard
        sta ptr
        lda vig_hazard+1
        sta ptr+1
        ldy #HZ_TYPE
        lda (ptr),y
        tay
        lda trap_sfx_lo,y
        ldx trap_sfx_hi,y
        jmp sfx_play

vig_update
        lda vig_timer
        beq _step
        dec vig_timer
        rts
_step   lda vig_ptr
        sta ptr
        lda vig_ptr+1
        sta ptr+1
        ldy #0
        lda (ptr),y
        cmp #VIG_END
        bne +
        jmp _done
+       cmp #VIG_SAY
        bne _frame
        iny
        lda (ptr),y
        pha
        lda ptr
        clc
        adc #2
        sta vig_ptr
        lda ptr+1
        adc #0
        sta vig_ptr+1
        pla
        jsr caption_show
        jmp _step
_frame  sta vf_frame                ; frame + pattern
        iny
        lda (ptr),y
        sta vig_timer
        iny
        lda (ptr),y
        sta vf_fx                   ; fx + extras
        iny
        lda (ptr),y
        sta vf_dy
        lda ptr
        clc
        adc #4
        sta vig_ptr
        lda ptr+1
        adc #0
        sta vig_ptr+1
        lda vf_fx
        and #7
        jsr set_fx
        jsr vig_erase
        lda vf_fx
        and #SHAKE
        jsr vig_shake
        lda vf_fx
        and #SND
        beq +
        jsr vig_sound
+       lda vf_fx                   ; dx: bits 5-7, signed
        ldx #5
-       cmp #$80
        ror a
        dex
        bne -
        clc
        adc pl_x
        cmp #MAP_W-1                ; kept on screen
        bcc +
        lda pl_x
+       sta vig_col
        lda pl_y                    ; row = pl_y + dy, kept below the HUD
        clc
        adc vf_dy
        cmp #HUD_ROWS
        bcc _clamp
        cmp #$80
        bcc _row
_clamp  lda #HUD_ROWS
_row    sta vig_row
        lda vf_frame
        and #$3f
        cmp #VF_NONE
        beq _particles
        clc
        adc #AF_VIGNETTE
        ldx vig_col
        stx col
        ldx vig_row
        stx row
        ldx #SP_THANOS
        jsr spr_place
_particles                          ; two particles where the pattern puts them
        lda cg_on                   ; (not with the conga about: theirs are its sprites)
        cmp #CG_DANCING
        beq _rts
        lda vf_frame
        rol a
        rol a
        rol a
        and #3
        beq _rts
        sec
        sbc #1
        asl a
        asl a
        tay                         ; Y -> particle_spots
        ldx #0                      ; X: the spot (0, 2)
_spot   lda vig_col
        clc
        adc particle_spots,y
        cmp #MAP_W
        bcs _skip
        sta col
        lda vig_row
        clc
        adc particle_spots+1,y
        cmp #HUD_ROWS
        bcc _skip
        cmp #MAP_H
        bcs _skip
        sta row
        sta vig_spots+1,x
        lda col
        sta vig_spots,x
        sty tmp
        stx tmp2
        txa
        lsr a
        adc #SP_PART1
        tax
        lda vig_particle
        clc
        adc #AF_SMALL
        jsr spr_place
        ldy tmp
        ldx tmp2
_skip   iny
        iny
        inx
        inx
        cpx #4
        bne _spot
_rts    rts

_done   lda #0
        jsr set_fx
        lda #0
        jsr vig_shake
        jsr vig_erase
        lda vig_hazard
        sta hz
        lda vig_hazard+1
        sta hz+1
        ldy #HZ_STATE
        lda #HZ_DISARMED
        sta (hz),y
        ldy #HZ_X
        lda (hz),y
        sta col
        iny
        lda (hz),y
        sta row
        jsr draw_cell
        lda vig_hazard
        sta hz
        lda vig_hazard+1
        sta hz+1
        ldy #HZ_TYPE
        lda (hz),y
        cmp #HZ_EVIDENCE
        bcc _score
        bne _alibi
        sta evidence                ; non-zero: found
        lda #<SCORE_EVIDENCE
        ldx #>SCORE_EVIDENCE
        bne _add
_alibi  cmp #HZ_CORK
        beq _cork
        cmp #HZ_OLD
        bcs _old
        inc alibi                   ; an ice cream (the timeshare's gift is one too)
        sta hint_alibi              ; (non-zero) he knows about them now
        jsr hud_draw_alibi
        jmp _score
_cork   lda #PS_DONE                ; and away
        sta pl_state
        rts
_old    lda #<CURSE_OLD
        ldx #>CURSE_OLD
        jsr curse_start
_score  lda #<SCORE_DISARM
        ldx #>SCORE_DISARM
_add    jsr score_add
        lda #PS_WALK
        sta pl_state
        jsr player_draw
        lda vig_hazard
        sta hz
        lda vig_hazard+1
        sta hz+1
        jsr avalanche
        jmp work_outcome

; Take off the last vignette frame and its particles.
vig_erase
        ldx #SP_THANOS
        jsr spr_hide
        lda cg_on                   ; (the conga's dancers have the particles' sprites)
        cmp #CG_DANCING
        beq +
        ldx #SP_PART1
        jsr spr_hide
        ldx #SP_PART2
        jsr spr_hide
+       lda #$ff                    ; done with them
        sta vig_spots+1
        sta vig_spots+3
        rts

; In: A = FX_*. Sets the background to that effect's colour.
set_fx
        tax
        lda fx_colours,x
        jmp set_pen0
