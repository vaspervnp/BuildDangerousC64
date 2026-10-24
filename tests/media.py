#!/usr/bin/env python3
"""The disk and the tape load and start the game, in VICE (autostarted like a user's
LOAD and RUN): the title must come up. Slow (the tape takes ~2 minutes of warp).

  python3 tests/media.py [d64|tap]
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import vice  # noqa: E402

ROOT = os.path.dirname(HERE)
LABELS = os.path.join(ROOT, 'build', 'labels.txt')


def check(image, extra=()):
    with vice.Vice(image=os.path.join(ROOT, 'build', image), labels=LABELS,
                   extra_args=extra) as vm:
        vm.run_to('title_update', 5, timeout=1200)
        state = vm.peek8('game_state')
        shot = os.path.join(ROOT, 'build', f'media_{image.replace(".", "_")}.png')
        vm.screenshot(shot)
        ok = state == 4
        print(f"{'ok  ' if ok else 'FAIL'} {image}: the title (game_state {state}), {shot}")
        return ok


if __name__ == '__main__':
    which = sys.argv[1:] or ['d64', 'tap']
    good = True
    if 'd64' in which:
        good &= check('bd.d64')
    if 'tap' in which:
        good &= check('bd.tap')
    sys.exit(0 if good else 1)
