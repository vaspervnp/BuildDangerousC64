; ---------------------------------------------------------------- variables
; Zero page $02-$ff (the KERNAL is switched out for good) and $0200-$07ff (the old screen
; and KERNAL workspace). Not in the file: start zeroes them. The names are the CPC
; version's, so its test scripts read the same things.

        * = $02
        .dsection zp
        .cerror * > $100, "zero page full"

        * = $0200
        .dsection vars
        .cerror * > $0800, "variables run into the program"

        .section zp
row             .byte ?         ; the cell a routine works on (the CPC's D and E)
col             .byte ?
pen             .byte ?         ; text colour (PEN1-3)
ptr             .word ?         ; scratch pointers
ptr2            .word ?
ptr3            .word ?
scr             .word ?         ; screen / colour / map address of (row,col)
clr             .word ?
mapp            .word ?
hz              .word ?         ; a hazard entry (the CPC's IX)
actp            .word ?         ; an actor's record (scene.asm)
tmp             .byte ?
tmp2            .byte ?
tmp3            .byte ?
tmp4            .byte ?
cnt             .byte ?
hf_cnt          .byte ?         ; hazard_find's own
rr_cnt          .byte ?         ; rows_restore's own
frame_ctr       .byte ?         ; counted by the frame interrupt
irq_msb         .byte ?         ; the frame interrupt's own
snd_ptr         .word ?         ; music.asm (in the interrupt)
ord_ptr         .word ?

keys            .byte ?
keys_new        .byte ?         ; pressed this frame, not the previous one
lang            .byte ?         ; LANG_EN / LANG_GR

pl_x            .byte ?         ; pl_x/pl_y adjacent, like the CPC's
pl_y            .byte ?
pl_state        .byte ?         ; PS_*
pl_dir          .byte ?
pl_anim         .byte ?
pl_climb        .byte ?
pl_wait         .byte ?
pl_onladder     .byte ?
pl_stair        .byte ?         ; tile flags of the step he stands on mid-flight, else 0
pl_stepped      .byte ?         ; 1: this step was along a flight
old_xy          .word ?
pl_jump         .byte ?         ; steps of a jump still to go, 0 on the ground
pl_duck         .byte ?         ; 1: ducking
pl_uphold       .byte ?         ; up held since a climb: let go before jumping

game_state      .byte ?         ; GS_*
paused          .byte ?
rnd_seed        .word ?         ; lo, hi

flags_b         .byte ?         ; flags_pair's B (the left cell)
stair_dx        .byte ?         ; stair_up / stair_down: the step along (the CPC's B)
bcd_n           .byte ?
div_d           .word ?         ; sound.asm: period_freq
div_q           .fill 3
div_r           .word ?
        .send zp

        .section vars
room_map        .fill MAP_W*MAP_H
kb_rows         .fill 8         ; the keyboard matrix, a byte per column select
joy_wait        .byte ?         ; frames one joystick fire has been held
joy_last        .byte ?         ; which: KEY_FIRE or KEY_MARK
joy_lock        .byte ?         ; both were down: nothing until both are up
mus_key         .byte ?         ; N or F1 held last frame
mus_key_new     .byte ?         ; ... pressed: music_key toggles the music
pot_ok          .byte ?         ; POT X has read high: a second fire button can be read

camp_ptr        .word ?
camp_index      .byte ?
evidence        .byte ?
hi_score        .fill 3         ; BCD
outcome         .byte ?
score           .fill 3         ; BCD, most significant byte first
bonus_time      .word ?         ; BCD, high byte first (these three are cleared together)
bonus_energy    .word ?
bonus_clean     .word ?
bcd_lead        .byte ?

clock_hi        .byte ?         ; seconds left, BCD
clock_lo        .byte ?
clock_frames    .byte ?
dial_step       .byte ?
dial_ctr        .byte ?
dial_index      .byte ?

energy          .byte ?
border_timer    .byte ?
caption_timer   .byte ?
caption_ptr     .word ?         ; next character to type, 0 when done
caption_col     .byte ?

vig_ptr         .word ?
vig_timer       .byte ?
vig_hazard      .word ?
vig_col         .byte ?         ; vig_col/vig_row adjacent
vig_row         .byte ?
vig_particle    .byte ?
vig_spots       .fill 4         ; col,row of each particle drawn (row $ff: none)
vf_frame        .byte ?         ; vig_update: the step being read
vf_fx           .byte ?
vf_dy           .byte ?

bld_ptr         .word ?
bld_start       .byte ?
bld_sign        .byte ?
bld_welcome     .byte ?
bld_rooms       .byte ?
rooms_bcd       .byte ?
bld_signed      .byte ?
signed_bcd      .byte ?
miss_ok         .byte ?
bld_room_list   .word ?
bld_marked      .fill MAX_ROOMS/8
cur_room        .byte ?
cur_exits       .fill 4         ; left, right, up, down (NO_EXIT = none)
miss_tally      .byte ?
wall_colour     .byte ?         ; the building's ($d022)
bld_tune        .byte ?         ; its theme (TUNE_*)

scene_ptr       .word ?
scene_wait      .byte ?
scene_mode      .byte ?
scene_tick      .byte ?
scene_speaker   .byte ?
scene_hold      .byte ?
scene_actor     .byte ?
scene_target    .byte ?
scene_delay     .byte ?
scene_count     .byte ?
actors          .fill ACTOR_COUNT*ACT_SIZE

room_hazards    .word ?         ; -> hazard list inside the current room's data
snd_voice0      .fill V_SIZE
snd_voice1      .fill V_SIZE
snd_babble      .fill 7
sid_gate        .fill 3         ; the gate state last written per SID voice
sid_vol         .fill 3
snd_lvl         .byte ?         ; sid_level's
bld_calls       .fill 6
bld_elapsed     .word ?
call_next       .byte ?
call_count      .byte ?
rant_index      .byte ?
call_state      .byte ?
call_timer      .byte ?
call_script     .word ?
call_row        .byte ?
call_choice     .byte ?
call_mouth      .byte ?
call_asked      .byte ?
call_happy      .byte ?
call_q          .fill 6
call_qlen       .byte ?
call_qpos       .byte ?
npc_on          .byte ?
npc_x           .byte ?         ; npc_x/npc_y adjacent
npc_y           .byte ?
npc_min         .byte ?
npc_max         .byte ?
npc_dir         .byte ?
npc_wait        .byte ?
npc_done        .byte ?
npc_anim        .byte ?
npc_pose        .byte ?
selfie_step     .byte ?
selfie_timer    .byte ?
selfie_index    .byte ?
call_tick       .byte ?
wk_on           .byte ?
wk_x            .byte ?         ; wk_x, wk_y, wk_min, wk_max in this order
wk_y            .byte ?
wk_min          .byte ?
wk_max          .byte ?
wk_dir          .byte ?
wk_anim         .byte ?
wk_step         .byte ?
wk_pose         .byte ?
wk_timer        .word ?
wk_said         .byte ?
wk_line         .byte ?
pj_on           .byte ?
pj_x            .byte ?         ; pj_x/pj_row adjacent
pj_row          .byte ?
pj_dx           .byte ?
pj_gfx          .byte ?
pj_speed        .byte ?
pj_wait         .byte ?
pj_spin         .byte ?
hint_count      .byte ?
hint_ptr        .word ?
hint_row        .byte ?
hint_kind       .byte ?
sense_on        .byte ?
sense_xy        .word ?         ; col, row
sense_tick      .byte ?
hint_marked     .byte ?
blackout        .byte ?
blackout_timer  .word ?

; sprites: what the frame interrupt writes to the VIC
spr_xlo         .fill 8
spr_xhi         .fill 8         ; 0 or 1 (bit 8 of x)
spr_ypos        .fill 8
spr_ptr         .fill 8
spr_col         .fill 8
spr_ena         .byte ?
spr_frame       .fill 8         ; the frame each shows (AF_*), for the tests
big_next        .byte ?         ; the next free character for double-size text
vic_ctrl1       .byte ?         ; $d011 as the frame interrupt writes it
        .send vars
