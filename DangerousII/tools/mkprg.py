#!/usr/bin/env python3
"""The game as it goes on the disk and the tape: packed, with src/unpack.asm in front.

    mkprg.py IMAGE LABELS OUT.prg

IMAGE is 64tass's flat output of src/main.asm from $0801 (-b): the game from $0801 to
data_end, and from SPRITES ($d000) to high_end (the sprite frames, the music). Each part is
packed (tools/lz.py, the C64 Vrouves'); the unpacker unpacks the high part in place, moves
the low one up under $cf00 and unpacks it to $0801 in place, so this checks that its writes
never catch up with its reads.
"""
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lz  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
BASE = 0x0801
HI_SRC = 0x0900                 # where the packed data starts in the file
TOP_PAGE = 0xce                 # the packed low part's last page, under the unpacker


def labels(path):
    out = {}
    for line in open(path):
        parts = line.split()
        if len(parts) == 3 and parts[0] == 'al':
            out[parts[2].lstrip('.')] = int(parts[1], 16)
    return out


def tokens(stream):
    """(bytes of the stream read, bytes of output written) after each token."""
    i = o = 0
    while True:
        t = stream[i]
        i += 1
        if t == 0xFF:
            return
        if t < 0x80:
            i += t + 1
            o += t + 1
        elif t < 0xC0:
            i += 1
            o += t - 0x7E
        else:
            i += 2
            o += t - 0xBE
        yield i, o


def main(image_path, labels_path, out_path):
    image = open(image_path, 'rb').read()
    lab = labels(labels_path)
    low = image[:lab['data_end'] - BASE]
    high = image[lab['high_start'] - BASE:lab['high_end'] - BASE]
    if lab['high_end'] > 0xFFFA:
        sys.exit(f"the high part ends at {lab['high_end']:04x}: past the vectors")
    hi_packed, lo_packed = lz.pack(high), lz.pack(low)
    assert lz.unpack(hi_packed) == high and lz.unpack(lo_packed) == low
    lo_src = HI_SRC + len(hi_packed)
    first, last = lo_src >> 8, (lo_src + len(lo_packed) - 1) >> 8
    shift = TOP_PAGE - last
    if shift < 0:
        sys.exit("the packed game is too big to move up under the unpacker")
    lo_dst = lo_src + 256 * shift
    for read, written in tokens(lo_packed):         # unpacking in place
        if BASE + written > lo_dst + read:
            sys.exit(f"unpacking would overwrite what it hasn't read yet ({written} bytes in)")
    with tempfile.TemporaryDirectory() as d:
        stub = os.path.join(d, 'stub.prg')
        defs = dict(HI_SRC=HI_SRC, HI_DST=lab['high_start'], LO_DST=lo_dst, FIRST_PAGE=first,
                    LAST_PAGE=last, SHIFT=shift, START=lab['start'])
        cmd = ['64tass', '-C', '-B', '-Wall', '-q', os.path.join(ROOT, 'src', 'unpack.asm'), '-o', stub]
        for k, v in defs.items():
            cmd += ['-D', f'{k}={v}']
        subprocess.run(cmd, check=True)
        stub = open(stub, 'rb').read()
    body = stub[2:].ljust(HI_SRC - BASE, b'\0')
    prg = bytes((BASE & 255, BASE >> 8)) + body + hi_packed + lo_packed
    open(out_path, 'wb').write(prg)
    end = BASE + len(prg) - 2
    print(f"{out_path}: ${BASE:04x}-${end:04x} ({len(prg)} bytes): ${BASE:04x}-${lab['data_end']:04x} "
          f"in {len(lo_packed)}, ${lab['high_start']:04x}-${lab['high_end']:04x} in {len(hi_packed)}")


if __name__ == '__main__':
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    main(*sys.argv[1:])
