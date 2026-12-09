#!/usr/bin/env python3
"""The manuals' screenshots, in both languages: docs/shots.txt -> docs/img/<en|gr>/<name>.png
(the CPC version's tools/shots.py, run on the C64 build in headless VICE, tools/c64run.py).

  shots.py [name ...]           those only; all of them if none are named

Also docs/img/traps.png, the twelve traps and what they look like, numbered.
Run from DangerousII/, after make.
"""
import os
import re
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import c64run  # noqa: E402

LANGS = {'en': [], 'gr': ['run 1 lang', 'run 5']}
OFF = ['calls_enabled', 'nephew_enabled', 'workers_enabled', 'tasha_enabled', 'siestas_enabled',
       'rolls_enabled', 'conga_enabled', 'curse_enabled', 'avalanche_enabled']
ON = {'calls': ('calls_enabled', 1), 'nephew': ('nephew_enabled', 1), 'workers': ('workers_enabled', 1),
      'tasha': ('tasha_enabled', 1), 'rolls': ('rolls_enabled', 1 + 16), 'conga': ('conga_enabled', 2),
      'skis': ('conga_enabled', 8), 'curse': ('curse_enabled', 4)}
BEGIN = ['run 1 fire', 'run 3', 'run 1 fire', 'until game_state 0 -', 'run 1']
TRAPS = range(12)           # hazard types 0-11; overlay 2n is the armed one


def script(head, body, lang):
    name, *where = head.split()
    out = [f'poke {v} 0' for v in OFF]
    if where:
        out += [f'pokew campaign_single+1 bld_{where[0]}', 'pokew boot_campaign campaign_single']
        out += [f'poke bld_{where[0]}+{n + 1} {v}' for n, v in enumerate(where[1:])]
    out += ['run 5'] + LANGS[lang]
    for line in body:
        if line.startswith('on '):
            out.append('poke {} {}'.format(*ON[line[3:].strip()]))
        elif line == 'begin':
            out += BEGIN
        else:
            out.append(line)
    return name, out + [f'shot {name}']


def traps():
    """Multicolour: a pixel is two wide, so the 4 x 8 overlays are drawn 64 x 64."""
    c = Image.open(os.path.join(ROOT, 'assets/gfx/hazards.png')).convert('RGBA')
    font = ImageFont.truetype('DejaVuSans-Bold.ttf', 22)
    im = Image.new('RGB', (6 * 106 + 4, 2 * 100), 'black')
    d = ImageDraw.Draw(im)
    for n, t in enumerate(TRAPS):
        x, y = n % 6 * 106 + 10, n // 6 * 100 + 18
        d.text((x, y - 10), str(n + 1), fill='white', font=font)
        tile = c.crop((t * 8, 0, t * 8 + 4, 8)).resize((64, 64), Image.NEAREST)
        im.paste(tile, (x + 30, y), tile)
    im.save(os.path.join(ROOT, 'docs/img/traps.png'))


def one(job, tmp):
    head, body, lang = job
    name, lines = script(head, body, lang)
    path = os.path.join(tmp, f'{name}_{lang}.txt')
    open(path, 'w').write('\n'.join(lines) + '\n')
    _, failures, out = c64run.run_script(path, os.path.join(ROOT, 'docs/img', lang))
    if failures:
        return f'{name} ({lang}): FAILED\n' + '\n'.join(out[-6:])
    return f'{name} ({lang})'


def main(only):
    text = re.sub(r'\s*;.*', '', open(os.path.join(ROOT, 'docs/shots.txt')).read())
    jobs = []
    for part in re.split(r'^= ', text, flags=re.M)[1:]:
        head, *body = [l.strip() for l in part.splitlines() if l.strip()]
        if only and head.split()[0] not in only:
            continue
        jobs += [(head, body, lang) for lang in LANGS]
    with tempfile.TemporaryDirectory() as tmp, ThreadPoolExecutor(os.cpu_count() or 4) as pool:
        for line in pool.map(lambda j: one(j, tmp), jobs):
            print(line)
    traps()


main(sys.argv[1:])
