#!/usr/bin/env python3
"""Plays Relax Dangerous from the title to the last screen, like a person who knows it, with
everything and everybody on: the CPC version's tools/play.py, on the C64 build in VICE (through
its binary monitor, tests/vice.py). Finds the traps (tools/route.py's planner, from wherever he
happens to be), waits for Tasha to look the other way, jumps, ducks, and gives Lakis advice. And
now and then it doesn't, because the game is funnier when things go wrong (FUN).

  play.py <out> [--lang en|gr] [--wait N] [--stop N] [--no-video]

--wait N: frames at the title screen, which is what seeds the game's random numbers: another game.
--stop N: ends after that many stops. Run from DangerousII/, after make. Writes
  <out>.mkv       every frame, 384x216 (the C64's screen and a bit of its border), no sound
  <out>.wav       what VICE's SID (reSID, a 6581) played, from VICE's start
  <out>.sync      the second in <out>.wav where frame 0 of <out>.mkv starts
  <out>.events    frame number (50 a second), what happened
VICE runs at its real speed, not warp (warp records silence): an hour's game takes over an hour.
A frame is one of the frame interrupt's (irq_frame), so the picture and the sound keep in step
however long the game's main loop takes over one.
"""
import argparse
import os
import struct
import subprocess
import sys
import wave

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..')
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, '../tests'))
import route                                                                # noqa: E402
import vice                                                                 # noqa: E402
import c64palette                                                           # noqa: E402
from c64run import KEY_BITS, JOY_FIRES, PRG, LABELS                        # noqa: E402
from PIL import Image                                                       # noqa: E402

STOPS = ('airport', 'ship', 'hotel', 'tomb', 'ski', 'volcano')
VIEW_W, VIEW_H = 384, 216
FRAME_S = 312 * 63 / 985248     # a PAL frame, in seconds
LAVA = 'λ'
# What it lets happen, and how many times, at each stop (0-5)
FUN = {'caught': {0: 1, 3: 1}, 'selfie': {0: 1, 3: 1}, 'conga': {2: 1, 5: 1}, 'woke': {1: 1},
       'skis': {4: 1}, 'share': {2: 1}, 'old': {3: 1}}
WRONG_ADVICE = (0, 2, 5)        # which of Lakis's calls, counting from the first


