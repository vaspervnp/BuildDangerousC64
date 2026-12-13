#!/usr/bin/env python3
"""Cuts a recorded game (tools/play.py) into a video: 1920x1080, 50 frames a second (the CPC
version's tools/video.py, for the C64's recordings).

  video.py <cuts.txt> <run> <out.mp4>         <run>: what play.py wrote (.mkv, .wav, .sync)
  video.py <cuts.txt> <run> --sheet <out>     just look: out-1.png..., a frame every second

The cuts, a line each (a ';' with a space before it starts a comment):
  boot <seconds> <what's typed> | ...     a C64, just switched on; LOAD, then RUN, typed
  <from> <to>                             those frames of the run
  text <seconds> <line> | <line> ...      in the game's letters
Every cut fades in and out, quickly; <from>~ doesn't fade in, <to>~ doesn't fade out, for cuts
that follow on from each other; <to>~~ takes two seconds about it.
"""
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from c64gfx import FONT_CHARS, GREEK_AS_LATIN                               # noqa: E402
from c64palette import RGB                                                  # noqa: E402
from PIL import Image, ImageDraw                                            # noqa: E402

W, H, SCALE, FPS = 384, 216, 5, 50
FRAME_S = 312 * 63 / 985248     # a C64 (PAL) frame, in seconds
RATE, SPF = 48000, 960          # sound: samples a second, samples a frame
FADE, LONG = 7, 100             # frames
PENS = {'white': RGB[1], 'orange': RGB[8]}
CHARGEN = os.path.expanduser('~/.local/share/vice/C64/chargen')


def screen(picture, border):
    im = Image.new('RGB', (W, H), border)
    im.paste(picture, (32, 8))
    return im


