#!/usr/bin/env python3
"""A manual in Markdown -> an A4 PDF, screenshots included.

  mkmanual.py docs/MANUAL.md docs/MANUAL.pdf [picture width in mm]

(The CPC version's, for the C64's pictures: 704x464 VICE shots.)

Needs the `markdown` and `fpdf2` Python packages (pip install markdown fpdf2) and the
DejaVu fonts (for Greek and the arrow keys). Images are referenced relative to the
Markdown file.
"""
import os
import re
import sys

import markdown
from fpdf import FPDF

FONT_DIR = '/usr/share/fonts/truetype/dejavu'
FONTS = {'': 'DejaVuSans.ttf', 'B': 'DejaVuSans-Bold.ttf', 'I': 'DejaVuSans-Oblique.ttf',
         'BI': 'DejaVuSans-BoldOblique.ttf'}
MONO = 'DejaVuSansMono.ttf'
IMAGE_W = 120               # mm: the C64 screen with a little border, 704x464 shots
ACCENT = '#6c5eb5'          # the C64's light blue


class Manual(FPDF):
    def __init__(self, title):
        super().__init__(format='A4')
        self.title_text = title
        for style, name in FONTS.items():
            self.add_font('DejaVu', style, os.path.join(FONT_DIR, name))
        self.add_font('DejaVuMono', '', os.path.join(FONT_DIR, MONO))
        self.set_margins(20, 18, 20)
        self.set_auto_page_break(True, 18)

    def footer(self):
        self.set_y(-12)
        self.set_font('DejaVu', '', 8)
        self.set_text_color(120)
        self.cell(0, 6, f'{self.title_text}  ·  {self.page_no()}', align='C')


def numbered(m):
    """A numbered list as plain lines: fpdf2's own numbers come out huge."""
    items = re.findall(r'<li>(.*?)</li>', m.group(1), re.S)
    return '<p>' + '<br>'.join(f'{n}. {t.strip()}' for n, t in enumerate(items, 1)) + '</p>'


def to_html(md_text, base, image_w):
    html = markdown.markdown(md_text, extensions=['tables'])
    # images: absolute paths, a fixed width, centred on their own line
    def img(m):
        src = os.path.join(base, m.group(1))
        return f'<p align="center"><img src="{src}" width="{image_w * 72 / 25.4:.0f}"></p>'  # pt
    html = re.sub(r'<p><img alt="[^"]*" src="([^"]+)" ?/?></p>', img, html)
    html = re.sub(r'<ol>(.*?)</ol>', numbered, html, flags=re.S)
    # headings in the accent colour
    html = re.sub(r'<(h[123])>', lambda m: f'<{m.group(1)}><font color="{ACCENT}">', html)
    html = re.sub(r'</(h[123])>', lambda m: f'</font></{m.group(1)}>', html)
    # tables: full width; fpdf2 takes no markup inside a cell, so bold/code there goes
    html = re.sub(r'<(td|th)(\s[^>]*)?>(.*?)</\1>',
                  lambda m: f'<{m.group(1)}{m.group(2) or (" align=left" if m.group(1) == "td" else "")}>{re.sub(r"<[^>]+>", "", m.group(3))}</{m.group(1)}>',
                  html, flags=re.S)
    html = re.sub(r'<table>(.*?)</table>', table_widths, html, flags=re.S)
    return html


def table_widths(m):
    """Columns as wide as their longest text (at least 15%), set on the heading cells."""
    body = m.group(1)
    rows = re.findall(r'<tr>(.*?)</tr>', body, re.S)
    cells = [re.findall(r'<t[hd](?:\s[^>]*)?>(.*?)</t[hd]>', r, re.S) for r in rows]
    n = max(len(c) for c in cells)
    longest = [max((len(c[i]) for c in cells if i < len(c)), default=1) or 1 for i in range(n)]
    total = sum(longest)
    pct = [max(15, round(100 * l / total)) for l in longest]
    pct[-1] = 100 - sum(pct[:-1])
    head = iter(pct)
    body = re.sub(r'<th(?=[\s>])', lambda _: f'<th width="{next(head)}%"', body, count=n)
    return f'<table width="100%" border="1">{body}</table>'


def main(argv):
    if len(argv) not in (3, 4):
        sys.exit(__doc__)
    src, dst = argv[1], argv[2]
    image_w = float(argv[3]) if len(argv) == 4 else IMAGE_W
    text = open(src, encoding='utf-8').read()
    title = re.search(r'^# (.+)$', text, re.M).group(1)
    pdf = Manual(title)
    pdf.add_page()
    pdf.set_font('DejaVu', '', 10.5)
    html = to_html(text, os.path.dirname(os.path.abspath(src)), image_w)
    html = re.sub(r'</p>\s*(?=<p align="center"><img)', '</p><br>', html)    # off the text above
    # a section at a time (a heading with nothing under it goes with the next one): one that
    # would run over the foot of the page starts a new one, unless it's a long one
    chunks = []
    for chunk in re.split(r'(?=<h[123]>)', html):
        if chunks and re.fullmatch(r'<h[123]>.*</h[123]>\s*', chunks[-1]):
            chunks[-1] += chunk
        elif chunk.strip():
            chunks.append(chunk)
    def write(p, chunk):
        p.write_html(chunk, font_family='DejaVu', pre_code_font='DejaVuMono')

    def height(chunk):
        """In mm, on an empty page; a page's worth if it's more than one."""
        p = Manual(title)
        p.add_page()
        p.set_font('DejaVu', '', 10.5)
        top = p.get_y()
        write(p, chunk)
        return p.get_y() - top if p.page_no() == 1 else p.h

    for chunk in chunks:
        left = pdf.h - pdf.b_margin - pdf.get_y()
        need = height(chunk) + 4                    # (and the space over the heading)
        if need > pdf.eph * 0.4:
            need = image_w * 464 / 704 + 25           # it may be split, but not at the top
        if left < need:
            pdf.add_page()
        write(pdf, chunk)
    pdf.output(dst)
    print(f"{dst}: {pdf.page_no()} pages")


if __name__ == '__main__':
    main(sys.argv)
