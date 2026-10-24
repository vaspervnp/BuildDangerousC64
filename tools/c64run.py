#!/usr/bin/env python3
"""Headless test runner for the C64 Build Dangerous: the CPC version's harness scripts
(tools/cpcrun.py there), run on the real thing - x64sc, driven through its binary monitor
(tests/vice.py).

  c64run.py tests/smoke.txt [more.txt ...]      run scripts, one VICE each
  c64run.py --all tests/*.txt                   the same, in parallel, with a summary
  c64run.py --shots DIR ...                     where `shot` saves (default build/shots)

The game runs with test_mode set (poked before its first instruction), so it reads its
keys from test_kb / test_jf instead of the hardware. A frame is one pass of the main
loop: the runner stops at wait_vbl (its first arrival is the end of the boot, not a frame).

Script lines (';' starts a comment) - the CPC's:
  run <frames> [key+key...]     hold keys (or none, '-') for N frames
  shot <name>                   save <shots>/<name>.png
  expect <addr> <value>         assert byte at addr == value (decimal or #hex)
  poke <addr> <value>           write a byte
  pokew <addr> <value>          write a word; value may be a symbol
  until <addr> <value> [keys] [max]   run frames until the byte equals value (max 3000)
  goto <room> <x> <y> [keys] [max]    hold keys until Thanos is there (max 1000)
  print <addr> [count]          print bytes (hex)
  psgon <reg>                   the CPC's PSG volume register 8 / 9 is non-zero: sound
                                plays on that voice (here: the player's voice volume)
<addr> is SYMBOL, SYMBOL+N, or *SYMBOL+N (N bytes past the pointer stored at SYMBOL).
Keys: up down left right fire mark lang esc, jup jdown jleft jright jfire1 jfire2.
"""
import argparse
import os
import struct
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
sys.path.insert(0, os.path.join(ROOT, 'tests'))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import vice  # noqa: E402

PRG = os.path.join(ROOT, 'build', 'bd.prg')
LABELS = os.path.join(ROOT, 'build', 'labels.txt')

KEY_BITS = {'up': 1, 'down': 2, 'left': 4, 'right': 8, 'fire': 16, 'mark': 32, 'lang': 64,
            'esc': 128, 'jup': 1, 'jdown': 2, 'jleft': 4, 'jright': 8}
JOY_FIRES = {'jfire1': 1, 'jfire2': 2}
V_SIZE, V_VOL = 10, 7


class Game:
    def __init__(self, shots):
        self.shots = shots
        self.vm = vice.Vice(PRG, extra_args=('-initbreak', '0x080d'), labels=LABELS)
        self.lab = {k.upper(): v for k, v in self.vm.labels.items()}
        self.vm.wait_event((vice.EV_STOPPED,), 60)  # at the SYS address, before the game
        start = self.lab['START']
        regs = self.vm.registers()
        if regs.get('PC') != 0x080d:                # the BASIC line's SYS: on to start
            raise RuntimeError(f"stopped at {regs.get('PC'):04x}, not the BASIC stub")
        self.poke(self.lab['TEST_MODE'], 1)
        self.wait = self.vm.checkpoint(self.lab['WAIT_VBL'])
        self.booted = False
        self.frames = 0
        self.set_keys([])
        self.run_frames(0)                          # through the boot to the first wait
        del start

    def close(self):
        self.vm.close()

    def peek(self, a):
        return self.vm.peek(a)[0]

    def poke(self, a, v):
        self.vm.poke(a, bytes([v & 0xff]))

    def set_keys(self, names):
        kb = jf = 0
        for n in names:
            if n in JOY_FIRES:
                jf |= JOY_FIRES[n]
            elif n in KEY_BITS:
                kb |= KEY_BITS[n]
            else:
                raise ValueError(f"unknown key {n}")
        self.poke(self.lab['TEST_KB'], kb)
        self.poke(self.lab['TEST_JF'], jf)

    def _to_wait(self):
        self.vm._pending.clear()
        self.vm.cont()
        while True:
            _, body = self.vm.wait_event((vice.EV_CHECKPOINT,), 60)
            if struct.unpack("<I", body[:4])[0] == self.wait:
                break
        self.vm.wait_event((vice.EV_STOPPED,), 60)

    def run_frames(self, n):
        if not self.booted:
            self._to_wait()
            self.booted = True
        for _ in range(n):
            self._to_wait()
            self.frames += 1

    def resolve(self, expr):
        deref = expr.startswith('*')
        if deref:
            expr = expr[1:]
        name, _, off = expr.partition('+')
        base = self.lab[name.upper()]
        if deref:
            base = self.peek(base) | self.peek(base + 1) << 8
        return base + (int(off) if off else 0)

    def value(self, v):
        if v.startswith('#'):
            return int(v[1:], 16)
        if v.lstrip('-').isdigit():
            return int(v)
        return self.resolve(v)

    def screenshot(self, name):
        """At the frame interrupt (the lower border: the picture complete), still inside the
        same wait_vbl: the frames counted don't change."""
        if self.booted:
            cp = self.vm.checkpoint(self.lab['IRQ_FRAME'])
            try:
                self.vm._pending.clear()
                self.vm.cont()
                while True:
                    _, body = self.vm.wait_event((vice.EV_CHECKPOINT,), 60)
                    if struct.unpack("<I", body[:4])[0] == cp:
                        break
                self.vm.wait_event((vice.EV_STOPPED,), 60)
            finally:
                self.vm.delete_checkpoint(cp)
        os.makedirs(self.shots, exist_ok=True)
        path = os.path.join(self.shots, name + '.png')
        self.vm.screenshot(path)
        return path


