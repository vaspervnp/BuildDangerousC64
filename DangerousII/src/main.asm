; =============================================================================
; Dangerous II: Relax Dangerous - Commodore 64 (PAL)
; The C64 version of the Amstrad CPC game (../../BuildDangerousCPC/DangerousII): Build
; Dangerous's engine, on holiday. The same rules, frame for frame, on the C64's hardware: a multicolour character screen (a room is 40 x 23
; characters, one per CPC tile), hardware sprites for everyone who moves, the SID.
;
; Memory:
;   $0002-$00ff   zero page (vars.inc)
;   $0200-$07ff   variables, the room map (vars.inc)
;   $0801-$bfff   BASIC stub, code, data
;   $c000-$c3ff   screen (VIC bank 3), sprite pointers at $c3f8
;   $c800-$cfff   the character set (tiles, font, hazards, double-size text)
;   $d000-       sprite frames (under the I/O and the KERNAL, which are out: $01 = $35),
;                 then the music (from $e000 on: the CPU reads it with the I/O in)
;   $fffa-$ffff   the vectors
; =============================================================================

        .include "hw.inc"
        .include "const.inc"
        .include "vars.inc"

; ---------------------------------------------------------------------------
; BASIC stub: 2026 SYS <start>
; ---------------------------------------------------------------------------
        * = $0801
        .word (+), 2026
        .null $9e, format("%d", start)
+       .word 0

start
        sei
        cld
        ldx #$ff
        txs
        lda #$7f                        ; no CIA interrupts: the raster IRQ counts frames
        sta CIA1_ICR
        sta CIA2_ICR
        lda CIA1_ICR
        lda CIA2_ICR
        lda #0
        sta VIC_IRQ_MASK
        sta VIC_SPR_ENA
        sta VIC_CTRL1                   ; the screen off while it is set up
        lda #$35                        ; the ROMs out, the I/O in
        sta $01
        lda #<irq_frame
        sta IRQ_VEC
        lda #>irq_frame
        sta IRQ_VEC+1
        lda #<nmi
        sta NMI_VEC
        lda #>nmi
        sta NMI_VEC+1

        lda #0                          ; variables start zeroed
        ldx #2
-       sta 0,x
        inx
        bne -
        ldx #0
-       sta $0200,x
        sta $0300,x
        sta $0400,x
        sta $0500,x
        sta $0600,x
        sta $0700,x
        inx
        bne -
        lda test_mode                   ; (the tests set it before the first frame)
        sta test_on
        lda #$e1                        ; xorshift needs a non-zero seed: the CPC's #ace1
        sta rnd_seed
        lda #$ac
        sta rnd_seed+1
        jsr video_init
        jsr sound_init
        lda #TUNE_NONE                  ; no music yet, and on
        sta snd_want
        sta snd_tune
        lda #1
        sta ch_stop
        sta ch_stop+1
        sta ch_stop+2
        sta mus_on
        lda #LANG_EN                    ; English until L is pressed in the menu
        sta lang
        sta keys
        jsr title_show
        jsr irq_init
        cli

main_loop
        jsr wait_vbl
        jsr input_read
        jsr music_key
        jsr sound_update
        jsr rand                        ; keep the generator moving: player timing seeds it
        lda game_state
        cmp #GS_PLAY
        beq _play
        cmp #GS_RESULTS
        beq _results
        cmp #GS_TITLE
        beq _title
        cmp #GS_END
        beq _end
        jsr hud_update                  ; an outdoor scene: Fire skips it
        lda keys_new
        and #KEY_FIRE
        bne _scene_fire
_scene  jsr scene_update
        bcc main_loop
_scene_end
        jsr scene_finish
        jmp main_loop
_scene_fire
        lda fin_step                    ; or, in the finale, hurries it along
        beq _scene_end
        lda #0
        sta scene_wait
        beq _scene
_play   lda keys_new
        and #KEY_PAUSE
        beq +
        jsr pause_toggle
+       lda paused
        bne main_loop                   ; paused: everything waits, the clock too
        jsr siesta_update
        jsr roll_update
        jsr curse_update
        jsr player_update
        jsr nephew_update
        jsr worker_update
        jsr tasha_update
        jsr conga_update
        jsr hint_update
        jsr sense_update
        jsr hud_update
        jsr play_update
        jmp main_loop
_results
        jsr outcome_update
        jmp main_loop
_title  jsr title_update
        jmp main_loop
_end    jsr end_update
        jmp main_loop

nmi     rti                             ; RESTORE does nothing

; the tests poke these before the first frame
boot_campaign   .word campaign_main     ; the campaign Fire on the title starts
test_mode       .byte 0                 ; 1: input from test_kb / test_jf, not the hardware
test_on         .byte 0
test_kb         .byte 0                 ; KEY_* held
test_jf         .byte 0                 ; joystick fires held: bit 0 fire 1, bit 1 fire 2

; ---------------------------------------------------------------------------
        .include "video.asm"
        .include "input.asm"
        .include "tiles.asm"
        .include "room.asm"
        .include "building.asm"
        .include "hazards.asm"
        .include "vignette.asm"
        .include "player.asm"
        .include "text.asm"
        .include "hud.asm"
        .include "outcome.asm"
        .include "scene.asm"
        .include "campaign.asm"
        .include "sound.asm"
        .include "phone.asm"
        .include "nephew.asm"
        .include "workers.asm"
        .include "hints.asm"
        .include "sense.asm"
        .include "siesta.asm"
        .include "roll.asm"
        .include "conga.asm"
        .include "curse.asm"
        .include "tasha.asm"
        .include "finale.asm"
        .include "music.asm"
code_end

; --- data ---------------------------------------------------------------------
        .include "../build/strings.asm"
        .include "../build/gfx.asm"
; Generated from assets/buildings/*.txt. Room data stays in RAM: hazard states are
; written into it.
        .include "../build/bld_airport.asm"
        .include "../build/bld_ship.asm"
        .include "../build/bld_hotel.asm"
        .include "../build/bld_tomb.asm"
        .include "../build/bld_ski.asm"
        .include "../build/bld_volcano.asm"
        .include "../build/bld_gallery.asm"
        .include "../build/room_outdoor.asm"
        .include "../build/room_outdoor_ship.asm"
        .include "../build/room_outdoor_tomb.asm"
        .include "../build/room_outdoor_ski.asm"
        .include "../build/room_outdoor_volcano.asm"
        .include "../build/title.asm"
data_end
        .cerror data_end > SCREEN, "the program runs into the screen at $c000"

; --- from $d000: unpacked there at boot (src/unpack.asm) -------------------------
; The sprite frames (the VIC reads them under the I/O), then what fits above them: the
; music (read with the I/O in, from $e000 on).
        * = SPRITES
high_start
        .include "../build/sprites.asm"
        .if * < $e000
        * = $e000                       ; (the CPU can't read what's under the I/O)
        .endif
        .include "../build/music.asm"
high_end
        .cerror high_end > $fffa, "the high part runs into the vectors"
