#!/usr/bin/env python3
"""The manuals' pictures: runs the test scripts that stage each scene (and
docs/shots_*.txt for the Greek ones and the ending) in VICE, copies the chosen
screenshots to docs/img/ and puts a selection together in docs/screenshots.png.

  python3 tools/screenshots.py
"""
import os
import shutil
import sys
from concurrent.futures import ThreadPoolExecutor

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import c64run  # noqa: E402

SHOTS = os.path.join(ROOT, 'build', 'manual_shots')
IMG = os.path.join(ROOT, 'docs', 'img')

SCRIPTS = ['tests/sunnyvale.txt', 'tests/phone.txt', 'tests/nephew.txt', 'tests/workers.txt',
           'tests/hints.txt', 'tests/sense.txt', 'tests/marking.txt', 'tests/blackout.txt', 'tests/outcomes.txt',
           'tests/gallery.txt', 'tests/hazards.txt', 'tests/route_mall.txt',
           'tests/route_hotel.txt', 'tests/route_hospital.txt', 'tests/route_hardknock.txt',
           'tests/route_skyscraper.txt', 'docs/shots_gr.txt', 'docs/shots_end.txt']

# docs/img name: the script's shot
PICK = {
    'title': 'sv_title', 'title_gr': 'title_gr', 'intro': 'sv_intro', 'intro_gr': 'intro_gr',
    'lobby': 'sv_lobby', 'hint': 'hint_first', 'hint_gr': 'hint_gr', 'sense': 'sense_alone',
    'trap_fire': 'gal_fire', 'trap_xray': 'hz_zap_xray', 'trap_ice': 'gal_ice',
    'trap_catapult': 'gal_catapult_airborne', 'trap_gr': 'trap_gr', 'miss': 'mk_miss',
    'results': 'sv_done', 'outro': 'sv_outro', 'phone': 'phone_panel', 'phone_gr': 'phone_panel_gr',
    'selfie': 'nephew_flash', 'worker_windup': 'worker_windup', 'worker_ducked': 'worker_ducked',
    'blackout': 'blackout_dark', 'mall': 'route_mall_mall_food', 'hotel': 'route_hotel_hotel_suite_e',
    'hospital': 'route_hospital_hosp_icu', 'hardknock': 'route_hardknock_hk_stage',
    'skyscraper': 'route_skyscraper_sky_board_e', 'gameover': 'out_gameover',
    'ending': 'ending_en', 'ending_gr': 'out_ending',
}
SHEET = ['title', 'intro', 'hint', 'trap_fire', 'phone', 'worker_windup', 'mall', 'hardknock',
         'results']


def main():
    os.makedirs(SHOTS, exist_ok=True)
    os.makedirs(IMG, exist_ok=True)
    with ThreadPoolExecutor(max_workers=os.cpu_count() or 4) as pool:
        results = list(pool.map(lambda s: c64run.run_script(os.path.join(ROOT, s), SHOTS), SCRIPTS))
    for path, failures, out in results:
        if failures:
            print('\n'.join(l for l in out if l.startswith('FAIL')))
        print(out[-1])
    for name, shot in PICK.items():
        shutil.copy(os.path.join(SHOTS, shot + '.png'), os.path.join(IMG, name + '.png'))
    w, h = 352, 232
    sheet = Image.new('RGB', (3 * w, 3 * h))
    for i, name in enumerate(SHEET):
        im = Image.open(os.path.join(IMG, name + '.png')).resize((w, h), Image.LANCZOS)
        sheet.paste(im, ((i % 3) * w, (i // 3) * h))
    sheet.save(os.path.join(ROOT, 'docs', 'screenshots.png'))
    print(f"{len(PICK)} pictures in docs/img, docs/screenshots.png")


if __name__ == '__main__':
    main()