def boot(frames, typed):
    """The C64's own start-up screen, in its own letters, and somebody typing LOAD and RUN."""
    font = open(CHARGEN, 'rb').read()[:0x800]
    load, run = [t.strip() for t in typed.split('|')]
    blue, light = RGB[6], RGB[14]

    def code(c):
        return ord(c) - 64 if 'A' <= c <= 'Z' else ord(c)

    def draw(im, text, row, cursor=False):
        for col, c in enumerate(text + (' ' if cursor else '')):
            glyph = font[(code(c) | (0x80 if cursor and col == len(text) else 0)) * 8:][:8]
            for y in range(8):
                for x in range(8):
                    if glyph[y] >> (7 - x) & 1:
                        im.putpixel((col * 8 + x, row * 8 + y), light)
    lines = ['', '    **** COMMODORE 64 BASIC V2 ****', '', ' 64K RAM SYSTEM  38911 BASIC BYTES FREE', '', 'READY.']
    # when: typing LOAD from 1 s, the drive answers, then READY. and RUN at the end
    t_load = FPS
    t_done = t_load + len(load) * 6 + 15
    t_ready = frames - (len(run) * 6 + 40)
    for n in range(frames):
        im = Image.new('RGB', (320, 200), blue)
        shown = list(lines)
        shown.append(load[:max(0, (n - t_load) // 6)])
        if n >= t_done:
            shown += ['', 'SEARCHING FOR RD']
        if n >= t_done + 25:
            shown.append('LOADING')
        if n >= t_ready:
            shown += ['READY.', run[:max(0, (n - t_ready - 10) // 6)]]
        for row, line in enumerate(shown):
            draw(im, line, row, cursor=row == len(shown) - 1 and n // 16 % 2 == 0
                 and (n < t_done or n >= t_ready))
        yield screen(im, light)


def words(frames, lines):
    sheet = Image.open(os.path.join(HERE, '../assets/gfx/font.png')).split()[-1]
    im = Image.new('RGB', (W, H))
    top = (H - 16 * len(lines)) // 2
    for row, line in enumerate(lines):
        line = line.strip()
        colour = PENS['white' if row else 'orange']
        for col, c in enumerate(line):
            if c == ' ':
                continue
            n = FONT_CHARS.index(GREEK_AS_LATIN.get(c, c))
            x = (W - 8 * len(line)) // 2 + 8 * col
            im.paste(colour, (x, top + 16 * row), sheet.crop((n * 8, 0, n * 8 + 8, 8)))
    for _ in range(frames):
        yield im


def run_frames(run, first, count):
    ff = subprocess.Popen(['ffmpeg', '-loglevel', 'error', '-ss', f'{first / FPS - .005:.3f}', '-i', run + '.mkv',
                           '-frames:v', str(count), '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'],
                          stdout=subprocess.PIPE)
    for _ in range(count):
        yield Image.frombytes('RGB', (W, H), ff.stdout.read(W * H * 3))
    ff.wait()


def parse(path):
    """[(how many frames, what makes them, first frame in the run or None, fade in, fade out)]"""
    cuts = []
    for raw in open(path, encoding='utf-8'):
        line = re.sub(r'(^|\s+);.*', '', raw).strip()
        if not line:
            continue
        kind, *rest = line.split()
        fade_in = fade_out = FADE
        first = None
        if kind in ('boot', 'text'):
            n = round(float(rest[0]) * FPS)
            what = line.split(None, 2)[2]
            frames = (boot, (n, what)) if kind == 'boot' else (words, (n, what.split('|')))
        else:
            a, b = kind, rest[0]
            if a.endswith('~'):
                fade_in = 0
            if b.endswith('~'):
                fade_out = LONG if b.endswith('~~') else 0
            first = int(a.strip('~'))
            n = int(b.strip('~')) - first
            if n < 2 * FADE:
                sys.exit(f'{path}: {line}: too short')
            frames = None
        cuts.append((n, frames, first, fade_in, fade_out))
    return cuts


def picture(cut, run):
    n, frames, first, fade_in, fade_out = cut
    source = run_frames(run, first, n) if frames is None else frames[0](*frames[1])
    for i, im in enumerate(source):
        level = min(1, (i + 1) / (fade_in + 1), (n - i) / (fade_out + 1))
        yield im if level >= 1 else im.point(lambda v: int(v * level))


def sound(cut, wav, sync):
    """The run's frames are the C64's, 50.125 a second, shown at 50: the sound of each is
    taken from where it was in the WAV, and slowed to match (by a quarter of a percent)."""
    n, _, first, fade_in, fade_out = cut
    if first is None:
        return bytes(n * SPF * 2)
    secs = n / FPS
    af = [f'asetrate={44100 * FRAME_S * FPS:.3f}', f'aresample={RATE}']
    if fade_in:
        af.append(f'afade=t=in:d={fade_in / FPS}')
    if fade_out:
        af.append(f'afade=t=out:st={secs - fade_out / FPS}:d={fade_out / FPS}')
    got = subprocess.run(['ffmpeg', '-loglevel', 'error', '-ss', f'{sync + first * FRAME_S:.5f}', '-t', f'{n * FRAME_S + .1:.4f}', '-i', wav,
                          '-af', ','.join(af), '-f', 's16le', '-ac', '1', '-'], capture_output=True, check=True).stdout
    return got[:n * SPF * 2].ljust(n * SPF * 2, b'\0')


def sheets(cuts, run, out):
    thumbs, at = [], 0
    for cut in cuts:
        for i, im in enumerate(picture(cut, run)):
            if (at + i) % FPS == FPS // 2:
                im = im.copy()
                d = ImageDraw.Draw(im)
                label = f"{(at + i) // FPS // 60}:{(at + i) // FPS % 60:02d}"
                if cut[2] is not None:
                    label += f"  {cut[2] + i}"
                d.rectangle((0, 206, 110, 216), fill=(0, 0, 0))
                d.text((2, 205), label, fill=(255, 255, 0))
                thumbs.append(im)
        at += cut[0]
    for page in range(0, len(thumbs), 20):
        sheet = Image.new('RGB', (W * 5 + 20, H * 4 + 15), (90, 90, 90))
        for k, im in enumerate(thumbs[page:page + 20]):
            sheet.paste(im, (k % 5 * (W + 5), k // 5 * (H + 5)))
        sheet.save(f'{out}-{page // 20 + 1:02d}.png')


def main(argv):
    if len(argv) not in (3, 4):
        sys.exit(__doc__)
    cuts, run = parse(argv[0]), argv[1]
    total = sum(c[0] for c in cuts)
    print(f"{len(cuts)} cuts, {total // FPS // 60}:{total / FPS % 60:05.2f}")
    if argv[2] == '--sheet':
        return sheets(cuts, run, argv[3])
    out = argv[2]
    wav, track, sync = run + '.wav', out + '.wav', float(open(run + '.sync').read())
    with open(track, 'wb') as f:
        for c in cuts:
            f.write(sound(c, wav, sync))
    ff = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}',
                           '-r', str(FPS), '-i', '-', '-f', 's16le', '-ar', str(RATE), '-ac', '1', '-i', track,
                           '-vf', f'scale={W * SCALE}:{H * SCALE}:flags=neighbor:out_color_matrix=bt709',
                           '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709',
                           '-c:v', 'libx264', '-preset', 'medium', '-crf', '17', '-pix_fmt', 'yuv420p',
                           '-af', 'volume=4dB,alimiter=limit=0.8:level=0', '-c:a', 'aac', '-b:a', '160k', '-ac', '2',
                           '-movflags', '+faststart', out], stdin=subprocess.PIPE)
    for c in cuts:
        for im in picture(c, run):
            ff.stdin.write(im.tobytes())
    ff.stdin.close()
    if ff.wait():
        sys.exit('ffmpeg failed')
    os.remove(track)
    print(out)


if __name__ == '__main__':
    main(sys.argv[1:])
