; ---------------------------------------------------------------- the fun team
; (Build Dangerous's workers: the labels still say so.)
; Many rooms have an entertainer (room data: after the nephew), pacing one floor, and
; everybody must join in. Whenever Thanos is on his floor he stops, raises something, then
; throws it along the floor: beach balls and half the frisbees at head height (duck),
; flip-flops and the other frisbees at the feet (jump). A hit costs half a hat and leaves
; him reeling. One thing in the air at a time.
;
; In some rooms the slot holds Don Mustachio instead (room data type 2): he paces the same
; way but doesn't throw - he puts traps back. Any disarmed trap he passes in a room no
; postcard has left yet is armed again ("It's traditional!") - though never in front of
; the inspector: with Thanos close by he just walks on.
; The entertainer (or Don Mustachio) is sprite 2, what he throws sprite 3.

WK_WINDUP       = 22            ; frames the tool is up before it flies: the warning
WK_PAUSE        = 40            ; frames before his first look, on entering the room
WK_REST         = 500           ; frames after a throw before the next: 10 s, plus up to 63
WK_LOOK         = 10            ; Thanos off his floor: look again this soon
WK_LINES        = 4
AF_WORKER       = AF_PEOPLE+13  ; idle (and walking A), tool up
AF_WORKER_STEP  = AF_PEOPLE+16  ; walking B
WK_OWNER        = 2             ; the room data's type byte: 1 a worker, 2 the owner
WK_PACE         = 14            ; frames per step: slower than Bambis
TOOL_GFX        = 0             ; small.png: beach ball, frisbee, flip-flop, two spin frames each
HIT_COST        = 1             ; energy units: half a hat
HIT_BORDER      = 10

; The tests poke this to 0 for scripts written without them.
workers_enabled .byte 1

; Per kind: first frame, row (0 head height, 1 feet), frames per cell.
pj_kinds
        .byte TOOL_GFX, 0, 3        ; beach ball
        .byte TOOL_GFX+2, 0, 2      ; frisbee, high
        .byte TOOL_GFX+2, 1, 2      ; frisbee, low
        .byte TOOL_GFX+4, 1, 3      ; flip-flop

worker_lines
        .byte STR_WORKER1, STR_WORKER2, STR_WORKER3, STR_WORKER4

; After a room is drawn: is there a worker in it?
worker_init
        lda #0
        sta wk_on
        sta pj_on
        sta wk_said
        sta wk_pose
        ldx #SP_WORKER
        jsr spr_hide
        ldx #SP_TOOL
        jsr spr_hide
        lda workers_enabled
        beq _rts
        jsr room_people
        ldy #0
        lda (ptr),y                 ; and the nephew
        beq +
        ldy #4
+       iny
        lda (ptr),y
        beq _rts
        sta wk_on
        ldx #0                      ; wk_x, wk_y, wk_min, wk_max
-       iny
        lda (ptr),y
        sta wk_x,x
        inx
        cpx #4
        bne -
        lda #0
        sta wk_dir
        sta wk_anim
        sta wk_timer+1
        lda #WK_PAUSE
        sta wk_timer
        sta wk_step
        jmp worker_draw
_rts    rts

worker_draw
        lda wk_on
        cmp #WK_OWNER
        bne _worker
        lda wk_anim                 ; the owner: idle and talking frames, in step
        clc
        adc #AF_OWNER_IDLE
        bne _frame
_worker lda wk_pose
        beq +
        lda #AF_WORKER+1            ; tool up
        bne _frame
+       lda wk_anim
        beq +
        lda #AF_WORKER_STEP
        bne _frame
+       lda #AF_WORKER
_frame  ldx wk_x
        stx col
        ldx wk_y
        stx row
        ldx #SP_WORKER
        jmp spr_place

; Every play frame, after the player.
worker_update
        lda pl_state                ; PS_WALK only: everyone waits for calls and vignettes
        beq +
        rts
+       lda pj_on
        beq +
        jsr pj_update
+       lda wk_on
        bne +
        rts
+       ldx siesta                  ; fast asleep
        beq +
        rts
+       cmp #WK_OWNER
        beq owner_update
        lda wk_pose                 ; walking, unless the tool is up
        bne +
        jsr worker_walk
+       lda wk_timer
        bne +
        dec wk_timer+1
+       dec wk_timer
        lda wk_timer
        ora wk_timer+1
        beq +
        rts
+       lda wk_pose
        beq +
        jmp worker_throw
+       lda #WK_LOOK
        sta wk_timer
        lda pj_on
        beq +
        rts
+       lda wk_y                    ; Thanos on his floor (or jumping on it)?
        sec
        sbc pl_y
        cmp #4
        bcc +
        rts
+       lda #WK_WINDUP              ; tool up
        sta wk_timer
        lda #1
        sta wk_pose
        jsr worker_draw
        lda wk_said                 ; a few words, once a visit
        beq +
        rts
+       lda #1
        sta wk_said
        ldx wk_line
        txa
        clc
        adc #1
        cmp #WK_LINES
        bcc +
        lda #0
+       sta wk_line
        lda worker_lines,x
        jmp caption_show

; The owner: a step now and then, and any trap he is standing at put back.
owner_update
        jsr worker_walk
        jsr near_worker             ; not with the inspector watching
        bcc +
        rts
+       jsr room_is_marked          ; signed off: too late for him
        beq +
        rts
+       lda room_hazards
        sta hz
        lda room_hazards+1
        sta hz+1
        ldy #0
        lda (hz),y
        bne +
        rts
+       sta cnt
        inc hz
        bne _loop
        inc hz+1
_loop   ldy #HZ_STATE
        lda (hz),y
        cmp #HZ_DISARMED
        bne _next
        ldy #HZ_TYPE
        lda (hz),y
        cmp #HZ_EVIDENCE            ; only traps
        bcs _next
        ldy #HZ_X                   ; under one of his two columns
        lda (hz),y
        sec
        sbc wk_x
        cmp #2
        bcs _next
        ldy #HZ_ROW                 ; from his knees to a hand's reach over his head
        lda wk_y
        clc
        adc #1
        sec
        sbc (hz),y
        cmp #5
        bcs _next
        ldy #HZ_STATE
        lda #HZ_ARMED
        sta (hz),y
        ldy #HZ_X
        lda (hz),y
        sta col
        iny
        lda (hz),y
        sta row
        jsr draw_cell               ; the tell is back
        jsr worker_draw
        lda #<sfx_locked
        ldx #>sfx_locked
        jsr sfx_play
        lda #STR_OWNER_REARM
        jmp caption_show
_next   lda hz
        clc
        adc #HZ_SIZE
        sta hz
        bcc +
        inc hz+1
+       dec cnt
        bne _loop
        rts

; A step along his beat every WK_PACE frames; at either end he turns round.
worker_walk
        dec wk_step
        beq +
        rts
+       lda #WK_PACE
        sta wk_step
        lda wk_x
        ldx wk_dir
        bne _left
        cmp wk_max
        bcs _turn
        inc wk_x
        jmp _anim
_left   cmp wk_min
        beq _turn
        bcc _turn
        dec wk_x
        jmp _anim
_turn   lda wk_dir
        eor #1
        sta wk_dir
_anim   lda wk_anim
        eor #1
        sta wk_anim
        jmp worker_draw

worker_throw
        lda #0
        sta wk_pose
        jsr worker_draw
        jsr rand                    ; then a long rest
        and #63
        clc
        adc #<WK_REST
        sta wk_timer
        lda #>WK_REST
        adc #0
        sta wk_timer+1
        lda pl_x                    ; towards Thanos, from beside him
        cmp wk_x                    ; carry clear: Thanos is to the left
        ldx wk_x
        dex
        lda #$ff
        bcc +
        inx
        inx
        inx
        lda #1
+       stx pj_x
        sta pj_dx
        jsr rand
        and #3
        sta tmp
        asl a
        adc tmp
        tax
        lda pj_kinds,x
        sta pj_gfx
        lda wk_y
        clc
        adc pj_kinds+1,x
        sta pj_row
        lda pj_kinds+2,x
        sta pj_speed
        sta pj_wait
        lda #1
        sta pj_on
        lda #<sfx_throw
        ldx #>sfx_throw
        jsr sfx_play
        jmp pj_enter

; The tool in flight: a cell every pj_speed frames, until a wall, the edge, or Thanos.
pj_update
        dec pj_wait
        beq +
        rts
+       lda pj_speed
        sta pj_wait
        lda pj_x
        clc
        adc pj_dx
        sta pj_x
        lda pj_spin
        eor #1
        sta pj_spin
pj_enter
        lda pj_x
        cmp #MAP_W
        bcs pj_gone
        sta col
        lda pj_row
        sta row
        jsr flags_at
        and #TILEF_SOLID
        bne pj_gone
        lda col                     ; Thanos's columns: his feet always count, his head
        sec                         ; unless he is ducking
        sbc pl_x
        cmp #2
        bcs _draw
        ldx pl_y
        inx
        cpx row
        beq pl_hit
        dex
        cpx row
        bne _draw
        lda pl_duck
        beq pl_hit
_draw   lda pj_spin
        clc
        adc pj_gfx
        adc #AF_SMALL
        ldx #SP_TOOL
        jmp spr_place

pl_hit
        lda #0
        sta pj_on
        ldx #SP_TOOL
        jsr spr_hide
pl_hurt
        lda #0
        sta pl_jump                 ; knocked out of a jump: he drops when he comes to
        lda #<sfx_bonk
        ldx #>sfx_bonk
        jsr sfx_play
        lda #HIT_COST
        jsr energy_lose
        lda #HIT_STUN
        sta pl_wait
        lda #RED
        jsr set_border
        lda #HIT_BORDER
        sta border_timer
        lda #STR_OUCH
        jmp caption_show

pj_gone
        lda #0
        sta pj_on
        ldx #SP_TOOL
        jmp spr_hide

; Out: carry if Thanos is within two cells of the worker each way.
near_worker
        lda pl_x
        sec
        sbc wk_x
        clc
        adc #2
        cmp #5
        bcs _far
        lda pl_y
        sec
        sbc wk_y
        clc
        adc #2
        cmp #5
        bcs _far
        sec
        rts
_far    clc
        rts
