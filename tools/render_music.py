#!/usr/bin/env python3
"""Records every tune from VICE's SID (reSID) to build/music/<tune>.wav: the game is
started, its music pointed at each tune in turn through the monitor, and the sound
VICE makes written to a WAV. Seconds of each: the tune's length, at most --max.

  python3 tools/render_music.py [--max 40] [tune ...]
"""
import argparse
import os
import struct
import sys
import wave

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
sys.path.insert(0, os.path.join(ROOT, 'tests'))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import vice  # noqa: E402
import mkmusic64  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--max', type=float, default=40)
    ap.add_argument('tunes', nargs='*')
    args = ap.parse_args()
    song = mkmusic64.load_all()
    names = [t['name'] for t in song.tunes]
    out_dir = os.path.join(ROOT, 'build', 'music')
    os.makedirs(out_dir, exist_ok=True)
    for i, t in enumerate(song.tunes):
        if args.tunes and t['name'] not in args.tunes:
            continue
        secs = min(args.max, sum(t['ticks']) / 50 + 1)
        path = os.path.join(out_dir, t['name'] + '.wav')
        raw = path + '.raw'
        with vice.Vice(os.path.join(ROOT, 'build', 'bd.prg'),
                       labels=os.path.join(ROOT, 'build', 'labels.txt'),
                       extra_args=('+warp', '-sound', '-sounddev', 'wav', '-soundarg', raw, '-soundrate', '44100',
                                   '-sidengine', '1', '-sidmodel', '0')) as vm:
            vm.run_to('title_update', 2, timeout=120)
            vm.poke('snd_want', i)
            vm.run_to('wait_vbl', int(secs * 50), timeout=600)
        # VICE's WAV: keep from where this tune began (the last secs seconds)
        with wave.open(raw, 'rb') as w:
            rate, ch, sw = w.getframerate(), w.getnchannels(), w.getsampwidth()
            frames = w.readframes(w.getnframes())
        keep = int(secs * rate) * ch * sw
        frames = frames[-keep:]
        with wave.open(path, 'wb') as w:
            w.setnchannels(ch)
            w.setsampwidth(sw)
            w.setframerate(rate)
            w.writeframes(frames)
        os.remove(raw)
        samples = struct.unpack(f'<{len(frames) // 2}h', frames)
        peak = max(abs(s) for s in samples) if samples else 0
        print(f"{path}: {secs:.0f} s, peak {peak}")
    del names


if __name__ == '__main__':
    main()