def run_script(path, shots):
    out = []
    steps = []
    for raw in open(path):
        line = raw.split(';', 1)[0].strip()
        if line:
            steps.append(line.split())
    g = Game(shots)
    failures = 0
    try:
        for st in steps:
            cmd = st[0]
            if cmd == 'run':
                g.set_keys(st[2].split('+') if len(st) > 2 and st[2] != '-' else [])
                g.run_frames(int(st[1]))
            elif cmd == 'shot':
                out.append(f"shot {g.screenshot(st[1])}")
            elif cmd in ('until', 'goto'):
                if cmd == 'until':
                    addrs, want, rest, limit = [g.resolve(st[1])], [g.value(st[2])], st[3:], 3000
                else:
                    addrs = [g.lab['CUR_ROOM'], g.lab['PL_X'], g.lab['PL_Y']]
                    want, rest, limit = [int(v) for v in st[1:4]], st[4:], 1000
                g.set_keys(rest[0].split('+') if rest and rest[0] != '-' else [])
                if len(rest) > 1:
                    limit = int(rest[1])
                n = 0
                while [g.peek(a) for a in addrs] != want and n < limit:
                    g.run_frames(1)
                    n += 1
                got = [g.peek(a) for a in addrs]
                if got != want:
                    failures += 1
                    out.append(f"FAIL {' '.join(st)}: got {got} after {n} frames")
                    break
            elif cmd == 'psgon':
                voice = int(st[1]) - 8
                got = g.peek(g.lab['SND_VOICE0'] + voice * V_SIZE + V_VOL)
                ok = got != 0
                failures += not ok
                out.append(f"{'ok  ' if ok else 'FAIL'} psgon {st[1]}: volume {got}")
            elif cmd == 'print':
                a = g.resolve(st[1])
                n = int(st[2]) if len(st) > 2 else 1
                out.append(f"{st[1]}: " + ' '.join(f"{g.peek(a + i):02x}" for i in range(n)))
            elif cmd in ('expect', 'poke', 'pokew'):
                value = g.value(st[2])
                a = g.resolve(st[1])
                if cmd == 'poke':
                    g.poke(a, value)
                elif cmd == 'pokew':
                    g.poke(a, value & 0xff)
                    g.poke(a + 1, value >> 8)
                else:
                    got = g.peek(a)
                    ok = got == (value & 0xff)
                    failures += not ok
                    out.append(f"{'ok  ' if ok else 'FAIL'} {st[1]} = {got} (expected {value})")
            else:
                raise SystemExit(f"{path}: unknown script command {cmd}")
    except Exception as e:                                  # noqa: BLE001
        failures += 1
        out.append(f"FAIL {path}: {type(e).__name__}: {e}")
    finally:
        g.close()
    out.append(f"{path}: {g.frames} frames, {failures} failure(s)")
    return path, failures, out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('scripts', nargs='+')
    ap.add_argument('--all', action='store_true', help='in parallel, quiet but for failures')
    ap.add_argument('--shots', default=os.path.join(ROOT, 'build', 'shots'))
    ap.add_argument('-j', type=int, default=os.cpu_count() or 4)
    args = ap.parse_args()
    if args.all:
        with ThreadPoolExecutor(max_workers=args.j) as pool:
            results = list(pool.map(lambda p: run_script(p, args.shots), args.scripts))
        bad = 0
        for path, failures, out in results:
            if failures:
                bad += 1
                print('\n'.join(l for l in out if l.startswith('FAIL')))
            print(out[-1])
        print(f"{len(results) - bad}/{len(results)} scripts passed")
        sys.exit(1 if bad else 0)
    bad = 0
    for p in args.scripts:
        _, failures, out = run_script(p, args.shots)
        print('\n'.join(out))
        bad += failures > 0
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