class C64:
    """x64sc with the game, stopped at the start of every pass of its main loop (wait_vbl), to
    be given keys, and at every frame interrupt (irq_frame), to have its picture taken."""
    def __init__(self, out, video):
        start = vice.load_labels(LABELS)['start']
        self.wav = out + '.wav'
        self.vm = vice.Vice(PRG, labels=LABELS, extra_args=(
            '-initbreak', f'0x{start:04x}', '+warp', '-sound', '-sounddev', 'wav', '-soundarg', self.wav,
            '-soundrate', '44100', '-sidengine', '1', '-sidmodel', '0'))
        self.lab = {k.upper(): v for k, v in self.vm.labels.items()}
        self.vm.wait_event((vice.EV_STOPPED,), 60)
        self.poke(self.lab['TEST_MODE'], 1)
        self.wait = self.vm.checkpoint(self.lab['WAIT_VBL'])
        self.irq = self.vm.checkpoint(self.lab['IRQ_FRAME'])
        self.palette = c64palette.flat_palette()
        self.video = video
        self.frames = 0
        self.pages = {}

    def peek(self, a):
        page = self.pages.get(a >> 8)
        if page is None:
            page = self.pages[a >> 8] = self.vm.peek(a & 0xff00, 256)
        return page[a & 0xff]

    def poke(self, a, v):
        self.vm.poke(a, bytes([v & 0xff]))

    def set_keys(self, names):
        kb = jf = 0
        for n in names:
            if n in JOY_FIRES:
                jf |= JOY_FIRES[n]
            else:
                kb |= KEY_BITS[n]
        self.poke(self.lab['TEST_KB'], kb)
        self.poke(self.lab['TEST_JF'], jf)

    def picture(self):
        dw, dh, xo, yo, iw, ih, pixels = self.vm.display()
        im = Image.frombytes('P', (dw, len(pixels) // dw), bytes(pixels[:len(pixels) // dw * dw]))
        im.putpalette(self.palette)
        x, y = xo - 32, yo - 8
        return im.crop((x, y, x + VIEW_W, y + VIEW_H)).convert('RGB').tobytes()

    def to_main_loop(self):
        """Runs to the next pass of the main loop, taking every frame's picture on the way."""
        while True:
            self.vm._pending.clear()
            self.vm.cont()
            while True:
                _, body = self.vm.wait_event((vice.EV_CHECKPOINT,), 60)
                cp = struct.unpack('<I', body[:4])[0]
                if cp in (self.wait, self.irq):
                    break
            self.vm.wait_event((vice.EV_STOPPED,), 60)
            if cp == self.wait:
                self.pages = {}
                return
            if self.video:
                self.video.write(self.picture())
            self.frames += 1

    def close(self):
        """Where frame 0 is in the sound: VICE's WAV is in step with the emulation, so it's
        so many frames before the end."""
        self.vm.close()
        with wave.open(self.wav) as w:
            return w.getnframes() / w.getframerate() - self.frames * FRAME_S


class Place(route.Building):
    """A stop, with lava that hurts and jumps over it."""
    def hot(self, s):
        r, x, y = s
        return LAVA in (self.cell(r, x, y + 2), self.cell(r, x + 1, y + 2))

    def jump(self, s, dx):
        """player.asm jump_step, the key held all the way. Out: the state he lands in."""
        r, x, y = s
        left = 7
        while True:
            left -= 1
            if left > 3:
                if (self.flags(r, x, y - 1) | self.flags(r, x + 1, y - 1)) & route.SOLID:
                    left = 3
                else:
                    y -= 1
            elif left < 3:
                if self.flags(r, x, y + 2) | self.flags(r, x + 1, y + 2):
                    left = 0
                else:
                    y += 1
            nx = x + dx
            if not 0 <= nx <= 38:
                return None
            side = nx + 1 if dx > 0 else nx
            if not (self.flags(r, side, y) | self.flags(r, side, y + 1)) & route.SOLID:
                x = nx
            if left <= 0:
                return self.settle((r, x, y))[0]

    def neighbours(self, s):
        for key, t, c in super().neighbours(s):
            if not self.hot(t):
                yield key, t, c
        r, x, y = s
        if self.support(s) == 'floor' and not self.on_ladder(s):
            for key, dx in (('jump left', -1), ('jump right', 1)):
                ahead = [self.cell(r, x + (2 + n if dx > 0 else -1 - n), y + 2) for n in range(2)]
                if LAVA in ahead and not self.stair_up(s):
                    t = self.jump(s, dx)
                    if t and not self.hot(t) and self.support(t) == 'floor':
                        yield key, t, 45


class Player:
    def __init__(self, c64, args, out):
        self.c64, self.syms, self.args = c64, c64.lab, args
        self.events = open(out + '.events', 'w')
        self.places = [Place(f'assets/buildings/{n}.txt') for n in STOPS]
        self.hold = []              # keys
        self.pulse = None           # a key to press for one frame
        self.air = None             # the direction to hold in this jump
        self.plan_for = self.plan = None
        self.pause = 0              # frames to stand and think
        self.thought = None         # about what
        self.spent = {}             # FUN
        self.calls = 0
        self.before = {}            # last frame's variables, for the log
        self.still = 0
        self.done = False

    def v(self, name, size=1):
        a = self.syms[name.upper()]
        return int.from_bytes(bytes(self.c64.peek(a + n) for n in range(size)), 'little')

    def now(self):
        return self.c64.frames

    def log(self, what):
        line = f"{self.now()} {what}"
        self.events.write(line + '\n')
        self.events.flush()
        print(line, flush=True)

    def fun(self, what):
        """May this go wrong, just once?"""
        return FUN[what].get(self.stop, 0) > self.spent.get((what, self.stop), 0)

    def spend(self, what):
        self.spent[what, self.stop] = self.spent.get((what, self.stop), 0) + 1

    # ---- what there is to do
    def look(self):
        b = self.b = self.places[self.stop]
        m, marked = self.c64, self.v('bld_marked', 4)
        self.marked = tuple(bool(marked >> r & 1) for r in range(len(b.names)))
        armed = []
        for r, hazards in enumerate(b.hazards):
            base = self.syms[f'{b.label}_{r}'.upper()]
            room = []
            for j, (_, _, kind) in enumerate(hazards):
                want = m.peek(base + b.hazard_state_offset(r, j)) == 0
                if kind in route.SKIP:
                    want = want and (kind == 'share' and self.fun('share')
                                     or kind in ('spikes', 'boulder', 'blade') and self.fun('old'))
                elif kind == 'alibi':           # (no ice cream, until she's caught him once)
                    want = want and not (self.fun('caught') and any(self.before.get('traps', ())))
                elif kind != 'evidence':
                    want = want and not self.marked[r]
                room.append(want)
            armed.append(tuple(room))
        self.armed = tuple(armed)
        self.traps = self.before['traps'] = tuple(any(a and h[2] not in route.SKIP + ('evidence', 'alibi')
                               for a, h in zip(armed[r], b.hazards[r])) for r in range(len(b.names)))

    def in_reach(self, s):
        return [j for j, (hx, hrow, _) in enumerate(self.b.hazards[s[0]])
                if self.armed[s[0]][j] and self.b.in_reach(s, hx, hrow)]

    def at_exit(self, s):
        r, x, y = s
        return route.EXIT_DOOR in (self.b.cell(r, x, y + 1), self.b.cell(r, x + 1, y + 1))

    def to_do(self, s):
        if self.in_reach(s):
            return True
        if not all(self.marked):
            return not self.marked[s[0]] and not any(self.armed[s[0]])
        if any(any(a) for a in self.armed):
            return False
        return s == (7, 9, 14) if self.stop == 5 else self.at_exit(s)

    # ---- a frame
    def keys(self):
        """The keys to hold this frame."""
        g = self.v('game_state')
        self.stop = min(self.v('camp_index'), 5)
        self.notice(g)
        if self.pulse:
            k, self.pulse = self.pulse, None
            return [k]
        if g == 4:
            return self.at_title()
        if g == 1:
            return self.wait_then(g, 170, 'fire')
        if g == 5:
            if self.wait_then(g, 700, 'fire'):
                self.done = True
            return []
        if g != 0:
            self.thought = None
            return []
        return self.play()

    def at_title(self):
        if self.before.get('started'):
            self.done = True
            return []
        n = self.before['title'] = self.before.get('title', 0) + 1
        if n == 2 and self.args.lang == 'gr':
            return ['lang']
        if n >= self.args.wait:
            self.before['started'] = True
            return ['fire']
        return []

    def wait_then(self, what, frames, key):
        if self.thought != what:
            self.thought, self.pause = what, frames
        self.pause -= 1
        return [key] if self.pause == 0 else []

    def notice(self, g):
        """Writes down what is going on."""
        b = self.before
        for name in ('camp_index', 'game_state', 'pl_state', 'cur_room', 'energy', 'alibi', 'siesta', 'roll_dir',
                     'curse_on', 'cg_on', 'pj_on', 'ts_on', 'ts_pose', 'wk_pose', 'bld_signed', 'miss_tally',
                     'fin_step', 'evidence', 'hint_row', 'call_choice', 'call_happy'):
            n = self.v(name)
            if b.get(name) != n and name in b or name in ('game_state',) and name not in b:
                self.log(f"{STOPS[self.stop]} {name} {b.get(name)} -> {n}")
                if name == 'pl_state' and n == 1:
                    self.log(f"{STOPS[self.stop]} trap {self.kind} room {self.b.names[self.v('cur_room')]}")
                if name == 'pl_state' and n == 4:
                    self.spend('selfie')
                if name == 'pl_state' and n == 5:
                    self.spend('conga')
                if name == 'game_state' and n == 0:
                    self.plan_for = None
                    self.kind = '?'
            b[name] = n

    kind = '?'

    def play(self):
        st = self.v('pl_state')
        if st == 3:
            return self.phone()
        self.choosing = 0
        if st:
            self.thought = None
            return []
        keys = self.walk()
        if self.v('curse_on'):
            # it takes him a moment to notice
            self.cursed = getattr(self, 'cursed', 0) + 1
            if self.cursed > 40:
                swap = {'left': 'right', 'right': 'left'}
                keys = [swap.get(k, k) for k in keys]
        else:
            self.cursed = 0
        return keys

    choosing = 0

    def phone(self):
        if self.v('call_state') != 3:
            self.choosing = 0
            return []
        self.choosing += 1
        if self.choosing < 70:
            return []
        script = self.v('call_script', 2)
        good = 0 if self.c64.peek(script + 8) else 1
        want = 1 - good if self.calls in WRONG_ADVICE else good
        if self.v('call_choice') != want:
            return ['down'] if self.choosing % 30 == 10 else []
        if self.choosing >= 105:
            self.choosing = -1000
            self.calls += 1
            self.log(f"{STOPS[self.stop]} advice {'good' if want == good else 'bad'}")
            return ['fire']
        return []

    def walk(self):
        self.look()
        x, y, r = self.v('pl_x'), self.v('pl_y'), self.v('cur_room')
        s = (r, x, y)
        if self.v('pl_jump'):
            return [self.air] if self.air else []
        floor = not self.v('pl_stair') and not self.v('pl_onladder')
        if floor:
            k = self.dodge(x, y)
            if k is not None:
                return k
        self.air = None
        if self.b.support(s) is None:           # falling
            return []
        if self.do_it(s):
            return self.deed(s)
        if self.plan_for != (s, self.armed, self.marked):
            got = self.b.path_to(s, self.to_do)
            if not got and self.b.hot(s):
                return ['right']
            if not got:
                self.stuck(s, 'no way')
                return []
            self.plan_for, self.plan = (s, self.armed, self.marked), got[1]
            self.still = 0
        self.still += 1
        if self.still > 400:
            self.stuck(s, 'not moving')
            self.still = 0
            return ['up']
        if not self.plan:
            return []
        key = self.plan[0][0]
        if self.pause > 0:
            self.pause -= 1
            return []
        if key.startswith('jump'):
            self.air = key[5:]
            return ['up', self.air] if not self.v('pl_wait') and not self.v('pl_uphold') else []
        return [key]

    def stuck(self, s, why):
        if self.before.get('stuck') != (s, why):
            self.before['stuck'] = (s, why)
            self.log(f"{STOPS[self.stop]} STUCK {why} at {s} armed {self.armed} marked {self.marked}")

    def do_it(self, s):
        return self.to_do(s) or self.on_cork(s)

    def on_cork(self, s):
        return self.stop == 5 and all(self.marked) and s[0] == 7 and 14 <= s[1] <= 19 and s[2] == 13

    def seen(self):
        if not self.v('ts_on') or not 0 <= self.v('ts_y') - self.v('pl_y') < 5:
            return False
        d = self.v('pl_x') - self.v('ts_x')
        return abs(d) <= 2 or (d < 0) == bool(self.v('ts_dir'))

    def deed(self, s):
        """Something to do, right here."""
        reach = self.in_reach(s)
        what = ('trap', s[0], reach[0]) if reach else ('mark', s[0]) if not all(self.marked) else 'leave'
        new = self.thought != what
        if new:
            self.thought, self.waited = what, 0
            hints = self.v('hint_count')
            self.pause = 14
            if what[0] == 'mark':
                self.pause = 20 if self.v('hint_marked') else 110
            elif what[0] == 'trap' and hints < 3 and not self.before.get(('hinted', what)):
                self.before['hinted', what] = True
                self.pause = 110
        stop = ['down'] if self.v('pl_slip') and not self.v('pl_wait') else []
        if self.pause > 0:
            self.pause -= 1
            return stop
        if what == 'leave':
            if self.stop == 5 and not self.on_cork(s):      # up onto the cork
                self.air = 'right'
                return ['up', 'right'] if not self.v('pl_wait') and not self.v('pl_uphold') else []
            self.thought, self.pause = None, 30
            if self.on_cork(s):
                self.kind = 'cork'
                return ['fire']
            return ['up']
        if what[0] == 'mark':
            self.thought = None
            self.kind = 'mark'
            return ['mark']
        kind = self.b.hazards[s[0]][reach[0]][2]
        if kind not in route.SKIP + ('evidence', 'alibi'):
            self.waited += 1
            if self.v('siesta'):
                if not self.fun('woke'):
                    return stop
                self.spend('woke')
            elif self.seen() and not self.v('alibi') and self.waited < 900:
                if not self.fun('caught'):
                    return stop
                self.spend('caught')
            elif self.fun('caught') and self.v('ts_on') and 0 <= self.v('ts_y') - s[2] < 5 and not self.v('alibi') \
                    and self.waited < 300:
                return stop
        for f, kinds in (('share', ('share',)), ('old', ('spikes', 'boulder', 'blade'))):
            if kind in kinds:
                self.spend(f)
        self.kind = kind
        self.thought = None
        return ['fire']

    # ---- what comes at him
    def across(self, y):
        """Does the floor he's on go all the way (conga.asm conga_floor)?"""
        r = self.v('cur_room')
        b, ex = self.b, self.b.exits[r]
        xs = range(0 if 'left' in ex else 1, 40 if 'right' in ex else 39)
        return all(not (b.flags(r, x, y) | b.flags(r, x, y + 1)) & route.SOLID and b.flags(r, x, y + 2) for x in xs)

    def dodge(self, x, y):
        v = self.v
        ready = not v('pl_wait')
        # something thrown, or rolling along the floor
        if v('pj_on') and v('pj_row') in (y, y + 1):
            px, pdx = v('pj_x'), 1 if v('pj_dx') == 1 else -1
            dist = x - px if pdx > 0 else px - (x + 1)
            if v('pj_row') == y and -1 <= dist <= 7:
                return ['down']
            if v('pj_row') == y + 1 and 1 <= dist <= 5:
                self.air = None
                if ready:
                    self.log(f"{STOPS[self.stop]} jumps something")
                return ['up'] if ready else []
        if v('wk_on') == 1 and v('wk_pose') == 1 and v('wk_y') == y and 3 <= v('wk_timer', 2) <= 10:
            wx = v('wk_x')
            if (wx - 1 - (x + 1) if x < wx else x - (wx + 2)) <= 4:
                self.air = None
                return ['up'] if ready else []
        # the conga, or Mrs Eternia
        if v('cg_on') == 2 and v('cg_y') == y and not v('siesta'):
            cx, cdx = v('cg_x'), 1 if v('cg_dx') == 1 else -1
            cx = cx - 256 if cx > 200 else cx
            gap = (x - cx) * cdx
            if self.stop == 4:
                if 1 <= gap <= 8 and not v('cg_tripped') and not self.fun('skis'):
                    self.air = None
                    return ['up'] if ready else []
                if 1 <= gap <= 2 and self.fun('skis'):
                    self.spend('skis')
            elif 1 <= gap <= 4 and not self.fun('conga'):
                self.air = 'left' if cdx > 0 else 'right'
                if ready:
                    self.log(f"{STOPS[self.stop]} jumps the conga")
                return ['up', self.air] if ready else []
        # (wait for them, if it's time they had him)
        what = {2: 'conga', 5: 'conga', 4: 'skis'}.get(self.stop)
        if what and self.fun(what) and not v('siesta'):
            if v('cg_on') and v('cg_y') == y:
                return []
            if not v('cg_on') and 0 < v('cg_timer', 2) < 150 and self.across(y):
                return []
        # Bambis
        if v('npc_on') and v('npc_y') == y and not v('npc_done') and not v('siesta') and not self.fun('selfie'):
            gap = v('npc_x') - x
            if 2 <= abs(gap) <= 4:
                self.air = 'right' if gap > 0 else 'left'
                if ready:
                    self.log(f"{STOPS[self.stop]} jumps Bambis")
                return ['up', self.air] if ready else []
        # the ship leans, and nothing's coming yet: hold on, to see what that's like
        if v('roll_dir') and v('roll_timer', 2) > 120 and not self.before.get(('held', self.stop)):
            if v('roll_timer', 2) < 125:
                self.before['held', self.stop] = True
            return ['down'] if v('roll_timer', 2) < 180 else []
        return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('out')
    ap.add_argument('--lang', choices=('en', 'gr'), default='en')
    ap.add_argument('--wait', type=int, default=300)
    ap.add_argument('--stop', type=int, default=6)
    ap.add_argument('--no-video', action='store_true')
    args = ap.parse_args()
    ff = None
    if not args.no_video:
        ff = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24',
                               '-s', f'{VIEW_W}x{VIEW_H}', '-r', '50', '-i', '-', '-c:v', 'libx264rgb', '-qp', '0',
                               '-preset', 'veryfast', '-g', '50', args.out + '.mkv'], stdin=subprocess.PIPE)
    c64 = C64(args.out, ff.stdin if ff else None)
    p = Player(c64, args, args.out)
    c64.to_main_loop()
    while not p.done and c64.frames < 50 * 60 * 30 and (args.stop == 6 or p.v('camp_index') < args.stop):
        c64.set_keys(p.keys())
        c64.to_main_loop()
    p.log('end')
    sync = c64.close()
    open(args.out + '.sync', 'w').write(f'{sync:.4f}\n')
    if ff:
        ff.stdin.close()
        ff.wait()


if __name__ == '__main__':
    main()
